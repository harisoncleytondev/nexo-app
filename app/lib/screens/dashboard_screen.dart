import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'new_transaction_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _hideBalance = false;

  @override
  Widget build(BuildContext context) {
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
          // Balance Card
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
                    const Text(
                      'Saldo atual',
                      style: TextStyle(color: Colors.white70, fontSize: 15),
                    ),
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
                  _hideBalance ? 'R\$ ••••••' : 'R\$ 2.450,00',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Income & Expense Summary Row
          Row(
            children: [
              Expanded(
                child: _SummaryMiniCard(
                  title: 'Receitas',
                  amount: _hideBalance ? '••••' : 'R\$ 3.500,00',
                  icon: Icons.arrow_upward_rounded,
                  iconColor: AppColors.income,
                  bgColor: AppColors.incomeSoft,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryMiniCard(
                  title: 'Despesas',
                  amount: _hideBalance ? '••••' : 'R\$ 1.050,00',
                  icon: Icons.arrow_downward_rounded,
                  iconColor: AppColors.expense,
                  bgColor: AppColors.expenseSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Category Breakdown
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Por categoria',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              TextButton(
                onPressed: () {},
                child: const Text('Ver mais >', style: TextStyle(color: AppColors.primary)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  SizedBox(
                    width: 110,
                    height: 110,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 100,
                          height: 100,
                          child: CircularProgressIndicator(
                            value: 0.75,
                            strokeWidth: 16,
                            backgroundColor: AppColors.surfaceSoft,
                            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                          ),
                        ),
                        const Text('100%', style: TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  const Expanded(
                    child: Column(
                      children: [
                        _CategoryLegendRow(color: AppColors.primary, label: 'Alimentação', pct: '40%'),
                        SizedBox(height: 8),
                        _CategoryLegendRow(color: Color(0xFF38BDF8), label: 'Transporte', pct: '30%'),
                        SizedBox(height: 8),
                        _CategoryLegendRow(color: Color(0xFFA3E635), label: 'Lazer', pct: '20%'),
                        SizedBox(height: 8),
                        _CategoryLegendRow(color: AppColors.warning, label: 'Outros', pct: '10%'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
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
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(18),
      ),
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

class _CategoryLegendRow extends StatelessWidget {
  final Color color;
  final String label;
  final String pct;

  const _CategoryLegendRow({required this.color, required this.label, required this.pct});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
        Text(pct, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      ],
    );
  }
}
