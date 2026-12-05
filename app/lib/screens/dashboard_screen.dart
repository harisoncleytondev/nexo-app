import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state_view.dart';
import 'new_transaction_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _hideBalance = false;

  String _fmt(double value) {
    final fixed = value.toStringAsFixed(2).replaceAll('.', ',');
    return 'R\$ $fixed';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final balance = nexoStore.currentBalance;
        final income = nexoStore.totalIncome;
        final expense = nexoStore.totalExpense;
        final byCategory = nexoStore.expenseByCategory;
        final totalExp = expense > 0 ? expense : 1.0;

        return Scaffold(
          appBar: AppBar(
            centerTitle: false,
            title: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Olá, Harison!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                Text('Aqui está seu resumo do mês', style: TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w400)),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_rounded, color: AppColors.textPrimary),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NewTransactionScreen()),
              );
            },
            icon: const Icon(Icons.add_rounded),
            label: const Text('Nova Despesa'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Saldo atual', style: TextStyle(color: Colors.white70, fontSize: 15)),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(
                            _hideBalance ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                            color: Colors.white,
                          ),
                          onPressed: () => setState(() => _hideBalance = !_hideBalance),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _hideBalance ? 'R\$ ••••••' : _fmt(balance),
                      style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _SummaryMiniCard(
                      title: 'Receitas',
                      amount: _hideBalance ? '••••' : _fmt(income),
                      icon: Icons.arrow_upward_rounded,
                      iconColor: AppColors.income,
                      bgColor: AppColors.incomeSoft,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SummaryMiniCard(
                      title: 'Despesas',
                      amount: _hideBalance ? '••••' : _fmt(expense),
                      icon: Icons.arrow_downward_rounded,
                      iconColor: AppColors.expense,
                      bgColor: AppColors.expenseSoft,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text('Por categoria', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              if (byCategory.isEmpty)
                Card(
                  child: EmptyStateView(
                    icon: Icons.pie_chart_outline_rounded,
                    title: 'Sem despesas registradas',
                    subtitle: 'Adicione sua primeira despesa para ver o gráfico por categoria.',
                    actionLabel: 'Nova Despesa',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const NewTransactionScreen()),
                    ),
                  ),
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: byCategory.entries.map((entry) {
                        final pct = ((entry.value / totalExp) * 100).round();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Text(entry.key, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
                              Text('$pct% (${_fmt(entry.value)})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryMiniCard extends StatelessWidget {
  final String title;
  final String amount;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;

  const _SummaryMiniCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surfaceSoft, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 4),
          Text(amount, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
