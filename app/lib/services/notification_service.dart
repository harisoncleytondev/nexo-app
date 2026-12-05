import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../state/nexo_store.dart';

class NotificationService {
  static const MethodChannel _androidChannel = MethodChannel('nexo/notifications');
  static bool _initialized = false;
  static Timer? _nextTimer;
  static final Set<String> _dispatchedKeys = <String>{};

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

    if (!nexoStore.notificationPrefs.enabled) return;

    final now = DateTime.now();
    final upcoming = _collectUpcomingNotifications(now);
    if (upcoming.isEmpty) return;

    if (Platform.isAndroid) {
      for (final item in upcoming.take(20)) {
        _androidChannel.invokeMethod('scheduleNotification', {
          'id': item.key.hashCode & 0x7FFFFFFF,
          'triggerAtMillis': item.when.millisecondsSinceEpoch,
          'title': item.title,
          'body': item.body,
        });
      }
      return;
    }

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
      final hhmm = ev.time ?? defaultMorning;
      final dt = parseDateAndTime(ev.date, hhmm);
      if (dt == null) continue;
      final key = 'agenda_${ev.id}_${dt.year}-${dt.month}-${dt.day}_$hhmm';
      if (!_dispatchedKeys.contains(key) && dt.isAfter(now.subtract(const Duration(minutes: 1)))) {
        results.add((key: key, when: dt, title: 'Nexo Agenda ($hhmm)', body: ev.title));
      }
    }

    // 2. Pending Tasks (custom time or 06:00 daily rule)
    for (final task in nexoStore.tasks.where((t) => !t.isDone)) {
      final hhmm = task.notifyTime ?? defaultMorning;
      final baseDate = task.dueDate ?? now;
      var dt = parseDateAndTime(baseDate, hhmm);
      if (dt == null) continue;
      // If no specific due date and today's time already passed, schedule for tomorrow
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

    // 3. Pending / Overdue Bills
    for (final bill in nexoStore.billObligations.where((b) =>
        b.isActive && b.status != BillStatus.paid && b.status != BillStatus.canceled)) {
      final base = bill.dueDate.subtract(Duration(days: nexoStore.notificationPrefs.daysBeforeDue));
      final targetDate = base.isBefore(now) ? now : base;
      final dt = parseDateAndTime(targetDate, defaultMorning);
      if (dt == null) continue;
      final key = 'bill_${bill.id}_${dt.year}-${dt.month}-${dt.day}';
      if (!_dispatchedKeys.contains(key) && dt.isAfter(now.subtract(const Duration(minutes: 1)))) {
        results.add((key: key, when: dt, title: 'Nexo • Conta a Pagar', body: bill.title));
      }
    }

    return results;
  }

  static String _escapeXml(String input) {
    return const HtmlEscape(HtmlEscapeMode.element).convert(input);
  }

  /// Dispatches a real native OS notification with sound.
  static Future<void> showNativeNotification({
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    if (Platform.isAndroid) {
      await _androidChannel.invokeMethod('showNow', {'title': title, 'body': body});
      return;
    }
    if (Platform.isWindows) {
      final safeTitle = _escapeXml(title).replaceAll("'", "''");
      final safeBody = _escapeXml(body).replaceAll("'", "''");
      const appId = r'{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe';
      final psScript = '''
[Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] > \$null
[Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] > \$null
\$xml = New-Object Windows.Data.Xml.Dom.XmlDocument
\$xml.LoadXml('<toast><visual><binding template="ToastGeneric"><text>$safeTitle</text><text>$safeBody</text></binding></visual><audio src="ms-winsoundevent:Notification.Default"/></toast>')
\$toast = [Windows.UI.Notifications.ToastNotification]::new(\$xml)
[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('$appId').Show(\$toast)
''';
      final utf16LeBytes = <int>[];
      for (final unit in psScript.codeUnits) {
        utf16LeBytes.add(unit & 0xFF);
        utf16LeBytes.add((unit >> 8) & 0xFF);
      }
      final encoded = base64Encode(utf16LeBytes);
      await Process.run(
        'powershell.exe',
        ['-NoProfile', '-NonInteractive', '-WindowStyle', 'Hidden', '-EncodedCommand', encoded],
      );
    }
  }
}
