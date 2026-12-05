import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../state/nexo_store.dart';

class NotificationService {
  static bool _initialized = false;
  static Timer? _schedulerTimer;
  static final Set<String> _dispatchedKeys = <String>{};

  static Future<void> init() async {
    if (_initialized || kIsWeb) return;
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

  static String _escapeXml(String input) {
    return const HtmlEscape(HtmlEscapeMode.element).convert(input);
  }

  /// Dispatches a real native Windows Toast Notification with default OS notification sound
  /// via WinRT ToastNotificationManager (zero C++ plugins or Developer Mode symlinks required).
  static Future<void> showNativeNotification({
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    if (Platform.isWindows) {
      final safeTitle = _escapeXml(title).replaceAll("'", "''");
      final safeBody = _escapeXml(body).replaceAll("'", "''");
      final psScript = '''
[Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] > \$null
[Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] > \$null
\$xml = New-Object Windows.Data.Xml.Dom.XmlDocument
\$xml.LoadXml('<toast><visual><binding template="ToastGeneric"><text>$safeTitle</text><text>$safeBody</text></binding></visual><audio src="ms-winsoundevent:Notification.Default"/></toast>')
\$toast = [Windows.UI.Notifications.ToastNotification]::new(\$xml)
[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\\WindowsPowerShell\\v1.0\\powershell.exe').Show(\$toast)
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
