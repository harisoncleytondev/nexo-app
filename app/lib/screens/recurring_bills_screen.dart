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
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isRulesTab ? 'Nova Regra Recorrente' : 'Nova Conta a Pagar (Obrigação)',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Descrição (ex: Energia, Condomínio)'),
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
                          decoration: const InputDecoration(labelText: 'Dia venc. (1-28)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (isRulesTab) ...[
                    DropdownButtonFormField<RecurrenceFrequency>(
                      initialValue: frequency,
                      decoration: const InputDecoration(labelText: 'Periodicidade'),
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
                    decoration: const InputDecoration(labelText: 'Conta prevista para baixa'),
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
            title: const Text('Obrigações & Recorrências'),
            actions: [
              TextButton.icon(
                onPressed: () => _showAddSheet(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Adicionar'),
              ),
              const SizedBox(width: 12),
            ],
            bottom: TabBar(
              controller: _tabController,
              labelColor: AppColors.primary,
              indicatorColor: AppColors.primary,
              tabs: const [
                Tab(text: 'Contas do Mês (Obrigações)'),
                Tab(text: 'Regras Recorrentes'),
              ],
            ),
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            decoration: const InputDecoration(
                              hintText: 'Buscar obrigação ou regra...',
                              prefixIcon: Icon(Icons.search_rounded),
                            ),
                            onChanged: (v) => setState(() => _searchQuery = v),
                          ),
                        ),
                        const SizedBox(width: 12),
                        DropdownButton<String>(
                          value: _statusFilter,
                          items: ['Todas', 'Pendentes', 'Atrasadas', 'Pagas']
                              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (v) => setState(() => _statusFilter = v ?? 'Todas'),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        // Tab 0: Obligations
                        obligations.isEmpty
                            ? EmptyStateView(
                                icon: Icons.task_alt_rounded,
                                title: 'Nenhuma obrigação encontrada',
                                subtitle: 'Obrigações futuras não alteram seu saldo atual até serem efetivamente pagas.',
                                actionLabel: 'Nova Conta a Pagar',
                                onAction: () => _showAddSheet(context),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(20),
                                itemCount: obligations.length,
                                itemBuilder: (context, idx) {
                                  final bill = obligations[idx];
                                  final (label, color, bg) = switch (bill.status) {
                                    BillStatus.paid => ('Paga', AppColors.income, AppColors.incomeSoft),
                                    BillStatus.overdue => ('Atrasada', AppColors.expense, AppColors.expenseSoft),
                                    BillStatus.canceled => ('Cancelada', AppColors.textSecondary, AppColors.border),
                                    BillStatus.pending => ('Pendente', AppColors.warning, AppColors.warningSoft),
                                  };

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Card(
                                      child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              backgroundColor: bg,
                                              child: Icon(
                                                bill.status == BillStatus.paid
                                                    ? Icons.check_rounded
                                                    : Icons.calendar_today_rounded,
                                                color: color,
                                                size: 19,
                                              ),
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Text(bill.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                                      const SizedBox(width: 8),
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
                                                        child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    'Vencimento: ${AppFormatters.shortDate(bill.dueDate)} • ${bill.category} • ${nexoStore.accountName(bill.accountId)}',
                                                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Text(
                                              AppFormatters.currencyFromCents(bill.amountCents),
                                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                                            ),
                                            if (bill.status != BillStatus.paid) ...[
                                              const SizedBox(width: 12),
                                              SizedBox(
                                                width: 120,
                                                height: 38,
                                                child: ElevatedButton(
                                                  onPressed: () {
                                                    nexoStore.payObligation(bill.id, bill.accountId);
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      SnackBar(content: Text('Obrigação "${bill.title}" quitada!')),
                                                    );
                                                  },
                                                  child: const Text('Pagar'),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),

                        // Tab 1: Recurring Rules
                        rules.isEmpty
                            ? EmptyStateView(
                                icon: Icons.autorenew_rounded,
                                title: 'Nenhuma regra recorrente',
                                subtitle: 'Crie regras mensais, semanais ou anuais para gerar suas obrigações automaticamente.',
                                actionLabel: 'Nova Regra',
                                onAction: () => _showAddSheet(context),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(20),
                                itemCount: rules.length,
                                itemBuilder: (context, idx) {
                                  final rule = rules[idx];
                                  final freqLabel = switch (rule.frequency) {
                                    RecurrenceFrequency.weekly => 'Semanal',
                                    RecurrenceFrequency.monthly => 'Mensal',
                                    RecurrenceFrequency.yearly => 'Anual',
                                  };
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Card(
                                      child: ListTile(
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                        leading: const CircleAvatar(
                                          backgroundColor: AppColors.surfaceSoft,
                                          child: Icon(Icons.repeat_rounded, color: AppColors.primary),
                                        ),
                                        title: Text(rule.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                                        subtitle: Text(
                                          '$freqLabel • Todo dia ${rule.dueDay} • ${AppFormatters.currencyFromCents(rule.amountCents)} • Aviso ${rule.notifyDaysBefore}d antes',
                                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                        ),
                                        trailing: Switch(
                                          value: rule.isActive,
                                          activeThumbColor: Colors.white,
                                          activeTrackColor: AppColors.primary,
                                          onChanged: (v) => nexoStore.toggleRecurringRule(rule.id, v),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ],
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
}
