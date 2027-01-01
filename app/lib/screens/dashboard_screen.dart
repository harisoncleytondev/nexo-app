import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/hold_action_menu.dart';
import 'new_transaction_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;

  const DashboardScreen({super.key, this.onNavigateTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _hideValues = false;
  int _touchedCategoryIndex = -1;

  String _mask(String formatted) => _hideValues ? 'R\$ ••••••' : formatted;

  void _openEditInitialBalanceSheet(BuildContext context) {
    final ctrl = TextEditingController(
      text: (nexoStore.initialBalanceCents / 100.0).toStringAsFixed(2).replaceAll('.', ','),
    );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: EdgeInsets.fromLTRB(28, 28, 28, MediaQuery.of(ctx).viewInsets.bottom + 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Ajustar saldo inicial', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Text(
                  'O saldo atual do aplicativo é calculado automaticamente somando receitas e subtraindo despesas a partir do saldo inicial.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: ctrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Saldo inicial (R\$)'),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    nexoStore.setInitialBalanceCents(AppFormatters.parseToCents(ctrl.text));
                    Navigator.pop(ctx);
                  },
                  child: const Text('Salvar saldo'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final isWide = MediaQuery.of(context).size.width >= 900;
        final balanceCents = nexoStore.unifiedBalanceCents;
        final projectedCents = nexoStore.projectedBalanceCents;
        final decIncomeCents = nexoStore.incomeForMonthCents(2026, 12);
        final decExpenseCents = nexoStore.consumptionExpenseForMonthCents(2026, 12);
        final openInvCents = nexoStore.openInvoicesCents;

        final byCategory = nexoStore.categoryExpensesForPeriod([(year: 2026, month: 12)]);
        final totalCatExp = byCategory.values.fold(0.0, (s, v) => s + v);

        final upcomingBills = nexoStore.billObligations
            .where((b) => b.isActive && b.status != BillStatus.paid && b.status != BillStatus.canceled)
            .toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

        return Scaffold(
          appBar: AppBar(
            title: Text('Olá, ${nexoStore.user.name.split(' ').first}!'),
            actions: [
              if (isWide)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const NewTransactionScreen()),
                      );
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Novo lançamento'),
                  ),
                ),
              IconButton(
                tooltip: _hideValues ? 'Mostrar valores' : 'Ocultar valores',
                icon: Icon(_hideValues ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => setState(() => _hideValues = !_hideValues),
              ),
              IconButton(
                tooltip: 'Configurações',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
              ),
              const SizedBox(width: 20),
            ],
          ),
          floatingActionButton: isWide
              ? null
              : FloatingActionButton(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const NewTransactionScreen()),
                    );
                  },
                  child: const Icon(Icons.add_rounded),
                ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1060),
              child: ListView(
                padding: EdgeInsets.fromLTRB(isWide ? 28 : 20, 8, isWide ? 28 : 20, 48),
                children: [
                  if (isWide)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 6, child: _buildBalanceHero(context, balanceCents, projectedCents)),
                          const SizedBox(width: 20),
                          Expanded(flex: 5, child: _buildMonthlyPulse(decIncomeCents, decExpenseCents, openInvCents)),
                        ],
                      ),
                    )
                  else ...[
                    _buildBalanceHero(context, balanceCents, projectedCents),
                    const SizedBox(height: 16),
                    _buildMonthlyPulse(decIncomeCents, decExpenseCents, openInvCents),
                  ],
                  const SizedBox(height: 28),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: _buildCategorySection(byCategory, totalCatExp)),
                        const SizedBox(width: 24),
                        Expanded(flex: 5, child: _buildUpcomingSection(upcomingBills)),
                      ],
                    )
                  else ...[
                    _buildCategorySection(byCategory, totalCatExp),
                    const SizedBox(height: 24),
                    _buildUpcomingSection(upcomingBills),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBalanceHero(BuildContext context, int balanceCents, int projectedCents) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Saldo atual', style: TextStyle(color: Colors.white70, fontSize: 14.5)),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _openEditInitialBalanceSheet(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Ajustar saldo',
                    style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _mask(AppFormatters.currencyFromCents(balanceCents)),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Previsto após contas e faturas: ${_mask(AppFormatters.currencyFromCents(projectedCents))}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyPulse(int incomeCents, int expenseCents, int openInvoicesCents) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final softBg = isDark ? AppColors.surfaceSoftDark : AppColors.surfaceSoft;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: softBg,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Resumo de dezembro',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.arrow_upward_rounded, size: 16, color: AppColors.income),
                        SizedBox(width: 4),
                        Text('Receitas', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _mask(AppFormatters.currencyFromCents(incomeCents)),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.arrow_downward_rounded, size: 16, color: AppColors.expense),
                        SizedBox(width: 4),
                        Text('Despesas', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _mask(AppFormatters.currencyFromCents(expenseCents)),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: () => widget.onNavigateTab?.call(3),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Faturas abertas: ${_mask(AppFormatters.currencyFromCents(openInvoicesCents))}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppColors.primary),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySection(Map<String, double> byCategory, double totalCatExp) {
    final entries = byCategory.entries.take(5).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Por categoria', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                TextButton(
                  onPressed: () => widget.onNavigateTab?.call(5),
                  child: const Text('Ver mais'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (entries.isEmpty)
              EmptyStateView(
                icon: Icons.pie_chart_outline_rounded,
                title: 'Sem gastos no mês',
                subtitle: 'Registre uma despesa para acompanhar suas categorias.',
                actionLabel: 'Nova despesa',
                onAction: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NewTransactionScreen()),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final chart = SizedBox(
                    width: 136,
                    height: 136,
                    child: PieChart(
                      PieChartData(
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            setState(() {
                              if (!event.isInterestedForInteractions ||
                                  response == null ||
                                  response.touchedSection == null) {
                                _touchedCategoryIndex = -1;
                                return;
                              }
                              _touchedCategoryIndex = response.touchedSection!.touchedSectionIndex;
                            });
                          },
                        ),
                        centerSpaceRadius: 42,
                        sectionsSpace: 3,
                        sections: entries.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final isTouched = idx == _touchedCategoryIndex;
                          return PieChartSectionData(
                            color: AppColors.chartPalette[idx % AppColors.chartPalette.length],
                            value: entry.value.value,
                            radius: isTouched ? 28 : 22,
                            showTitle: false,
                          );
                        }).toList(),
                      ),
                    ),
                  );

                  final legend = Column(
                    children: entries.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final cat = entry.value.key;
                      final val = entry.value.value;
                      final pct = totalCatExp > 0 ? ((val / totalCatExp) * 100).round() : 0;
                      final color = AppColors.chartPalette[idx % AppColors.chartPalette.length];

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(
                          children: [
                            Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                cat,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$pct%',
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textSecondary,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _mask(AppFormatters.currency(val)),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );

                  if (constraints.maxWidth < 420) {
                    return Column(
                      children: [
                        Center(child: chart),
                        const SizedBox(height: 20),
                        legend,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      chart,
                      const SizedBox(width: 28),
                      Expanded(child: legend),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingSection(List<BillObligation> upcomingBills) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Próximos vencimentos', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                TextButton(
                  onPressed: () => widget.onNavigateTab?.call(2),
                  child: const Text('Ver todos'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (upcomingBills.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 36),
                child: Center(
                  child: Text('Nenhuma conta pendente.', style: TextStyle(color: AppColors.textSecondary)),
                ),
              )
            else
              ...upcomingBills.take(4).toList().asMap().entries.map((entry) {
                final idx = entry.key;
                final bill = entry.value;
                final isOverdue = bill.status == BillStatus.overdue;
                final isLast = idx == (upcomingBills.take(4).length - 1);

                return Column(
                  children: [
                    HoldActionMenu(
                      title: bill.title,
                      onDelete: () => nexoStore.deleteBillObligation(bill.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(bill.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                                  const SizedBox(height: 2),
                                  Text(
                                    isOverdue
                                        ? 'Atrasada (${AppFormatters.dayMonth(bill.dueDate)})'
                                        : 'Vence dia ${AppFormatters.dayMonth(bill.dueDate)}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: isOverdue ? AppColors.expense : AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              _mask(AppFormatters.currencyFromCents(bill.amountCents)),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () {
                                nexoStore.payObligation(bill.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Conta "${bill.title}" paga!')),
                                );
                              },
                              child: const Text('Pagar'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!isLast) Divider(height: 1, color: Theme.of(context).dividerColor),
                  ],
                );
              }),
          ],
        ),
      ),
    );
  }
}
