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
  int _periodIndex = 0; // 0: Mensal, 1: Trimestral, 2: Anual
  ChartType _chartType = ChartType.bar;
  int _selectedYear = 2026;
  int _selectedMonth = 12;
  int _selectedQuarter = 4;

  static const _monthNames = [
    '', 'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho',
    'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro',
  ];

  void _prevPeriod() {
    setState(() {
      if (_periodIndex == 0) {
        if (_selectedMonth == 1) {
          _selectedMonth = 12;
          _selectedYear--;
        } else {
          _selectedMonth--;
        }
      } else if (_periodIndex == 1) {
        if (_selectedQuarter == 1) {
          _selectedQuarter = 4;
          _selectedYear--;
        } else {
          _selectedQuarter--;
        }
      } else {
        _selectedYear--;
      }
    });
  }

  void _nextPeriod() {
    setState(() {
      if (_periodIndex == 0) {
        if (_selectedMonth == 12) {
          _selectedMonth = 1;
          _selectedYear++;
        } else {
          _selectedMonth++;
        }
      } else if (_periodIndex == 1) {
        if (_selectedQuarter == 4) {
          _selectedQuarter = 1;
          _selectedYear++;
        } else {
          _selectedQuarter++;
        }
      } else {
        _selectedYear++;
      }
    });
  }

  String get _periodTitle {
    if (_periodIndex == 0) return '${_monthNames[_selectedMonth]} de $_selectedYear';
    if (_periodIndex == 1) return '$_selectedQuarterº Trimestre $_selectedYear';
    return 'Ano $_selectedYear';
  }

  List<TransactionItem> _filterByPeriod(List<TransactionItem> all) {
    return all.where((t) {
      if (t.date.year != _selectedYear) return false;
      if (_periodIndex == 0) return t.date.month == _selectedMonth;
      if (_periodIndex == 1) {
        final q = ((t.date.month - 1) ~/ 3) + 1;
        return q == _selectedQuarter;
      }
      return true;
    }).toList();
  }

  void _exportReport(String format) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        content: Text('Relatório "$_periodTitle" exportado em $format com sucesso!'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final periodItems = _filterByPeriod(nexoStore.transactions);
        final expenses = periodItems.where((t) => !t.isIncome).toList();
        final incomes = periodItems.where((t) => t.isIncome).toList();

        final totalExp = expenses.fold(0.0, (s, t) => s + t.amount);
        final totalInc = incomes.fold(0.0, (s, t) => s + t.amount);

        final byCat = <String, double>{};
        for (final e in expenses) {
          byCat[e.category] = (byCat[e.category] ?? 0.0) + e.amount;
        }
        final entries = byCat.entries.toList();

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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(icon: const Icon(Icons.chevron_left_rounded), onPressed: _prevPeriod),
                  Text(_periodTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  IconButton(icon: const Icon(Icons.chevron_right_rounded), onPressed: _nextPeriod),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Gráfico:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(width: 10),
                  _ChipButton(label: 'Barras', selected: _chartType == ChartType.bar, onTap: () => setState(() => _chartType = ChartType.bar)),
                  const SizedBox(width: 6),
                  _ChipButton(label: 'Linha', selected: _chartType == ChartType.line, onTap: () => setState(() => _chartType = ChartType.line)),
                  const SizedBox(width: 6),
                  _ChipButton(label: 'Pizza', selected: _chartType == ChartType.pie, onTap: () => setState(() => _chartType = ChartType.pie)),
                ],
              ),
              const SizedBox(height: 16),
              if (entries.isEmpty)
                const Card(
                  child: EmptyStateView(
                    icon: Icons.bar_chart_rounded,
                    title: 'Sem despesas neste período',
                    subtitle: 'Altere o mês/período acima ou registre novas despesas.',
                  ),
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 220,
                          width: double.infinity,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 240),
                            child: CustomPaint(
                              key: ValueKey('${_chartType.name}_$_periodTitle'),
                              size: const Size(double.infinity, 220),
                              painter: _PolishedChartPainter(entries: entries, type: _chartType),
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
              Row(
                children: [
                  Expanded(
                    child: Card(
                      color: AppColors.incomeSoft,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Receitas no período', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            const SizedBox(height: 4),
                            Text('R\$ ${totalInc.toStringAsFixed(2).replaceAll('.', ',')}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.income)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Card(
                      color: AppColors.expenseSoft,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Despesas no período', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            const SizedBox(height: 4),
                            Text('R\$ ${totalExp.toStringAsFixed(2).replaceAll('.', ',')}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.expense)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Exportar relatório', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _exportReport('CSV (Planilha)'),
                      icon: const Icon(Icons.table_chart_outlined, size: 18),
                      label: const Text('CSV'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _exportReport('XLSX (Excel)'),
                      icon: const Icon(Icons.grid_on_rounded, size: 18),
                      label: const Text('XLSX'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _exportReport('PDF (Resumo)'),
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                      label: const Text('PDF'),
                    ),
                  ),
                ],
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

class _PolishedChartPainter extends CustomPainter {
  final List<MapEntry<String, double>> entries;
  final ChartType type;

  _PolishedChartPainter({required this.entries, required this.type});

  @override
  void paint(Canvas canvas, Size size) {
    final maxVal = entries.map((e) => e.value).reduce(math.max);
    if (maxVal <= 0) return;

    const leftPad = 48.0;
    const bottomPad = 24.0;
    final chartW = size.width - leftPad;
    final chartH = size.height - bottomPad;

    if (type != ChartType.pie) {
      final gridPaint = Paint()
        ..color = AppColors.border
        ..strokeWidth = 0.8;
      for (var i = 0; i <= 3; i++) {
        final y = chartH * (i / 3);
        canvas.drawLine(Offset(leftPad, y), Offset(size.width, y), gridPaint);
        final val = (maxVal * (1 - i / 3)).round();
        final tp = TextPainter(
          text: TextSpan(text: 'R\$$val', style: const TextStyle(color: AppColors.textSecondary, fontSize: 10)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(0, y - 6));
      }
    }

    if (type == ChartType.bar) {
      final barW = math.min(38.0, (chartW / entries.length) * 0.55);
      final step = chartW / entries.length;
      for (var i = 0; i < entries.length; i++) {
        final h = (entries[i].value / maxVal) * (chartH - 12);
        final x = leftPad + step * i + (step - barW) / 2;
        final y = chartH - h;
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, y, barW, h), const Radius.circular(8)),
          Paint()..color = _palette[i % _palette.length],
        );
        final label = entries[i].key.length > 7 ? '${entries[i].key.substring(0, 6)}.' : entries[i].key;
        final tp = TextPainter(
          text: TextSpan(text: label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 10)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x + (barW - tp.width) / 2, chartH + 6));
      }
    } else if (type == ChartType.line) {
      final path = Path();
      final step = entries.length > 1 ? chartW / (entries.length - 1) : chartW / 2;
      final points = <Offset>[];
      for (var i = 0; i < entries.length; i++) {
        final x = leftPad + (entries.length > 1 ? step * i : chartW / 2);
        final y = chartH - ((entries[i].value / maxVal) * (chartH - 16)) - 6;
        points.add(Offset(x, y));
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.primary
          ..strokeWidth = 3.0
          ..style = PaintingStyle.stroke,
      );
      for (var i = 0; i < points.length; i++) {
        canvas.drawCircle(points[i], 5.5, Paint()..color = AppColors.primary);
        canvas.drawCircle(points[i], 2.5, Paint()..color = Colors.white);
      }
    } else {
      final total = entries.fold(0.0, (s, e) => s + e.value);
      final center = Offset(size.width / 2, size.height / 2);
      final radius = math.min(size.width, size.height) * 0.38;
      var startAngle = -math.pi / 2;
      for (var i = 0; i < entries.length; i++) {
        final sweep = (entries[i].value / total) * 2 * math.pi;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          startAngle,
          sweep,
          false,
          Paint()
            ..color = _palette[i % _palette.length]
            ..style = PaintingStyle.stroke
            ..strokeWidth = 30,
        );
        startAngle += sweep;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PolishedChartPainter oldDelegate) =>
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
          style: TextStyle(color: selected ? Colors.white : AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ),
    );
  }
}
