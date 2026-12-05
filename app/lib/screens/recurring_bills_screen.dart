import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state_view.dart';

class RecurringBillsScreen extends StatelessWidget {
  const RecurringBillsScreen({super.key});

  void _showAddBillDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final dayCtrl = TextEditingController(text: '10');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nova Conta Recorrente'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Nome (ex: Internet)')),
            TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Valor (R\$)')),
            TextField(controller: dayCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Dia do vencimento (1-31)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(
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
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final bills = nexoStore.recurringBills;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Contas Recorrentes'),
            actions: [
              IconButton(icon: const Icon(Icons.add_rounded), onPressed: () => _showAddBillDialog(context)),
            ],
          ),
          body: bills.isEmpty
              ? EmptyStateView(
                  icon: Icons.autorenew_rounded,
                  title: 'Nenhuma conta recorrente',
                  subtitle: 'Cadastre contas fixas como internet, aluguel ou assinaturas.',
                  actionLabel: 'Adicionar conta',
                  onAction: () => _showAddBillDialog(context),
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
                      onPressed: () => _showAddBillDialog(context),
                      child: const Text('Adicionar conta'),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
