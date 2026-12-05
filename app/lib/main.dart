import 'package:flutter/material.dart';
import 'screens/home_shell.dart';
import 'screens/welcome_screen.dart';
import 'services/notification_service.dart';
import 'state/nexo_store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  final hasSession = await nexoStore.restoreSession();
  runApp(NexoApp(initialAuthenticated: hasSession));
}

class NexoApp extends StatelessWidget {
  final bool initialAuthenticated;

  const NexoApp({super.key, this.initialAuthenticated = false});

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
          home: initialAuthenticated ? const HomeShell() : const WelcomeScreen(),
        );
      },
    );
  }
}
