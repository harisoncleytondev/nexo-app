import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:local_notifier/local_notifier.dart';

class NotificationService {
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized || kIsWeb) return;
    if (Platform.isWindows) {
      await localNotifier.setup(
        appName: 'Nexo',
        shortcutPolicy: ShortcutPolicy.requireCreate,
      );
      _initialized = true;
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
      );
      await notification.show();
    }
  }
}
