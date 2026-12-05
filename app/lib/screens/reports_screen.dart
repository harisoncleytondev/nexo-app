import 'dart:io';
import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/report_export_service.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state_view.dart';

enum ReportChartMode { comparisonBars, trendLine, categoryDonut }

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _periodIndex = 0; // 0: Mensal, 1: Trimestral, 2: Anual
  ReportChartMode _chartMode = ReportChartMode.comparisonBars;
  int _selectedYear = 2026;
  int _selectedMonth = 12;
  int _selectedQuarter = 4;
  int _touchedPieIndex = -1;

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
    if (_periodIndex == 0) return '${AppFormatters.monthNames[_selectedMonth]} de $_selectedYear';
    if (_periodIndex == 1) return '$_selectedQuarterº Trimestre $_selectedYear';
    return 'Ano $_selectedYear';
  }

  List<({int year, int month})> get _activePeriodMonths {
    if (_periodIndex == 0) {
      return [(year: _selectedYear, month: _selectedMonth)];
    } else if (_periodIndex == 1) {
      final startM = (_selectedQuarter - 1) * 3 + 1;
      return [
        (year: _selectedYear, month: startM),
        (year: _selectedYear, month: startM + 1),
        (year: _selectedYear, month: startM + 2),
      ];
    } else {
      return List.generate(12, (i) => (year: _selectedYear, month: i + 1));
    }
  }

  List<({int year, int month})> get _timelineMonths {
    if (_periodIndex == 0) {
      return List.generate(4, (i) {
        final dt = DateTime(_selectedYear, _selectedMonth - (3 - i), 1);
        return (year: dt.year, month: dt.month);
      });
    } else if (_periodIndex == 1) {
      return _activePeriodMonths;
    } else {
      return List.generate(12, (i) => (year: _selectedYear, month: i + 1));
    }
  }

  List<TransactionItem> _transactionsInPeriod() {
    final months = _activePeriodMonths;
    return nexoStore.transactions.where((t) {
      return months.any((m) => m.year == t.date.year && m.month == t.date.month);
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<void> _handleExport(
    String format,
    List<TransactionItem> txs,
    Map<String, double> byCat,
    double totalInc,
    double totalExp,
  ) async {
    try {
      final path = switch (format) {
        'CSV' => await ReportExportService.exportCsv(
            periodLabel: _periodTitle,
            transactions: txs,
            categoryBreakdown: byCat,
            totalIncome: totalInc,
            totalExpense: totalExp,
          ),
        'XLSX' => await ReportExportService.exportXlsx(
            periodLabel: _periodTitle,
            transactions: txs,
            categoryBreakdown: byCat,
            totalIncome: totalInc,
            totalExpense: totalExp,
          ),
        _ => await ReportExportService.exportPdf(
            periodLabel: _periodTitle,
            transactions: txs,
            categoryBreakdown: byCat,
            totalIncome: totalInc,
            totalExpense: totalExp,
          ),
      };

      if (!mounted || path == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          content: Text('Arquivo $format salvo com sucesso'),
          action: (!kIsWeb && Platform.isWindows)
              ? SnackBarAction(
                  label: 'Abrir pasta',
                  onPressed: () => ReportExportService.revealFileInExplorer(path),
                )
              : null,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Falha ao exportar relatório: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final isWide = MediaQuery.of(context).size.width >= 940;
        final activeMonths = _activePeriodMonths;
        final timeline = _timelineMonths;

        final totalIncomeCents = activeMonths.fold(
          0,
          (sum, ym) => sum + nexoStore.incomeForMonthCents(ym.year, ym.month),
        );
        final totalExpenseCents = activeMonths.fold(
          0,
          (sum, ym) => sum + nexoStore.consumptionExpenseForMonthCents(ym.year, ym.month),
        );
        final netCents = totalIncomeCents - totalExpenseCents;

        final byCategory = nexoStore.categoryExpensesForPeriod(activeMonths);
        final periodTransactions = _transactionsInPeriod();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Relatórios'),
            actions: [
              PopupMenuButton<String>(
                tooltip: 'Exportar relatório',
                onSelected: (fmt) => _handleExport(
                  fmt,
                  periodTransactions,
                  byCategory,
                  totalIncomeCents / 100.0,
                  totalExpenseCents / 100.0,
                ),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'PDF', child: Text('Exportar resumo em PDF')),
                  PopupMenuItem(value: 'XLSX', child: Text('Exportar planilha Excel (.xlsx)')),
                  PopupMenuItem(value: 'CSV', child: Text('Exportar dados em CSV')),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.download_rounded, size: 18, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text(
                        'Exportar',
                        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
            ],
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1060),
              child: ListView(
                padding: EdgeInsets.fromLTRB(isWide ? 28 : 20, 8, isWide ? 28 : 20, 48),
                children: [
                  // Clean Period Bar
                  Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _PeriodPill(label: 'Mensal', selected: _periodIndex == 0, onTap: () => setState(() => _periodIndex = 0)),
                          const SizedBox(width: 8),
                          _PeriodPill(label: 'Trimestral', selected: _periodIndex == 1, onTap: () => setState(() => _periodIndex = 1)),
                          const SizedBox(width: 8),
                          _PeriodPill(label: 'Anual', selected: _periodIndex == 2, onTap: () => setState(() => _periodIndex = 2)),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(icon: const Icon(Icons.chevron_left_rounded), onPressed: _prevPeriod),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minWidth: 170),
                            child: Text(
                              _periodTitle,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                          ),
                          IconButton(icon: const Icon(Icons.chevron_right_rounded), onPressed: _nextPeriod),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Quiet Inline Summary Strip (Single calm card instead of 3 heavy boxes)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                      child: Wrap(
                        spacing: 32,
                        runSpacing: 16,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          _InlineStat(
                            label: 'Receitas',
                            value: AppFormatters.currencyFromCents(totalIncomeCents),
                            color: AppColors.income,
                          ),
                          _InlineStat(
                            label: 'Despesas',
                            value: AppFormatters.currencyFromCents(totalExpenseCents),
                            color: AppColors.expense,
                          ),
                          _InlineStat(
                            label: 'Resultado do período',
                            value: AppFormatters.currencyFromCents(netCents),
                            color: netCents >= 0 ? AppColors.primary : AppColors.expense,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Spacious Chart + Category Breakdown
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 7,
                          child: _buildChartCard(timeline, byCategory, totalExpenseCents / 100.0),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 5,
                          child: _buildCategoryRankingCard(byCategory, totalExpenseCents / 100.0),
                        ),
                      ],
                    )
                  else ...[
                    _buildChartCard(timeline, byCategory, totalExpenseCents / 100.0),
                    const SizedBox(height: 24),
                    _buildCategoryRankingCard(byCategory, totalExpenseCents / 100.0),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChartCard(
    List<({int year, int month})> timeline,
    Map<String, double> byCategory,
    double totalExpense,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  switch (_chartMode) {
                    ReportChartMode.comparisonBars => 'Comparativo mensal',
                    ReportChartMode.trendLine => 'Evolução ao longo do tempo',
                    ReportChartMode.categoryDonut => 'Proporção por categoria',
                  },
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MiniModeChip(
                      label: 'Barras',
                      selected: _chartMode == ReportChartMode.comparisonBars,
                      onTap: () => setState(() => _chartMode = ReportChartMode.comparisonBars),
                    ),
                    const SizedBox(width: 6),
                    _MiniModeChip(
                      label: 'Linha',
                      selected: _chartMode == ReportChartMode.trendLine,
                      onTap: () => setState(() => _chartMode = ReportChartMode.trendLine),
                    ),
                    const SizedBox(width: 6),
                    _MiniModeChip(
                      label: 'Rosca',
                      selected: _chartMode == ReportChartMode.categoryDonut,
                      onTap: () => setState(() => _chartMode = ReportChartMode.categoryDonut),
                    ),
                  ],
                ),
              ],
            ),
            if (_chartMode != ReportChartMode.categoryDonut) ...[
              const SizedBox(height: 16),
              const Row(
                children: [
                  _LegendDot(color: AppColors.income, label: 'Receitas'),
                  SizedBox(width: 20),
                  _LegendDot(color: AppColors.expense, label: 'Despesas'),
                ],
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              height: 270,
              child: switch (_chartMode) {
                ReportChartMode.comparisonBars => _buildGroupedBarChart(timeline),
                ReportChartMode.trendLine => _buildTrendLineChart(timeline),
                ReportChartMode.categoryDonut => _buildCategoryDonutChart(byCategory, totalExpense),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupedBarChart(List<({int year, int month})> timeline) {
    double maxY = 100.0;
    final points = <({String label, double inc, double exp})>[];
    for (final ym in timeline) {
      final inc = nexoStore.incomeForMonthCents(ym.year, ym.month) / 100.0;
      final exp = nexoStore.consumptionExpenseForMonthCents(ym.year, ym.month) / 100.0;
      maxY = math.max(maxY, math.max(inc, exp));
      points.add((label: AppFormatters.shortMonthNames[ym.month], inc: inc, exp: exp));
    }

    if (points.every((p) => p.inc == 0 && p.exp == 0)) {
      return const EmptyStateView(
        icon: Icons.bar_chart_rounded,
        title: 'Sem dados nesta janela',
        subtitle: 'Altere o período acima para meses com movimentações.',
      );
    }

    final roundedMaxY = maxY * 1.2;
    final interval = roundedMaxY / 4;

    return BarChart(
      BarChartData(
        maxY: roundedMaxY,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final kind = rodIndex == 0 ? 'Receitas' : 'Despesas';
              return BarTooltipItem(
                '${points[groupIndex].label}\n$kind: ${AppFormatters.currency(rod.toY)}',
                const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
              );
            },
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: interval > 0 ? interval : 100,
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 64,
              interval: interval > 0 ? interval : 100,
              getTitlesWidget: (val, _) => Text(
                AppFormatters.compactCurrency(val),
                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= points.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(points[idx].label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                );
              },
            ),
          ),
        ),
        barGroups: points.asMap().entries.map((entry) {
          final i = entry.key;
          final p = entry.value;
          final barW = timeline.length > 6 ? 10.0 : 18.0;
          return BarChartGroupData(
            x: i,
            barsSpace: 6,
            barRods: [
              BarChartRodData(
                toY: p.inc,
                color: AppColors.income,
                width: barW,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              ),
              BarChartRodData(
                toY: p.exp,
                color: AppColors.expense,
                width: barW,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTrendLineChart(List<({int year, int month})> timeline) {
    double maxY = 100.0;
    final incSpots = <FlSpot>[];
    final expSpots = <FlSpot>[];

    for (var i = 0; i < timeline.length; i++) {
      final ym = timeline[i];
      final inc = nexoStore.incomeForMonthCents(ym.year, ym.month) / 100.0;
      final exp = nexoStore.consumptionExpenseForMonthCents(ym.year, ym.month) / 100.0;
      maxY = math.max(maxY, math.max(inc, exp));
      incSpots.add(FlSpot(i.toDouble(), inc));
      expSpots.add(FlSpot(i.toDouble(), exp));
    }

    if (incSpots.every((s) => s.y == 0) && expSpots.every((s) => s.y == 0)) {
      return const EmptyStateView(
        icon: Icons.show_chart_rounded,
        title: 'Sem histórico nesta janela',
        subtitle: 'Altere o período acima para visualizar a curva.',
      );
    }

    final roundedMaxY = maxY * 1.2;
    final interval = roundedMaxY / 4;

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: roundedMaxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: interval > 0 ? interval : 100,
        ),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) => spots.map((spot) {
              final label = spot.barIndex == 0 ? 'Receita' : 'Despesa';
              return LineTooltipItem(
                '$label: ${AppFormatters.currency(spot.y)}',
                const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
              );
            }).toList(),
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 64,
              interval: interval > 0 ? interval : 100,
              getTitlesWidget: (val, _) => Text(
                AppFormatters.compactCurrency(val),
                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 32,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= timeline.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    AppFormatters.shortMonthNames[timeline[idx].month],
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: incSpots,
            isCurved: true,
            preventCurveOverShooting: true,
            color: AppColors.income,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(show: true, color: AppColors.income.withValues(alpha: 0.08)),
          ),
          LineChartBarData(
            spots: expSpots,
            isCurved: true,
            preventCurveOverShooting: true,
            color: AppColors.expense,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(show: true, color: AppColors.expense.withValues(alpha: 0.06)),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryDonutChart(Map<String, double> byCategory, double totalExpense) {
    final entries = byCategory.entries.toList();
    if (entries.isEmpty) {
      return const EmptyStateView(
        icon: Icons.donut_large_rounded,
        title: 'Sem despesas no período',
        subtitle: 'Não há gastos registrados neste intervalo.',
      );
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        PieChart(
          PieChartData(
            pieTouchData: PieTouchData(
              touchCallback: (event, response) {
                setState(() {
                  if (!event.isInterestedForInteractions ||
                      response == null ||
                      response.touchedSection == null) {
                    _touchedPieIndex = -1;
                    return;
                  }
                  _touchedPieIndex = response.touchedSection!.touchedSectionIndex;
                });
              },
            ),
            centerSpaceRadius: 68,
            sectionsSpace: 3,
            sections: entries.asMap().entries.map((e) {
              final idx = e.key;
              final val = e.value.value;
              final touched = idx == _touchedPieIndex;
              return PieChartSectionData(
                color: AppColors.chartPalette[idx % AppColors.chartPalette.length],
                value: val,
                radius: touched ? 46 : 38,
                showTitle: false,
              );
            }).toList(),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Despesas', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
            const SizedBox(height: 2),
            Text(
              AppFormatters.compactCurrency(totalExpense),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCategoryRankingCard(Map<String, double> byCategory, double totalExpense) {
    final entries = byCategory.entries.toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Gastos por categoria', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 20),
            if (entries.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text('Sem gastos registrados neste período.', style: TextStyle(color: AppColors.textSecondary)),
                ),
              )
            else
              ...entries.asMap().entries.map((entry) {
                final idx = entry.key;
                final name = entry.value.key;
                final val = entry.value.value;
                final ratio = totalExpense > 0 ? (val / totalExpense) : 0.0;
                final color = AppColors.chartPalette[idx % AppColors.chartPalette.length];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          ),
                          Text(
                            '${(ratio * 100).round()}%',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            AppFormatters.currency(val),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 5,
                          backgroundColor: color.withValues(alpha: 0.12),
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _InlineStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _InlineStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _PeriodPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodPill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 38,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : (isDark ? AppColors.surfaceSoftDark : AppColors.surfaceSoft),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimary),
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }
}

class _MiniModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MiniModeChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : (isDark ? AppColors.surfaceSoftDark : AppColors.surfaceSoft),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimary),
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
      ],
    );
  }
}
