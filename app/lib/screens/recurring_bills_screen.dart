import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state_view.dart';

class RecurringBillsScreen extends StatefulWidget {
  const RecurringBillsScreen({super.key});

  @override
  State<RecurringBillsScreen> createState() => _RecurringBillsScreenState();
}

class _RecurringBillsScreenState extends State<RecurringBillsScreen> {
  String _searchQuery = '';

  void _showAddBillSheet(BuildContext context) {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final dayCtrl = TextEditingController(text: '10');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Nova Conta Recorrente', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            TextField(
              controller: titleCtrl,
              decoration: InputDecoration(
                labelText: 'Nome (ex: Internet)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Valor (R\$)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: dayCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Dia do vencimento (1-31)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                final amount = double.tryParse(amountCtrl.text.replaceAll(',', '.')) ?? 0.0;
                final day = int.tryParse(dayCtrl.text) ?? 10;
                if (title.isNotEmpty && amount > 0) {
                  nexoStore.addBill(RecurringBill(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    title: title,
                    amount: amount,
                    dueDay: day.clamp(1, 31),
                  ));
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Salvar conta'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final bills = nexoStore.recurringBills
            .where((b) => _searchQuery.isEmpty || b.title.toLowerCase().contains(_searchQuery.toLowerCase()))
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Contas Recorrentes'),
            actions: [
              IconButton(icon: const Icon(Icons.add_rounded), onPressed: () => _showAddBillSheet(context)),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Buscar conta recorrente...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: AppColors.card,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
              ),
              Expanded(
                child: bills.isEmpty
                    ? EmptyStateView(
                        icon: Icons.autorenew_rounded,
                        title: 'Nenhuma conta encontrada',
                        subtitle: 'Cadastre contas fixas como internet, aluguel ou assinaturas.',
                        actionLabel: 'Adicionar conta',
                        onAction: () => _showAddBillSheet(context),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          ...bills.map((bill) {
                            final amountStr = bill.amount.toStringAsFixed(2).replaceAll('.', ',');
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                  child: Row(
                                    children: [
                                      const CircleAvatar(
                                        radius: 24,
                                        backgroundColor: AppColors.surfaceSoft,
                                        child: Icon(Icons.receipt_rounded, color: AppColors.primary),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(bill.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                            Text('R\$ $amountStr', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                                            Text('Vencimento: dia ${bill.dueDay}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                          ],
                                        ),
                                      ),
                                      Switch(
                                        value: bill.isActive,
                                        activeThumbColor: Colors.white,
                                        activeTrackColor: AppColors.primary,
                                        onChanged: (val) => nexoStore.toggleBill(bill.id, val),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.surfaceSoft,
                              foregroundColor: AppColors.primary,
                            ),
                            onPressed: () => _showAddBillSheet(context),
                            child: const Text('Adicionar conta'),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
