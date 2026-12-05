import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _periodIndex = 0; // 0: Mensal, 1: Trimestral, 2: Anual
  final List<double> _bars = [0.55, 0.78, 0.92, 0.64, 0.80];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Text('Relatórios', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              _PeriodChip(label: 'Mensal', selected: _periodIndex == 0, onTap: () => setState(() => _periodIndex = 0)),
              const SizedBox(width: 8),
              _PeriodChip(label: 'Trimestral', selected: _periodIndex == 1, onTap: () => setState(() => _periodIndex = 1)),
              const SizedBox(width: 8),
              _PeriodChip(label: 'Anual', selected: _periodIndex == 2, onTap: () => setState(() => _periodIndex = 2)),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(icon: const Icon(Icons.chevron_left_rounded), onPressed: () {}),
              const Text('Novembro de 2026', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              IconButton(icon: const Icon(Icons.chevron_right_rounded), onPressed: () {}),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                height: 160,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: _bars.asMap().entries.map((entry) {
                    final isHighlight = entry.key == 0 || entry.key == 2;
                    return Container(
                      width: 28,
                      height: 130 * entry.value,
                      decoration: BoxDecoration(
                        color: isHighlight ? AppColors.primary : AppColors.primaryLight.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: AppColors.surfaceSoft,
            child: const Padding(
              padding: EdgeInsets.all(18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Despesas do mês', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                      SizedBox(height: 4),
                      Text('R\$ 1.050,00', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  Row(
                    children: [
                      Icon(Icons.arrow_downward_rounded, color: AppColors.primary, size: 18),
                      SizedBox(width: 4),
                      Text('12%', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 16)),
                    ],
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

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodChip({required this.label, required this.selected, required this.onTap});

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
