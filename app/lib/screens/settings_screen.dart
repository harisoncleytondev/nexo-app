import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'welcome_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      {'icon': Icons.person_rounded, 'title': 'Perfil'},
      {'icon': Icons.notifications_rounded, 'title': 'Notificações'},
      {'icon': Icons.contrast_rounded, 'title': 'Tema'},
      {'icon': Icons.download_rounded, 'title': 'Exportar dados (CSV, XLSX, PDF)'},
      {'icon': Icons.help_rounded, 'title': 'Sobre o app'},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: Icon(item['icon'] as IconData, color: AppColors.textPrimary),
                    title: Text(item['title'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                    onTap: () {},
                  ),
                ),
              )),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.expense,
              side: const BorderSide(color: AppColors.expense, width: 1.2),
            ),
            onPressed: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                (_) => false,
              );
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sair da conta'),
          ),
        ],
      ),
    );
  }
}
