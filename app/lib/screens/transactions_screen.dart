import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  int _filterIndex = 0; // 0: Todas, 1: Receitas, 2: Despesas

  final List<Map<String, dynamic>> _items = [
    {'title': 'Salário', 'date': 'Hoje', 'amount': 3500.0, 'isIncome': true, 'icon': Icons.arrow_upward_rounded},
    {'title': 'Restaurante', 'date': 'Ontem', 'amount': 45.0, 'isIncome': false, 'icon': Icons.restaurant_rounded},
    {'title': 'Uber', 'date': 'Ontem', 'amount': 18.0, 'isIncome': false, 'icon': Icons.directions_car_rounded},
    {'title': 'Supermercado', 'date': '27/11', 'amount': 120.0, 'isIncome': false, 'icon': Icons.shopping_cart_rounded},
    {'title': 'Game Pass', 'date': '26/11', 'amount': 29.9, 'isIncome': false, 'icon': Icons.sports_esports_rounded},
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _items.where((item) {
      if (_filterIndex == 1) return item['isIncome'] == true;
      if (_filterIndex == 2) return item['isIncome'] == false;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Text('Movimentações', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(icon: const Icon(Icons.search_rounded), onPressed: () {}),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              _FilterPill(label: 'Todas', selected: _filterIndex == 0, onTap: () => setState(() => _filterIndex = 0)),
              const SizedBox(width: 8),
              _FilterPill(label: 'Receitas', selected: _filterIndex == 1, onTap: () => setState(() => _filterIndex = 1)),
              const SizedBox(width: 8),
              _FilterPill(label: 'Despesas', selected: _filterIndex == 2, onTap: () => setState(() => _filterIndex = 2)),
            ],
          ),
          const SizedBox(height: 20),
          const Text('Dezembro de 2026', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          ...filtered.map((item) {
            final isIncome = item['isIncome'] as bool;
            final amount = (item['amount'] as double).toStringAsFixed(2).replaceAll('.', ',');
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                tileColor: AppColors.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.border, width: 0.7),
                ),
                leading: CircleAvatar(
                  backgroundColor: isIncome ? AppColors.incomeSoft : AppColors.surfaceSoft,
                  child: Icon(item['icon'] as IconData, color: isIncome ? AppColors.income : AppColors.primary),
                ),
                title: Text(item['title'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(item['date'] as String, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                trailing: Text(
                  '${isIncome ? '+' : '-'} R\$ $amount',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: isIncome ? AppColors.income : AppColors.expense,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
