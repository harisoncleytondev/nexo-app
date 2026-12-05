import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state_view.dart';

class RecurringBillsScreen extends StatefulWidget {
  const RecurringBillsScreen({super.key});

  @override
  State<RecurringBillsScreen> createState() => _RecurringBillsScreenState();
}

class _RecurringBillsScreenState extends State<RecurringBillsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _searchQuery = '';
  bool _showSearch = false;
  String _statusFilter = 'Todas';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  void _showAddSheet(BuildContext context) {
    final isRulesTab = _tabController.index == 1;
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final dayCtrl = TextEditingController(text: '10');
    String category = 'Moradia';
    String accountId = nexoStore.accounts.first.id;
    RecurrenceFrequency frequency = RecurrenceFrequency.monthly;

    final categories = nexoStore.categories.where((c) => !c.isIncome).map((c) => c.name).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: EdgeInsets.fromLTRB(28, 28, 28, MediaQuery.of(ctx).viewInsets.bottom + 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isRulesTab ? 'Nova regra recorrente' : 'Nova conta a pagar',
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Descrição'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Valor (R\$)'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: dayCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Dia (1-28)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (isRulesTab) ...[
                    DropdownButtonFormField<RecurrenceFrequency>(
                      initialValue: frequency,
                      decoration: const InputDecoration(labelText: 'Frequência'),
                      items: const [
                        DropdownMenuItem(value: RecurrenceFrequency.weekly, child: Text('Semanal')),
                        DropdownMenuItem(value: RecurrenceFrequency.monthly, child: Text('Mensal')),
                        DropdownMenuItem(value: RecurrenceFrequency.yearly, child: Text('Anual')),
                      ],
                      onChanged: (v) => setModalState(() => frequency = v ?? RecurrenceFrequency.monthly),
                    ),
                    const SizedBox(height: 12),
                  ],
                  DropdownButtonFormField<String>(
                    initialValue: categories.contains(category) ? category : categories.first,
                    decoration: const InputDecoration(labelText: 'Categoria'),
                    items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) => setModalState(() => category = v ?? category),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: accountId,
                    decoration: const InputDecoration(labelText: 'Conta'),
                    items: nexoStore.accounts
                        .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                        .toList(),
                    onChanged: (v) => setModalState(() => accountId = v ?? accountId),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      final title = titleCtrl.text.trim();
                      final cents = AppFormatters.parseToCents(amountCtrl.text);
                      final dueDay = (int.tryParse(dayCtrl.text) ?? 10).clamp(1, 28);
                      if (title.isEmpty || cents <= 0) return;

                      if (isRulesTab) {
                        nexoStore.addRecurringRule(RecurringRule(
                          id: 'rule_${DateTime.now().millisecondsSinceEpoch}',
                          title: title,
                          amountCents: cents,
                          frequency: frequency,
                          dueDay: dueDay,
                          category: category,
                          accountId: accountId,
                        ));
                      } else {
                        final due = DateTime(2026, 12, dueDay);
                        nexoStore.addBillObligation(BillObligation(
                          id: 'bill_${DateTime.now().millisecondsSinceEpoch}',
                          title: title,
                          amountCents: cents,
                          dueDate: due,
                          category: category,
                          accountId: accountId,
                          status: due.isBefore(DateTime(2026, 12, 5)) ? BillStatus.overdue : BillStatus.pending,
                        ));
                      }
                      Navigator.pop(ctx);
                    },
                    child: const Text('Salvar'),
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
        final isWide = MediaQuery.of(context).size.width >= 820;

        final obligations = nexoStore.billObligations.where((b) {
          if (_statusFilter == 'Pendentes' && b.status != BillStatus.pending) return false;
          if (_statusFilter == 'Atrasadas' && b.status != BillStatus.overdue) return false;
          if (_statusFilter == 'Pagas' && b.status != BillStatus.paid) return false;
          if (_searchQuery.isNotEmpty && !b.title.toLowerCase().contains(_searchQuery.toLowerCase())) {
            return false;
          }
          return true;
        }).toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

        final rules = nexoStore.recurringRules
            .where((r) => _searchQuery.isEmpty || r.title.toLowerCase().contains(_searchQuery.toLowerCase()))
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: _showSearch
                ? TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Buscar conta ou regra...',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  )
                : const Text('Contas & Recorrências'),
            actions: [
              IconButton(
                icon: Icon(_showSearch ? Icons.close_rounded : Icons.search_rounded),
                onPressed: () {
                  setState(() {
                    _showSearch = !_showSearch;
                    if (!_showSearch) _searchQuery = '';
                  });
                },
              ),
              if (isWide)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ElevatedButton.icon(
                    onPressed: () => _showAddSheet(context),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Adicionar'),
                  ),
                ),
              const SizedBox(width: 20),
            ],
            bottom: TabBar(
              controller: _tabController,
              labelColor: AppColors.primary,
              indicatorColor: AppColors.primary,
              dividerColor: Theme.of(context).dividerColor,
              tabs: const [
                Tab(text: 'Vencimentos do mês'),
                Tab(text: 'Contas recorrentes'),
              ],
            ),
          ),
          floatingActionButton: isWide
              ? null
              : FloatingActionButton(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  onPressed: () => _showAddSheet(context),
                  child: const Icon(Icons.add_rounded),
                ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 0: Obligations
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(isWide ? 28 : 20, 16, isWide ? 28 : 20, 8),
                        child: Wrap(
                          spacing: 8,
                          children: ['Todas', 'Pendentes', 'Atrasadas', 'Pagas'].map((s) {
                            final selected = _statusFilter == s;
                            final isDark = Theme.of(context).brightness == Brightness.dark;
                            return GestureDetector(
                              onTap: () => setState(() => _statusFilter = s),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.primary
                                      : (isDark ? AppColors.surfaceSoftDark : AppColors.surfaceSoft),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Text(
                                  s,
                                  style: TextStyle(
                                    color: selected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimary),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      Expanded(
                        child: obligations.isEmpty
                            ? EmptyStateView(
                                icon: Icons.task_alt_rounded,
                                title: 'Nenhuma conta neste filtro',
                                subtitle: 'Adicione uma conta a pagar ou altere o filtro acima.',
                                actionLabel: 'Adicionar conta',
                                onAction: () => _showAddSheet(context),
                              )
                            : ListView(
                                padding: EdgeInsets.fromLTRB(isWide ? 28 : 20, 10, isWide ? 28 : 20, 48),
                                children: [
                                  Card(
                                    child: Column(
                                      children: obligations.asMap().entries.map((entry) {
                                        final idx = entry.key;
                                        final bill = entry.value;
                                        final isLast = idx == obligations.length - 1;
                                        final (label, color) = switch (bill.status) {
                                          BillStatus.paid => ('Paga', AppColors.income),
                                          BillStatus.overdue => ('Atrasada', AppColors.expense),
                                          BillStatus.canceled => ('Cancelada', AppColors.textSecondary),
                                          BillStatus.pending => ('Pendente', AppColors.warning),
                                        };

                                        return Column(
                                          children: [
                                            Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(bill.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                                                        const SizedBox(height: 4),
                                                        Text(
                                                          'Vence ${AppFormatters.dayMonth(bill.dueDate)}  •  $label',
                                                          style: TextStyle(fontSize: 12.5, color: color, fontWeight: FontWeight.w500),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Text(
                                                    AppFormatters.currencyFromCents(bill.amountCents),
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.w700,
                                                      fontSize: 15.5,
                                                      fontFeatures: [FontFeature.tabularFigures()],
                                                    ),
                                                  ),
                                                  if (bill.status != BillStatus.paid) ...[
                                                    const SizedBox(width: 14),
                                                    TextButton(
                                                      onPressed: () {
                                                        nexoStore.payObligation(bill.id, bill.accountId);
                                                        ScaffoldMessenger.of(context).showSnackBar(
                                                          SnackBar(content: Text('Conta "${bill.title}" paga!')),
                                                        );
                                                      },
                                                      child: const Text('Pagar'),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            if (!isLast) Divider(height: 1, indent: 22, color: Theme.of(context).dividerColor),
                                          ],
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),

                  // Tab 1: Recurring Rules
                  rules.isEmpty
                      ? EmptyStateView(
                          icon: Icons.autorenew_rounded,
                          title: 'Sem contas recorrentes',
                          subtitle: 'Cadastre contas fixas mensais como internet, energia ou assinaturas.',
                          actionLabel: 'Nova recorrente',
                          onAction: () => _showAddSheet(context),
                        )
                      : ListView(
                          padding: EdgeInsets.fromLTRB(isWide ? 28 : 20, 20, isWide ? 28 : 20, 48),
                          children: [
                            Card(
                              child: Column(
                                children: rules.asMap().entries.map((entry) {
                                  final idx = entry.key;
                                  final rule = entry.value;
                                  final isLast = idx == rules.length - 1;
                                  return Column(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 42,
                                              height: 42,
                                              decoration: const BoxDecoration(color: AppColors.surfaceSoft, shape: BoxShape.circle),
                                              child: const Icon(Icons.wifi_tethering_rounded, color: AppColors.primary, size: 20),
                                            ),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(rule.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    'Todo dia ${rule.dueDay}  •  ${AppFormatters.currencyFromCents(rule.amountCents)}',
                                                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Switch(
                                              value: rule.isActive,
                                              activeThumbColor: Colors.white,
                                              activeTrackColor: AppColors.primary,
                                              onChanged: (v) => nexoStore.toggleRecurringRule(rule.id, v),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (!isLast) Divider(height: 1, indent: 80, color: Theme.of(context).dividerColor),
                                    ],
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
