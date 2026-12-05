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
    if (_periodIndex == 1) return '$_selectedQuarterº Trimestre de $_selectedYear';
    return 'Ano $_selectedYear';
  }

  /// Months strictly inside the selected period (used for totals, category breakdown, and export).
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

  /// Months displayed on temporal charts (Mensal shows a 4-month trailing window so comparison is meaningful!).
  List<({int year, int month})> get _timelineMonths {
    if (_periodIndex == 0) {
      final list = <({int year, int month})>[];
      for (var offset = 3; offset >= 0; offset--) {
        final dt = DateTime(_selectedYear, _selectedMonth - offset, 1);
        list.add((year: dt.year, month: dt.month));
      }
      return list;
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
      String path;
      if (format == 'CSV') {
        path = await ReportExportService.exportCsv(
          periodLabel: _periodTitle,
          transactions: txs,
          categoryBreakdown: byCat,
          totalIncome: totalInc,
          totalExpense: totalExp,
        );
      } else if (format == 'XLSX') {
        path = await ReportExportService.exportXlsx(
          periodLabel: _periodTitle,
          transactions: txs,
          categoryBreakdown: byCat,
          totalIncome: totalInc,
          totalExpense: totalExp,
        );
      } else {
        path = await ReportExportService.exportPdf(
          periodLabel: _periodTitle,
          transactions: txs,
          categoryBreakdown: byCat,
          totalIncome: totalInc,
          totalExpense: totalExp,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          content: Text('Arquivo $format salvo em: $path'),
          action: (!kIsWeb && Platform.isWindows)
              ? SnackBarAction(
                  label: 'Abrir Pasta',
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

        // Month-over-month variation for Mensal mode
        double? prevMonthDiffPct;
        if (_periodIndex == 0) {
          final prevDt = DateTime(_selectedYear, _selectedMonth - 1, 1);
          final prevExp = nexoStore.consumptionExpenseForMonthCents(prevDt.year, prevDt.month);
          if (prevExp > 0) {
            prevMonthDiffPct = ((totalExpenseCents - prevExp) / prevExp) * 100.0;
          }
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Relatórios & Análise Financeira'),
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                children: [
                  // Top Controls Row: Period Mode + Period Selector + Chart Type
                  Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 0, label: Text('Mensal')),
                          ButtonSegment(value: 1, label: Text('Trimestral')),
                          ButtonSegment(value: 2, label: Text('Anual')),
                        ],
                        selected: {_periodIndex},
                        onSelectionChanged: (s) => setState(() => _periodIndex = s.first),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardTheme.color,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Theme.of(context).dividerColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Período anterior',
                              icon: const Icon(Icons.chevron_left_rounded),
                              onPressed: _prevPeriod,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                _periodTitle,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Próximo período',
                              icon: const Icon(Icons.chevron_right_rounded),
                              onPressed: _nextPeriod,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 3 Summary KPI Cards for Selected Period
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 720 ? 3 : 1;
                      final w = (constraints.maxWidth - (12 * (cols - 1))) / cols;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: w,
                            child: _MetricSummaryCard(
                              label: 'Receitas no período',
                              value: AppFormatters.currencyFromCents(totalIncomeCents),
                              detail: '${periodTransactions.where((t) => t.isIncome).length} entradas',
                              color: AppColors.income,
                            ),
                          ),
                          SizedBox(
                            width: w,
                            child: _MetricSummaryCard(
                              label: 'Despesas de consumo',
                              value: AppFormatters.currencyFromCents(totalExpenseCents),
                              detail: prevMonthDiffPct == null
                                  ? '${byCategory.length} categorias ativas'
                                  : '${prevMonthDiffPct >= 0 ? '+' : ''}${prevMonthDiffPct.toStringAsFixed(1)}% vs mês anterior',
                              color: AppColors.expense,
                            ),
                          ),
                          SizedBox(
                            width: w,
                            child: _MetricSummaryCard(
                              label: 'Resultado líquido',
                              value: AppFormatters.currencyFromCents(netCents),
                              detail: netCents >= 0 ? 'Superávit no período' : 'Déficit no período',
                              color: netCents >= 0 ? AppColors.primary : AppColors.expense,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  // Chart Mode Selector
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('Visualização:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      ChoiceChip(
                        avatar: const Icon(Icons.bar_chart_rounded, size: 17),
                        label: const Text('Comparativo (Barras)'),
                        selected: _chartMode == ReportChartMode.comparisonBars,
                        onSelected: (_) => setState(() => _chartMode = ReportChartMode.comparisonBars),
                      ),
                      ChoiceChip(
                        avatar: const Icon(Icons.show_chart_rounded, size: 17),
                        label: const Text('Evolução Temporal (Linha)'),
                        selected: _chartMode == ReportChartMode.trendLine,
                        onSelected: (_) => setState(() => _chartMode = ReportChartMode.trendLine),
                      ),
                      ChoiceChip(
                        avatar: const Icon(Icons.donut_large_rounded, size: 17),
                        label: const Text('Por Categoria (Rosca)'),
                        selected: _chartMode == ReportChartMode.categoryDonut,
                        onSelected: (_) => setState(() => _chartMode = ReportChartMode.categoryDonut),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Main Chart + Category Ranking Side-by-Side on Wide Screens
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 7,
                          child: _buildChartCard(timeline, byCategory, totalExpenseCents / 100.0),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 5,
                          child: _buildCategoryRankingCard(byCategory, totalExpenseCents / 100.0),
                        ),
                      ],
                    )
                  else ...[
                    _buildChartCard(timeline, byCategory, totalExpenseCents / 100.0),
                    const SizedBox(height: 16),
                    _buildCategoryRankingCard(byCategory, totalExpenseCents / 100.0),
                  ],

                  const SizedBox(height: 20),

                  // Real Export Panel (CSV, XLSX, PDF)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Wrap(
                        spacing: 16,
                        runSpacing: 14,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Exportação Oficial de Dados e Relatórios',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Gera arquivo real na sua pasta Downloads referente a "$_periodTitle" (BRL).',
                                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              SizedBox(
                                width: 135,
                                height: 42,
                                child: OutlinedButton.icon(
                                  onPressed: () => _handleExport(
                                    'CSV',
                                    periodTransactions,
                                    byCategory,
                                    totalIncomeCents / 100.0,
                                    totalExpenseCents / 100.0,
                                  ),
                                  icon: const Icon(Icons.table_rows_outlined, size: 17),
                                  label: const Text('CSV'),
                                ),
                              ),
                              SizedBox(
                                width: 145,
                                height: 42,
                                child: OutlinedButton.icon(
                                  onPressed: () => _handleExport(
                                    'XLSX',
                                    periodTransactions,
                                    byCategory,
                                    totalIncomeCents / 100.0,
                                    totalExpenseCents / 100.0,
                                  ),
                                  icon: const Icon(Icons.grid_on_rounded, size: 17),
                                  label: const Text('Excel XLSX'),
                                ),
                              ),
                              SizedBox(
                                width: 155,
                                height: 42,
                                child: ElevatedButton.icon(
                                  onPressed: () => _handleExport(
                                    'PDF',
                                    periodTransactions,
                                    byCategory,
                                    totalIncomeCents / 100.0,
                                    totalExpenseCents / 100.0,
                                  ),
                                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 17),
                                  label: const Text('Resumo PDF'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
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
    final subtitle = switch (_chartMode) {
      ReportChartMode.comparisonBars =>
        _periodIndex == 0 ? 'Comparativo dos últimos 4 meses até ${AppFormatters.shortMonthNames[_selectedMonth]}/$_selectedYear' : 'Receitas vs Despesas por mês do período',
      ReportChartMode.trendLine => 'Curva de evolução de entradas e saídas ao longo dos meses',
      ReportChartMode.categoryDonut => 'Participação percentual de cada categoria nas despesas de $_periodTitle',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              switch (_chartMode) {
                ReportChartMode.comparisonBars => 'Receitas vs Despesas de Consumo',
                ReportChartMode.trendLine => 'Evolução Mensal (Receitas x Despesas)',
                ReportChartMode.categoryDonut => 'Distribuição por Categoria',
              },
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
            const SizedBox(height: 14),
            if (_chartMode != ReportChartMode.categoryDonut)
              const Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    _LegendDot(color: AppColors.income, label: 'Receitas Efetivadas'),
                    SizedBox(width: 18),
                    _LegendDot(color: AppColors.expense, label: 'Despesas de Consumo'),
                  ],
                ),
              ),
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
        title: 'Sem movimentações nesta janela',
        subtitle: 'Navegue para meses com lançamentos (ex: Out–Dez 2026) ou registre dados.',
      );
    }

    final roundedMaxY = (maxY * 1.2);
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
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= points.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    points[idx].label,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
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
        title: 'Sem histórico para traçar linha',
        subtitle: 'Adicione movimentações para visualizar a tendência mensal.',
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
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final label = spot.barIndex == 0 ? 'Receita' : 'Despesa';
                return LineTooltipItem(
                  '$label: ${AppFormatters.currency(spot.y)}',
                  const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                );
              }).toList();
            },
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
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 30,
              getTitlesWidget: (val, _) {
                final idx = val.toInt();
                if (idx < 0 || idx >= timeline.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    AppFormatters.shortMonthNames[timeline[idx].month],
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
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
            barWidth: 3.2,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(show: true, color: AppColors.income.withValues(alpha: 0.10)),
          ),
          LineChartBarData(
            spots: expSpots,
            isCurved: true,
            preventCurveOverShooting: true,
            color: AppColors.expense,
            barWidth: 3.2,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(show: true, color: AppColors.expense.withValues(alpha: 0.08)),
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
        subtitle: 'Não há gastos registrados para gerar o gráfico de rosca.',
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
            centerSpaceRadius: 62,
            sectionsSpace: 2,
            sections: entries.asMap().entries.map((e) {
              final idx = e.key;
              final val = e.value.value;
              final pct = totalExpense > 0 ? (val / totalExpense) * 100 : 0.0;
              final touched = idx == _touchedPieIndex;
              return PieChartSectionData(
                color: AppColors.chartPalette[idx % AppColors.chartPalette.length],
                value: val,
                radius: touched ? 54 : 46,
                title: pct >= 8 ? '${pct.toStringAsFixed(0)}%' : '',
                titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
              );
            }).toList(),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Total', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            Text(
              AppFormatters.compactCurrency(totalExpense),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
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
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Detalhamento por Categoria', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('Ranking de consumo em $_periodTitle', style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            if (entries.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text('Sem despesas neste período.', style: TextStyle(color: AppColors.textSecondary)),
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
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                          ),
                          Text(
                            '${(ratio * 100).toStringAsFixed(1)}% • ${AppFormatters.currency(val)}',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 7,
                          backgroundColor: color.withValues(alpha: 0.14),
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

class _MetricSummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final String detail;
  final Color color;

  const _MetricSummaryCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 4),
            Text(detail, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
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
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
