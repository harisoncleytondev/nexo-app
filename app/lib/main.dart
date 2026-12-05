import 'package:flutter/material.dart';
import 'screens/welcome_screen.dart';
import 'services/notification_service.dart';
import 'state/nexo_store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  runApp(const NexoApp());
}

class NexoApp extends StatelessWidget {
  const NexoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        return MaterialApp(
          title: 'Nexo',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: nexoStore.themeMode,
          home: const WelcomeScreen(),
        );
      },
    );
  }
}
