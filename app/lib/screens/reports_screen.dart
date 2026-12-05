import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state_view.dart';

enum ChartType { bar, line, pie }

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _periodIndex = 0;
  ChartType _chartType = ChartType.bar;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final byCategory = nexoStore.expenseByCategory;
        final totalExpense = nexoStore.totalExpense;
        final entries = byCategory.entries.toList();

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
                  _ChipButton(label: 'Mensal', selected: _periodIndex == 0, onTap: () => setState(() => _periodIndex = 0)),
                  const SizedBox(width: 8),
                  _ChipButton(label: 'Trimestral', selected: _periodIndex == 1, onTap: () => setState(() => _periodIndex = 1)),
                  const SizedBox(width: 8),
                  _ChipButton(label: 'Anual', selected: _periodIndex == 2, onTap: () => setState(() => _periodIndex = 2)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('Tipo de gráfico:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(width: 10),
                  _ChipButton(label: 'Barras', selected: _chartType == ChartType.bar, onTap: () => setState(() => _chartType = ChartType.bar)),
                  const SizedBox(width: 6),
                  _ChipButton(label: 'Linha', selected: _chartType == ChartType.line, onTap: () => setState(() => _chartType = ChartType.line)),
                  const SizedBox(width: 6),
                  _ChipButton(label: 'Pizza', selected: _chartType == ChartType.pie, onTap: () => setState(() => _chartType = ChartType.pie)),
                ],
              ),
              const SizedBox(height: 18),
              if (entries.isEmpty)
                const Card(
                  child: EmptyStateView(
                    icon: Icons.bar_chart_rounded,
                    title: 'Sem dados para o gráfico',
                    subtitle: 'Registre despesas para visualizar os gráficos por categoria.',
                  ),
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 210,
                          width: double.infinity,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            child: CustomPaint(
                              key: ValueKey(_chartType),
                              size: const Size(double.infinity, 210),
                              painter: _ReportChartPainter(entries: entries, type: _chartType),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 14,
                          runSpacing: 6,
                          children: entries.asMap().entries.map((e) {
                            final color = _palette[e.key % _palette.length];
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                                const SizedBox(width: 6),
                                Text('${e.value.key} (R\$ ${e.value.value.toStringAsFixed(0)})', style: const TextStyle(fontSize: 12)),
                              ],
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Card(
                color: AppColors.surfaceSoft,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Despesas totais', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text('R\$ ${totalExpense.toStringAsFixed(2).replaceAll('.', ',')}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                        ],
                      ),
                      Text(
                        '${entries.length} categorias',
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                    ],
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

const _palette = [
  AppColors.primary,
  Color(0xFF38BDF8),
  Color(0xFF22C55E),
  AppColors.warning,
  AppColors.expense,
];

class _ReportChartPainter extends CustomPainter {
  final List<MapEntry<String, double>> entries;
  final ChartType type;

  _ReportChartPainter({required this.entries, required this.type});

  @override
  void paint(Canvas canvas, Size size) {
    final maxVal = entries.map((e) => e.value).reduce(math.max);
    if (maxVal <= 0) return;

    if (type == ChartType.bar) {
      final barWidth = math.min(40.0, (size.width / entries.length) * 0.55);
      final step = size.width / entries.length;
      for (var i = 0; i < entries.length; i++) {
        final h = (entries[i].value / maxVal) * (size.height - 24);
        final x = step * i + (step - barWidth) / 2;
        final y = size.height - h;
        final paint = Paint()..color = _palette[i % _palette.length];
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, y, barWidth, h), const Radius.circular(8)),
          paint,
        );
      }
    } else if (type == ChartType.line) {
      final path = Path();
      final step = entries.length > 1 ? size.width / (entries.length - 1) : size.width / 2;
      final points = <Offset>[];
      for (var i = 0; i < entries.length; i++) {
        final x = entries.length > 1 ? step * i : size.width / 2;
        final y = size.height - ((entries[i].value / maxVal) * (size.height - 32)) - 12;
        points.add(Offset(x, y));
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final linePaint = Paint()
        ..color = AppColors.primary
        ..strokeWidth = 3.2
        ..style = PaintingStyle.stroke;
      canvas.drawPath(path, linePaint);
      for (final p in points) {
        canvas.drawCircle(p, 5.5, Paint()..color = AppColors.primary);
        canvas.drawCircle(p, 2.5, Paint()..color = Colors.white);
      }
    } else {
      final total = entries.fold(0.0, (s, e) => s + e.value);
      final center = Offset(size.width / 2, size.height / 2);
      final radius = math.min(size.width, size.height) * 0.42;
      var startAngle = -math.pi / 2;
      for (var i = 0; i < entries.length; i++) {
        final sweep = (entries[i].value / total) * 2 * math.pi;
        final paint = Paint()
          ..color = _palette[i % _palette.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 28;
        canvas.drawArc(Rect.fromCircle(center: center, radius: radius), startAngle, sweep, false, paint);
        startAngle += sweep;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ReportChartPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.entries != entries;
}

class _ChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChipButton({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 36,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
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
