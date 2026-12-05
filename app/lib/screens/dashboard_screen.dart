import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state_view.dart';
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

  void _showAddAccountSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final instCtrl = TextEditingController();
    final initialCtrl = TextEditingController(text: '0,00');
    String type = 'Conta Corrente';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Nova Conta ou Carteira', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nome da conta (ex: Itaú, Cofre)'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    decoration: const InputDecoration(labelText: 'Tipo'),
                    items: ['Conta Corrente', 'Poupança', 'Reserva', 'Dinheiro']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setModalState(() => type = v ?? type),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: instCtrl,
                    decoration: const InputDecoration(labelText: 'Instituição (opcional)'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: initialCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Saldo inicial (R\$)'),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      final name = nameCtrl.text.trim();
                      if (name.isEmpty) return;
                      nexoStore.addAccount(AccountWallet(
                        id: 'acc_${DateTime.now().millisecondsSinceEpoch}',
                        name: name,
                        type: type,
                        institution: instCtrl.text.trim(),
                        initialBalanceCents: AppFormatters.parseToCents(initialCtrl.text),
                      ));
                      Navigator.pop(ctx);
                    },
                    child: const Text('Adicionar Conta'),
                  ),
                ],
              ),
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
        final isWide = MediaQuery.of(context).size.width >= 980;
        final balanceCents = nexoStore.consolidatedBalanceCents;
        final projectedCents = nexoStore.projectedBalanceCents;
        final decIncomeCents = nexoStore.incomeForMonthCents(2026, 12);
        final decExpenseCents = nexoStore.consumptionExpenseForMonthCents(2026, 12);
        final pendingBillsCents = nexoStore.pendingObligationsCents;
        final openInvCents = nexoStore.openInvoicesCents;
        final committedPct = nexoStore.committedIncomePercentage;

        final byCategory = nexoStore.categoryExpensesForPeriod([(year: 2026, month: 12)]);
        final totalCatExp = byCategory.values.fold(0.0, (s, v) => s + v);

        final upcomingBills = nexoStore.billObligations
            .where((b) => b.status != BillStatus.paid && b.status != BillStatus.canceled)
            .toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Olá, ${nexoStore.user.name.split(' ').first}!', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                const Text(
                  'Visão consolidada de Dezembro de 2026',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, fontWeight: FontWeight.w400),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: _hideValues ? 'Mostrar valores' : 'Ocultar valores',
                icon: Icon(_hideValues ? Icons.visibility_off_rounded : Icons.visibility_rounded),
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
              const SizedBox(width: 8),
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
            label: const Text('Novo Lançamento'),
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 88),
                children: [
                  // Hero Consolidated Balance + Forecast Banner
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primaryDark, AppColors.primary, AppColors.primaryLight],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Wrap(
                      spacing: 28,
                      runSpacing: 18,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Saldo atual consolidado (efetivado)', style: TextStyle(color: Colors.white70, fontSize: 13.5)),
                            const SizedBox(height: 6),
                            Text(
                              _mask(AppFormatters.currencyFromCents(balanceCents)),
                              style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Previsão pós-obrigações e faturas (estimativa): ${_mask(AppFormatters.currencyFromCents(projectedCents))}',
                                style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Renda comprometida', style: TextStyle(color: Colors.white70, fontSize: 12)),
                              const SizedBox(height: 4),
                              Text(
                                '${committedPct.toStringAsFixed(1)}%',
                                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                committedPct <= 70 ? 'Dentro do limite saudável' : 'Atenção ao orçamento',
                                style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4 KPI Cards Row
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 820 ? 4 : 2;
                      final itemW = (constraints.maxWidth - (12 * (cols - 1))) / cols;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: itemW,
                            child: _KpiCard(
                              title: 'Receitas (Dez)',
                              value: _mask(AppFormatters.currencyFromCents(decIncomeCents)),
                              subtitle: 'Entradas efetivadas',
                              icon: Icons.south_west_rounded,
                              accent: AppColors.income,
                              softBg: AppColors.incomeSoft,
                            ),
                          ),
                          SizedBox(
                            width: itemW,
                            child: _KpiCard(
                              title: 'Despesas de Consumo',
                              value: _mask(AppFormatters.currencyFromCents(decExpenseCents)),
                              subtitle: 'Conta + compras cartão',
                              icon: Icons.north_east_rounded,
                              accent: AppColors.expense,
                              softBg: AppColors.expenseSoft,
                            ),
                          ),
                          SizedBox(
                            width: itemW,
                            child: _KpiCard(
                              title: 'Contas Pendentes',
                              value: _mask(AppFormatters.currencyFromCents(pendingBillsCents)),
                              subtitle: '${upcomingBills.length} obrigações abertas',
                              icon: Icons.event_busy_rounded,
                              accent: AppColors.warning,
                              softBg: AppColors.warningSoft,
                              onTap: () => widget.onNavigateTab?.call(2),
                            ),
                          ),
                          SizedBox(
                            width: itemW,
                            child: _KpiCard(
                              title: 'Faturas Abertas',
                              value: _mask(AppFormatters.currencyFromCents(openInvCents)),
                              subtitle: '${nexoStore.creditCards.length} cartões ativos',
                              icon: Icons.credit_card_rounded,
                              accent: AppColors.info,
                              softBg: AppColors.infoSoft,
                              onTap: () => widget.onNavigateTab?.call(3),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 22),

                  // Accounts & Wallets Strip
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Contas e Carteiras', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                      TextButton.icon(
                        onPressed: () => _showAddAccountSheet(context),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Nova Conta'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 98,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: nexoStore.accounts.where((a) => a.isActive).length,
                      separatorBuilder: (context, index) => const SizedBox(width: 12),
                      itemBuilder: (context, idx) {
                        final activeAccounts = nexoStore.accounts.where((a) => a.isActive).toList();
                        final acc = activeAccounts[idx];
                        final bal = nexoStore.accountBalanceCents(acc.id);
                        return Container(
                          width: 220,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardTheme.color,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Theme.of(context).dividerColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      acc.name,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                    ),
                                  ),
                                  Text(acc.type, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                ],
                              ),
                              Text(
                                _mask(AppFormatters.currencyFromCents(bal)),
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Main Two-Column Section on Desktop: Category Chart + Upcoming Obligations
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: _buildCategorySection(byCategory, totalCatExp)),
                        const SizedBox(width: 16),
                        Expanded(flex: 5, child: _buildUpcomingSection(upcomingBills)),
                      ],
                    )
                  else ...[
                    _buildCategorySection(byCategory, totalCatExp),
                    const SizedBox(height: 16),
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

  Widget _buildCategorySection(Map<String, double> byCategory, double totalCatExp) {
    final entries = byCategory.entries.toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Despesas por categoria (Dezembro)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                TextButton(
                  onPressed: () => widget.onNavigateTab?.call(5),
                  child: const Text('Relatório completo'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (entries.isEmpty)
              EmptyStateView(
                icon: Icons.pie_chart_outline_rounded,
                title: 'Nenhuma despesa em dezembro',
                subtitle: 'Registre gastos para visualizar a distribuição por categoria.',
                actionLabel: 'Registrar Despesa',
                onAction: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NewTransactionScreen()),
                ),
              )
            else
              Row(
                children: [
                  SizedBox(
                    width: 150,
                    height: 150,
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
                        centerSpaceRadius: 38,
                        sectionsSpace: 2,
                        sections: entries.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final isTouched = idx == _touchedCategoryIndex;
                          final pct = totalCatExp > 0 ? (entry.value.value / totalCatExp) * 100 : 0.0;
                          return PieChartSectionData(
                            color: AppColors.chartPalette[idx % AppColors.chartPalette.length],
                            value: entry.value.value,
                            radius: isTouched ? 36 : 30,
                            title: pct >= 12 ? '${pct.round()}%' : '',
                            titleStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      children: entries.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final cat = entry.value.key;
                        final val = entry.value.value;
                        final pct = totalCatExp > 0 ? (val / totalCatExp) : 0.0;
                        final color = AppColors.chartPalette[idx % AppColors.chartPalette.length];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(cat, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                                  Text(
                                    '${(pct * 100).toStringAsFixed(0)}% • ${_mask(AppFormatters.currency(val))}',
                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: pct,
                                  minHeight: 5,
                                  backgroundColor: color.withValues(alpha: 0.14),
                                  valueColor: AlwaysStoppedAnimation<Color>(color),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingSection(List<BillObligation> upcomingBills) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Próximos Vencimentos', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                TextButton(
                  onPressed: () => widget.onNavigateTab?.call(2),
                  child: const Text('Ver todas'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (upcomingBills.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('Tudo em dia! Nenhuma conta pendente.', style: TextStyle(color: AppColors.textSecondary)),
                ),
              )
            else
              ...upcomingBills.take(4).map((bill) {
                final isOverdue = bill.status == BillStatus.overdue;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: isOverdue
                          ? AppColors.expenseSoft.withValues(alpha: 0.45)
                          : Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isOverdue ? Icons.warning_amber_rounded : Icons.schedule_rounded,
                          color: isOverdue ? AppColors.expense : AppColors.warning,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(bill.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                              Text(
                                '${isOverdue ? 'Atrasada' : 'Vence'} em ${AppFormatters.dayMonth(bill.dueDate)}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: isOverdue ? AppColors.expense : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _mask(AppFormatters.currencyFromCents(bill.amountCents)),
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Dar baixa (pagar)',
                          icon: const Icon(Icons.check_circle_outline_rounded, color: AppColors.income, size: 20),
                          onPressed: () {
                            nexoStore.payObligation(bill.id, bill.accountId);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Conta "${bill.title}" paga e lançada no extrato!')),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Color softBg;
  final VoidCallback? onTap;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.softBg,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(color: softBg, borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, size: 18, color: accent),
                  ),
                  if (onTap != null)
                    const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
                ],
              ),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}
