import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:local_notifier/local_notifier.dart';
import '../state/nexo_store.dart';

class NotificationService {
  static bool _initialized = false;
  static Timer? _schedulerTimer;
  static final Set<String> _dispatchedKeys = <String>{};

  static Future<void> init() async {
    if (_initialized || kIsWeb) return;
    if (Platform.isWindows) {
      try {
        await localNotifier.setup(
          appName: 'Nexo',
          shortcutPolicy: ShortcutPolicy.requireCreate,
        );
      } catch (_) {
        // Fallback silently if shortcut creation is restricted
      }
    }
    _initialized = true;
    _startScheduler();
  }

  static void _startScheduler() {
    _schedulerTimer?.cancel();
    _schedulerTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      checkAndDispatchDueNotifications(DateTime.now());
    });
  }

  static Future<void> checkAndDispatchDueNotifications(DateTime now) async {
    if (!nexoStore.notificationPrefs.enabled) return;

    final hhmm = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final dayKey = '${now.year}-${now.month}-${now.day}';
    final defaultMorning = nexoStore.notificationPrefs.defaultMorningTime;

    // 1. Check Agenda Events for today
    for (final ev in nexoStore.agendaEvents) {
      final isSameDay = ev.date.year == now.year && ev.date.month == now.month && ev.date.day == now.day;
      if (!isSameDay) continue;
      final targetTime = ev.time ?? defaultMorning;
      final uniqueKey = 'agenda_${ev.id}_${dayKey}_$targetTime';
      if (targetTime == hhmm && !_dispatchedKeys.contains(uniqueKey)) {
        _dispatchedKeys.add(uniqueKey);
        await showNativeNotification(
          title: 'Nexo Agenda ($targetTime)',
          body: ev.title,
        );
      }
    }

    // 2. Check Pending To-Do Tasks (custom time or 06:00 default daily rule)
    for (final task in nexoStore.tasks.where((t) => !t.isDone)) {
      if (task.dueDate != null) {
        final dueDay = DateTime(task.dueDate!.year, task.dueDate!.month, task.dueDate!.day);
        final today = DateTime(now.year, now.month, now.day);
        if (today.isBefore(dueDay)) continue;
      }
      final targetTime = task.notifyTime ?? defaultMorning;
      final uniqueKey = 'task_${task.id}_${dayKey}_$targetTime';
      if (targetTime == hhmm && !_dispatchedKeys.contains(uniqueKey)) {
        _dispatchedKeys.add(uniqueKey);
        await showNativeNotification(
          title: 'Nexo Tarefa Pendente ($targetTime)',
          body: '${task.title} • Prioridade ${task.priority}',
        );
      }
    }

    // 3. Check Bill Obligations (days before due, on due date, or overdue at default morning time)
    if (hhmm == defaultMorning) {
      for (final bill in nexoStore.billObligations.where((b) => b.status != BillStatus.paid && b.status != BillStatus.canceled)) {
        final today = DateTime(now.year, now.month, now.day);
        final due = DateTime(bill.dueDate.year, bill.dueDate.month, bill.dueDate.day);
        final diffDays = due.difference(today).inDays;

        final shouldNotifyBefore = diffDays == nexoStore.notificationPrefs.daysBeforeDue;
        final shouldNotifyDue = diffDays == 0 && nexoStore.notificationPrefs.notifyOnDueDate;
        final shouldNotifyOverdue = diffDays < 0 && nexoStore.notificationPrefs.notifyOverdue;

        if (shouldNotifyBefore || shouldNotifyDue || shouldNotifyOverdue) {
          final uniqueKey = 'bill_${bill.id}_$dayKey';
          if (!_dispatchedKeys.contains(uniqueKey)) {
            _dispatchedKeys.add(uniqueKey);
            final statusLabel = diffDays < 0
                ? 'Conta Atrasada!'
                : (diffDays == 0 ? 'Vence Hoje!' : 'Vence em $diffDays dias');
            await showNativeNotification(
              title: 'Nexo Financeiro • $statusLabel',
              body: bill.title,
            );
          }
        }
      }
    }
  }

  static Future<void> showNativeNotification({
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    if (Platform.isWindows) {
      if (!_initialized) await init();
      final notification = LocalNotification(
        title: title,
        body: body,
        silent: false,
      );
      await notification.show();
    }
  }
}
