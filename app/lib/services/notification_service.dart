import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../state/nexo_store.dart';

class NotificationService {
  static const MethodChannel _channel = MethodChannel('nexo/notifications');
  static bool _initialized = false;
  static Timer? _nextTimer;
  static final Set<String> _dispatchedKeys = <String>{};
  static String _lastAndroidScheduleSignature = '';
  static bool _androidRescheduling = false;

  static Future<void> init() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;
    nexoStore.addListener(reschedule);
    reschedule();
  }

  /// Event-driven scheduler: computes the exact next due notification and sets
  /// a single-shot timer (Windows) or OS AlarmManager alarm (Android) — 0% idle polling.
  static void reschedule() {
    if (kIsWeb) return;
    _nextTimer?.cancel();
    _nextTimer = null;

    if (Platform.isAndroid) {
      final now = DateTime.now();
      final upcoming = nexoStore.notificationPrefs.enabled
          ? _collectUpcomingNotifications(now).where((item) => item.when.isAfter(now)).take(20).toList()
          : <({String key, DateTime when, String title, String body})>[];

      final sig = upcoming
          .map((e) => '${e.key}@${e.when.millisecondsSinceEpoch}:${e.title}:${e.body}')
          .join('|');
      if (sig == _lastAndroidScheduleSignature || _androidRescheduling) return;
      _lastAndroidScheduleSignature = sig;
      _androidRescheduling = true;
      () async {
        try {
          await _channel.invokeMethod('cancelAllNotifications');
          for (final item in upcoming) {
            await _channel.invokeMethod('scheduleNotification', {
              'id': item.key.hashCode & 0x7FFFFFFF,
              'triggerAtMillis': item.when.millisecondsSinceEpoch,
              'title': item.title,
              'body': item.body,
            });
          }
        } finally {
          _androidRescheduling = false;
        }
      }();
      return;
    }

    if (!nexoStore.notificationPrefs.enabled) return;

    final now = DateTime.now();
    final upcoming = _collectUpcomingNotifications(now);
    if (upcoming.isEmpty) return;

    // Windows: single-shot timer for the earliest upcoming notification
    upcoming.sort((a, b) => a.when.compareTo(b.when));
    final next = upcoming.first;
    var delay = next.when.difference(now);
    if (delay.isNegative) delay = Duration.zero;
    // Cap Dart Timer at 24h; reschedules automatically when it fires
    if (delay > const Duration(hours: 24)) {
      delay = const Duration(hours: 24);
      _nextTimer = Timer(delay, reschedule);
      return;
    }

    _nextTimer = Timer(delay, () async {
      final fireNow = DateTime.now();
      for (final item in _collectUpcomingNotifications(fireNow)) {
        if (!item.when.isAfter(fireNow.add(const Duration(seconds: 30))) &&
            !_dispatchedKeys.contains(item.key)) {
          _dispatchedKeys.add(item.key);
          await showNativeNotification(title: item.title, body: item.body);
        }
      }
      reschedule();
    });
  }

  static List<({String key, DateTime when, String title, String body})> _collectUpcomingNotifications(DateTime now) {
    final results = <({String key, DateTime when, String title, String body})>[];
    final defaultMorning = nexoStore.notificationPrefs.defaultMorningTime;

    DateTime? parseDateAndTime(DateTime date, String hhmm) {
      final parts = hhmm.split(':');
      if (parts.length != 2) return null;
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h == null || m == null) return null;
      return DateTime(date.year, date.month, date.day, h, m);
    }

    // 1. Agenda Events
    for (final ev in nexoStore.agendaEvents) {
      if (ev.customSchedule.isNotEmpty) {
        for (final slot in ev.customSchedule) {
          final parsedDate = DateTime.tryParse(slot.date);
          if (parsedDate == null) continue;
          final dt = parseDateAndTime(parsedDate, slot.time);
          if (dt == null) continue;
          final key = 'agenda_${ev.id}_${slot.date}_${slot.time}';
          if (!_dispatchedKeys.contains(key) && dt.isAfter(now.subtract(const Duration(minutes: 1)))) {
            results.add((key: key, when: dt, title: 'Nexo Agenda (${slot.time})', body: ev.title));
          }
        }
      } else {
        final hhmm = ev.time ?? defaultMorning;
        final dt = parseDateAndTime(ev.date, hhmm);
        if (dt == null) continue;
        final key = 'agenda_${ev.id}_${dt.year}-${dt.month}-${dt.day}_$hhmm';
        if (!_dispatchedKeys.contains(key) && dt.isAfter(now.subtract(const Duration(minutes: 1)))) {
          results.add((key: key, when: dt, title: 'Nexo Agenda ($hhmm)', body: ev.title));
        }
      }
    }

    // 2. Pending Tasks (custom schedule, custom time, or 06:00 daily rule)
    for (final task in nexoStore.tasks.where((t) => !t.isDone)) {
      if (task.customSchedule.isNotEmpty) {
        for (final slot in task.customSchedule) {
          final parsedDate = DateTime.tryParse(slot.date);
          if (parsedDate == null) continue;
          final dt = parseDateAndTime(parsedDate, slot.time);
          if (dt == null) continue;
          final key = 'task_${task.id}_${slot.date}_${slot.time}';
          if (!_dispatchedKeys.contains(key) && dt.isAfter(now.subtract(const Duration(minutes: 1)))) {
            results.add((
              key: key,
              when: dt,
              title: 'Nexo Tarefa (${slot.time})',
              body: '${task.title} • Prioridade ${task.priority}',
            ));
          }
        }
      } else {
        final hhmm = task.notifyTime ?? defaultMorning;
        final baseDate = task.dueDate ?? now;
        var dt = parseDateAndTime(baseDate, hhmm);
        if (dt == null) continue;
        if (task.dueDate == null && dt.isBefore(now.subtract(const Duration(minutes: 1)))) {
          dt = dt.add(const Duration(days: 1));
        }
        final key = 'task_${task.id}_${dt.year}-${dt.month}-${dt.day}_$hhmm';
        if (!_dispatchedKeys.contains(key) && dt.isAfter(now.subtract(const Duration(minutes: 1)))) {
          results.add((
            key: key,
            when: dt,
            title: 'Nexo Tarefa ($hhmm)',
            body: '${task.title} • Prioridade ${task.priority}',
          ));
        }
      }
    }

    // 3. Pending / Overdue Bills (advance notice, due date, and overdue rules)
    final prefs = nexoStore.notificationPrefs;
    final today = DateTime(now.year, now.month, now.day);
    for (final bill in nexoStore.billObligations.where((b) =>
        b.isActive && b.status != BillStatus.paid && b.status != BillStatus.canceled)) {
      final dueDay = DateTime(bill.dueDate.year, bill.dueDate.month, bill.dueDate.day);

      if (dueDay.isBefore(today)) {
        if (!prefs.notifyOverdue) continue;
        final dt = parseDateAndTime(today, defaultMorning);
        if (dt == null) continue;
        final key = 'bill_overdue_${bill.id}_${today.year}-${today.month}-${today.day}';
        if (!_dispatchedKeys.contains(key) && dt.isAfter(now)) {
          results.add((
            key: key,
            when: dt,
            title: 'Nexo • Conta atrasada',
            body: bill.title,
          ));
        }
        continue;
      }

      if (prefs.daysBeforeDue > 0) {
        final advanceDay = dueDay.subtract(Duration(days: prefs.daysBeforeDue));
        if (!advanceDay.isBefore(today)) {
          final dt = parseDateAndTime(advanceDay, defaultMorning);
          if (dt != null) {
            final key = 'bill_advance_${bill.id}_${advanceDay.year}-${advanceDay.month}-${advanceDay.day}';
            if (!_dispatchedKeys.contains(key) && dt.isAfter(now.subtract(const Duration(minutes: 1)))) {
              results.add((
                key: key,
                when: dt,
                title: 'Nexo • Lembrete de vencimento',
                body: '${bill.title} vence em ${prefs.daysBeforeDue} dia(s)',
              ));
            }
          }
        }
      }

      if (prefs.notifyOnDueDate) {
        final dt = parseDateAndTime(dueDay, defaultMorning);
        if (dt != null) {
          final key = 'bill_due_${bill.id}_${dueDay.year}-${dueDay.month}-${dueDay.day}';
          if (!_dispatchedKeys.contains(key) && dt.isAfter(now.subtract(const Duration(minutes: 1)))) {
            results.add((
              key: key,
              when: dt,
              title: 'Nexo • Vence hoje',
              body: bill.title,
            ));
          }
        }
      }
    }

    return results;
  }

  /// Dispatches a real native OS notification with sound (C++ Win32 on Windows, NotificationManager on Android).
  static Future<void> showNativeNotification({
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    await _channel.invokeMethod('showNow', {'title': title, 'body': body});
  }
}
