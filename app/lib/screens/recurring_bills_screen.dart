import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class RecurringBillsScreen extends StatefulWidget {
  const RecurringBillsScreen({super.key});

  @override
  State<RecurringBillsScreen> createState() => _RecurringBillsScreenState();
}

class _RecurringBillsScreenState extends State<RecurringBillsScreen> {
  final List<Map<String, dynamic>> _bills = [
    {'title': 'Internet', 'amount': 'R\$ 100,00', 'due': 'Vencimento: dia 10', 'active': true, 'icon': Icons.wifi_rounded},
    {'title': 'Aluguel', 'amount': 'R\$ 1.200,00', 'due': 'Vencimento: dia 05', 'active': true, 'icon': Icons.home_rounded},
    {'title': 'Academia', 'amount': 'R\$ 99,00', 'due': 'Vencimento: dia 15', 'active': false, 'icon': Icons.fitness_center_rounded},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contas Recorrentes'),
        actions: [
          IconButton(icon: const Icon(Icons.add_rounded), onPressed: () {}),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ..._bills.asMap().entries.map((entry) {
            final idx = entry.key;
            final bill = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.surfaceSoft,
                        child: Icon(bill['icon'] as IconData, color: AppColors.primary),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(bill['title'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                            Text(bill['amount'] as String, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                            Text(bill['due'] as String, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                          ],
                        ),
                      ),
                      Switch(
                        value: bill['active'] as bool,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.primary,
                        onChanged: (val) => setState(() => _bills[idx]['active'] = val),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.surfaceSoft,
              foregroundColor: AppColors.primary,
            ),
            onPressed: () {},
            child: const Text('Adicionar conta'),
          ),
        ],
      ),
    );
  }
}
