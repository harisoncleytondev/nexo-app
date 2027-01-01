import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/hold_action_menu.dart';

class RecurringBillsScreen extends StatefulWidget {
  const RecurringBillsScreen({super.key});

  @override
  State<RecurringBillsScreen> createState() => _RecurringBillsScreenState();
}

class _RecurringBillsScreenState extends State<RecurringBillsScreen> {
  String _searchQuery = '';
  bool _showSearch = false;
  String _statusFilter = 'Todas';

  void _showBillSheet(BuildContext context, {BillObligation? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? (existing.amountCents / 100.0).toStringAsFixed(2).replaceAll('.', ',') : '',
    );
    DateTime pickedDate = existing?.dueDate ?? DateTime.now();
    String category = existing?.category ?? 'Moradia';
    bool isRecurring = existing?.isRecurring ?? true;
    bool isPaid = existing?.status == BillStatus.paid;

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
                    existing != null ? 'Editar conta' : 'Nova conta a pagar',
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Descrição (ex: Internet, Energia)'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Valor (R\$)'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: pickedDate,
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2030),
                      );
                      if (d != null) setModalState(() => pickedDate = d);
                    },
                    icon: const Icon(Icons.calendar_today_rounded, size: 17),
                    label: Text('Vencimento: ${AppFormatters.shortDate(pickedDate)}'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: categories.contains(category) ? category : categories.first,
                    decoration: const InputDecoration(labelText: 'Categoria'),
                    items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) => setModalState(() => category = v ?? category),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Repete todo mês?', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      isRecurring
                          ? 'Vence todo dia ${pickedDate.day} de cada mês'
                          : 'Conta única somente para ${AppFormatters.dayMonth(pickedDate)}',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    value: isRecurring,
                    onChanged: (v) => setModalState(() => isRecurring = v),
                  ),
                  if (existing != null)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Já foi paga?', style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        isPaid
                            ? 'Marcada como paga (desmarcar estorna do saldo)'
                            : 'Ainda não paga este mês',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      value: isPaid,
                      onChanged: (v) => setModalState(() => isPaid = v),
                    ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      final title = titleCtrl.text.trim();
                      final cents = AppFormatters.parseToCents(amountCtrl.text);
                      if (title.isEmpty || cents <= 0) return;

                      final now = DateTime.now();
                      final today = DateTime(now.year, now.month, now.day);
                      final status = isPaid
                          ? BillStatus.paid
                          : (pickedDate.isBefore(today) ? BillStatus.overdue : BillStatus.pending);

                      final bill = BillObligation(
                        id: existing?.id ?? 'bill_${DateTime.now().millisecondsSinceEpoch}',
                        title: title,
                        amountCents: cents,
                        dueDate: pickedDate,
                        category: category,
                        isRecurring: isRecurring,
                        recurringDay: pickedDate.day,
                        isActive: existing?.isActive ?? true,
                        status: status,
                        paidAt: isPaid ? existing?.paidAt : null,
                        linkedTransactionId: isPaid ? existing?.linkedTransactionId : null,
                      );

                      if (existing != null) {
                        if (existing.status == BillStatus.paid && !isPaid) {
                          await nexoStore.unpayObligation(existing.id);
                        } else if (existing.status != BillStatus.paid && isPaid) {
                          await nexoStore.payObligation(existing.id);
                        }
                        await nexoStore.updateBillObligation(bill);
                      } else {
                        await nexoStore.addBillObligation(bill);
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(existing != null ? 'Salvar alterações' : 'Adicionar conta'),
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

        final bills = nexoStore.billObligations.where((b) {
          if (_statusFilter == 'Pendentes' && b.status != BillStatus.pending) return false;
          if (_statusFilter == 'Atrasadas' && b.status != BillStatus.overdue) return false;
          if (_statusFilter == 'Pagas' && b.status != BillStatus.paid) return false;
          if (_statusFilter == 'Recorrentes' && !b.isRecurring) return false;
          if (_searchQuery.isNotEmpty && !b.title.toLowerCase().contains(_searchQuery.toLowerCase())) {
            return false;
          }
          return true;
        }).toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

        return Scaffold(
          appBar: AppBar(
            title: _showSearch
                ? TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Buscar conta a pagar...',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  )
                : const Text('Contas a Pagar'),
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
                    onPressed: () => _showBillSheet(context),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Nova conta'),
                  ),
                ),
              const SizedBox(width: 20),
            ],
          ),
          floatingActionButton: isWide
              ? null
              : FloatingActionButton(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  onPressed: () => _showBillSheet(context),
                  child: const Icon(Icons.add_rounded),
                ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(isWide ? 28 : 20, 6, isWide ? 28 : 20, 12),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['Todas', 'Pendentes', 'Atrasadas', 'Pagas', 'Recorrentes'].map((s) {
                          final selected = _statusFilter == s;
                          final isDark = Theme.of(context).brightness == Brightness.dark;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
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
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  Expanded(
                    child: bills.isEmpty
                        ? EmptyStateView(
                            icon: Icons.task_alt_rounded,
                            title: 'Nenhuma conta neste filtro',
                            subtitle: 'Cadastre suas contas fixas mensais ou avulsas e acompanhe os vencimentos.',
                            actionLabel: 'Nova conta',
                            onAction: () => _showBillSheet(context),
                          )
                        : ListView(
                            padding: EdgeInsets.fromLTRB(isWide ? 28 : 20, 4, isWide ? 28 : 20, 48),
                            children: [
                              Card(
                                child: Column(
                                  children: bills.asMap().entries.map((entry) {
                                    final idx = entry.key;
                                    final bill = entry.value;
                                    final isLast = idx == bills.length - 1;
                                    final (label, color) = switch (bill.status) {
                                      BillStatus.paid => ('Paga', AppColors.income),
                                      BillStatus.overdue => ('Atrasada', AppColors.expense),
                                      BillStatus.canceled => ('Cancelada', AppColors.textSecondary),
                                      BillStatus.pending => ('Pendente', AppColors.warning),
                                    };

                                    final subtitle = bill.isRecurring
                                        ? 'Todo dia ${bill.recurringDay}  •  $label'
                                        : 'Vence ${AppFormatters.dayMonth(bill.dueDate)}  •  $label';

                                    return Column(
                                      children: [
                                        HoldActionMenu(
                                          title: bill.title,
                                          onEdit: () => _showBillSheet(context, existing: bill),
                                          onDelete: () {
                                            nexoStore.deleteBillObligation(bill.id);
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text('Conta "${bill.title}" excluída.')),
                                            );
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                            child: Column(
                                              children: [
                                                Row(
                                                  children: [
                                                    Container(
                                                      width: 40,
                                                      height: 40,
                                                      decoration: const BoxDecoration(color: AppColors.surfaceSoft, shape: BoxShape.circle),
                                                      child: Icon(
                                                        bill.isRecurring ? Icons.repeat_rounded : Icons.receipt_outlined,
                                                        color: AppColors.primary,
                                                        size: 19,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 14),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          Text(
                                                            bill.title,
                                                            maxLines: 2,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                                          ),
                                                          const SizedBox(height: 3),
                                                          Text(
                                                            subtitle,
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: TextStyle(fontSize: 12.5, color: color, fontWeight: FontWeight.w500),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Text(
                                                      AppFormatters.currencyFromCents(bill.amountCents),
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight.w700,
                                                        fontSize: 15,
                                                        fontFeatures: [FontFeature.tabularFigures()],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 8),
                                                Row(
                                                  mainAxisAlignment: MainAxisAlignment.end,
                                                  children: [
                                                    if (bill.status != BillStatus.paid)
                                                      TextButton(
                                                        onPressed: () {
                                                          nexoStore.payObligation(bill.id);
                                                          ScaffoldMessenger.of(context).showSnackBar(
                                                            SnackBar(content: Text('Conta "${bill.title}" paga!')),
                                                          );
                                                        },
                                                        child: const Text('Pagar'),
                                                      )
                                                    else
                                                      TextButton(
                                                        onPressed: () {
                                                          nexoStore.unpayObligation(bill.id);
                                                          ScaffoldMessenger.of(context).showSnackBar(
                                                            SnackBar(content: Text('Pagamento de "${bill.title}" estornado!')),
                                                          );
                                                        },
                                                        child: const Text('Desfazer'),
                                                      ),
                                                    if (bill.isRecurring) ...[
                                                      const SizedBox(width: 6),
                                                      Switch(
                                                        value: bill.isActive,
                                                        activeThumbColor: Colors.white,
                                                        activeTrackColor: AppColors.primary,
                                                        onChanged: (v) => nexoStore.toggleBillActive(bill.id, v),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        if (!isLast) Divider(height: 1, indent: 76, color: Theme.of(context).dividerColor),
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
            ),
          ),
        );
      },
    );
  }
}
