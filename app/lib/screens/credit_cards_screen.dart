import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/hold_action_menu.dart';

class CreditCardsScreen extends StatefulWidget {
  const CreditCardsScreen({super.key});

  @override
  State<CreditCardsScreen> createState() => _CreditCardsScreenState();
}

class _CreditCardsScreenState extends State<CreditCardsScreen> {
  String? _selectedCardId;

  void _showCardSheet(BuildContext context, {CreditCardItem? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final limitCtrl = TextEditingController(
      text: existing != null
          ? (existing.limitCents / 100.0).toStringAsFixed(2).replaceAll('.', ',')
          : '3.000,00',
    );
    final closeCtrl = TextEditingController(text: '${existing?.closingDay ?? 5}');
    final dueCtrl = TextEditingController(text: '${existing?.dueDay ?? 12}');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: EdgeInsets.fromLTRB(28, 28, 28, MediaQuery.of(ctx).viewInsets.bottom + 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(existing != null ? 'Editar cartão' : 'Novo cartão', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 18),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nome do cartão')),
                const SizedBox(height: 12),
                TextField(
                  controller: limitCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Limite total (R\$)'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: closeCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Dia fechamento'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: dueCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Dia vencimento'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final limitCents = AppFormatters.parseToCents(limitCtrl.text);
                    if (name.isEmpty || limitCents <= 0) return;

                    final card = CreditCardItem(
                      id: existing?.id ?? 'card_${DateTime.now().millisecondsSinceEpoch}',
                      name: name,
                      limitCents: limitCents,
                      closingDay: (int.tryParse(closeCtrl.text) ?? 5).clamp(1, 28),
                      dueDay: (int.tryParse(dueCtrl.text) ?? 12).clamp(1, 28),
                    );
                    if (existing != null) {
                      nexoStore.updateCreditCard(card);
                    } else {
                      nexoStore.addCreditCard(card);
                      setState(() => _selectedCardId = card.id);
                    }
                    Navigator.pop(ctx);
                  },
                  child: Text(existing != null ? 'Salvar alterações' : 'Salvar cartão'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showNewPurchaseSheet(BuildContext context, CreditCardItem defaultCard) {
    final descCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String selectedCardId = defaultCard.id;
    String category = 'Compras';
    int installments = 1;

    final expenseCategories = nexoStore.categories.where((c) => !c.isIncome).map((c) => c.name).toList();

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
                  const Text('Registrar compra no cartão', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 18),
                  TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Descrição')),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Valor total (R\$)'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<int>(
                          initialValue: installments,
                          decoration: const InputDecoration(labelText: 'Parcelas'),
                          items: List.generate(12, (i) => i + 1)
                              .map((n) => DropdownMenuItem(value: n, child: Text('${n}x')))
                              .toList(),
                          onChanged: (v) => setModalState(() => installments = v ?? 1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCardId,
                    decoration: const InputDecoration(labelText: 'Cartão'),
                    items: nexoStore.creditCards
                        .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                        .toList(),
                    onChanged: (v) => setModalState(() => selectedCardId = v ?? selectedCardId),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: expenseCategories.contains(category) ? category : expenseCategories.first,
                    decoration: const InputDecoration(labelText: 'Categoria'),
                    items: expenseCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) => setModalState(() => category = v ?? category),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      final desc = descCtrl.text.trim();
                      final cents = AppFormatters.parseToCents(amountCtrl.text);
                      if (desc.isEmpty || cents <= 0) return;
                      nexoStore.addCardPurchase(
                        cardId: selectedCardId,
                        description: desc,
                        category: category,
                        totalAmountCents: cents,
                        installments: installments,
                        purchaseDate: DateTime(2026, 12, 5),
                      );
                      Navigator.pop(ctx);
                    },
                    child: const Text('Lançar compra'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showEditInstallmentSheet(BuildContext context, CardInstallmentItem item) {
    final descCtrl = TextEditingController(text: item.description);
    final amountCtrl = TextEditingController(
      text: (item.amountCents / 100.0).toStringAsFixed(2).replaceAll('.', ','),
    );
    String category = item.category;
    final expenseCategories = nexoStore.categories.where((c) => !c.isIncome).map((c) => c.name).toList();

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
                  const Text('Editar item da fatura', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 18),
                  TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Descrição')),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Valor da parcela (R\$)'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: expenseCategories.contains(category) ? category : expenseCategories.first,
                    decoration: const InputDecoration(labelText: 'Categoria'),
                    items: expenseCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) => setModalState(() => category = v ?? category),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      final desc = descCtrl.text.trim();
                      final cents = AppFormatters.parseToCents(amountCtrl.text);
                      if (desc.isEmpty || cents <= 0) return;
                      nexoStore.updateInstallment(item.id, description: desc, category: category, amountCents: cents);
                      Navigator.pop(ctx);
                    },
                    child: const Text('Salvar alterações'),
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
        final cards = nexoStore.creditCards;
        if (cards.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Cartões')),
            body: EmptyStateView(
              icon: Icons.credit_card_off_rounded,
              title: 'Nenhum cartão cadastrado',
              subtitle: 'Adicione um cartão para acompanhar limites e faturas.',
              actionLabel: 'Novo cartão',
              onAction: () => _showCardSheet(context),
            ),
          );
        }

        final activeCard = cards.where((c) => c.id == _selectedCardId).firstOrNull ?? cards.first;
        final availableCents = nexoStore.availableCardLimitCents(activeCard.id);
        final usedCents = activeCard.limitCents - availableCents;
        final usedRatio = activeCard.limitCents > 0 ? (usedCents / activeCard.limitCents).clamp(0.0, 1.0) : 0.0;
        final invoices = nexoStore.allInvoices.where((inv) => inv.card.id == activeCard.id).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Cartões'),
            actions: [
              TextButton.icon(
                onPressed: () => _showCardSheet(context),
                icon: const Icon(Icons.add_card_rounded, size: 18),
                label: const Text('Novo cartão'),
              ),
              if (isWide) ...[
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => _showNewPurchaseSheet(context, activeCard),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Nova compra'),
                ),
              ],
              const SizedBox(width: 20),
            ],
          ),
          floatingActionButton: isWide
              ? null
              : FloatingActionButton(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  onPressed: () => _showNewPurchaseSheet(context, activeCard),
                  child: const Icon(Icons.add_rounded),
                ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: ListView(
                padding: EdgeInsets.fromLTRB(isWide ? 28 : 20, 8, isWide ? 28 : 20, 48),
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: cards.map((c) {
                        final selected = c.id == activeCard.id;
                        final isDark = Theme.of(context).brightness == Brightness.dark;
                        return Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: HoldActionMenu(
                            title: c.name,
                            onTap: () => setState(() => _selectedCardId = c.id),
                            onEdit: () => _showCardSheet(context, existing: c),
                            onDelete: () {
                              nexoStore.deleteCreditCard(c.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Cartão "${c.name}" excluído.')),
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary
                                    : (isDark ? AppColors.surfaceSoftDark : AppColors.surfaceSoft),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                c.name,
                                style: TextStyle(
                                  color: selected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimary),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Hold on card banner also opens Edit/Delete menu
                  HoldActionMenu(
                    title: activeCard.name,
                    onEdit: () => _showCardSheet(context, existing: activeCard),
                    onDelete: () {
                      nexoStore.deleteCreditCard(activeCard.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Cartão "${activeCard.name}" excluído.')),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(26),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1E1B4B), AppColors.primaryDark],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                activeCard.name,
                                style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
                              ),
                              Text(
                                'Fecha dia ${activeCard.closingDay}  •  Vence dia ${activeCard.dueDay}',
                                style: const TextStyle(color: Colors.white70, fontSize: 13),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Limite disponível', style: TextStyle(color: Colors.white70, fontSize: 13)),
                                  const SizedBox(height: 4),
                                  Text(
                                    AppFormatters.currencyFromCents(availableCents),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                'Total ${AppFormatters.currencyFromCents(activeCard.limitCents)}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: usedRatio,
                              minHeight: 6,
                              backgroundColor: Colors.white24,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                usedRatio > 0.85 ? AppColors.expense : const Color(0xFF38BDF8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  const Text('Faturas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  if (invoices.isEmpty)
                    Card(
                      child: EmptyStateView(
                        icon: Icons.receipt_long_rounded,
                        title: 'Sem faturas geradas',
                        subtitle: 'Registre compras no cartão para acompanhar as parcelas mensais.',
                        actionLabel: 'Nova compra',
                        onAction: () => _showNewPurchaseSheet(context, activeCard),
                      ),
                    )
                  else
                    ...invoices.map((inv) {
                      final (badgeLabel, badgeColor, badgeBg) = switch (inv.status) {
                        InvoiceStatus.paid => ('Paga', AppColors.income, AppColors.incomeSoft),
                        InvoiceStatus.closed => ('Fechada', AppColors.warning, AppColors.warningSoft),
                        InvoiceStatus.open => ('Aberta', AppColors.info, AppColors.infoSoft),
                      };

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                HoldActionMenu(
                                  title: 'Fatura ${AppFormatters.monthNames[inv.month]} ${inv.year}',
                                  onDelete: () {
                                    nexoStore.deleteInvoice(inv.key);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Fatura ${AppFormatters.monthNames[inv.month]} excluída.')),
                                    );
                                  },
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            '${AppFormatters.monthNames[inv.month]} ${inv.year}',
                                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                          ),
                                          const SizedBox(width: 10),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                            decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(12)),
                                            child: Text(
                                              badgeLabel,
                                              style: TextStyle(color: badgeColor, fontSize: 12, fontWeight: FontWeight.w700),
                                            ),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          Text(
                                            AppFormatters.currencyFromCents(inv.totalCents),
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              fontFeatures: [FontFeature.tabularFigures()],
                                            ),
                                          ),
                                          if (inv.status != InvoiceStatus.paid) ...[
                                            const SizedBox(width: 14),
                                            TextButton(
                                              onPressed: () {
                                                nexoStore.payInvoice(inv);
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(content: Text('Fatura ${AppFormatters.monthNames[inv.month]} paga!')),
                                                );
                                              },
                                              child: const Text('Quitar'),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ...inv.items.map((item) => HoldActionMenu(
                                      title: item.description,
                                      onEdit: () => _showEditInstallmentSheet(context, item),
                                      onDelete: () {
                                        nexoStore.deleteInstallment(item.id);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Item "${item.description}" excluído.')),
                                        );
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 7),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(child: Text(item.description, style: const TextStyle(fontSize: 14))),
                                            Text(item.category, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                                            const SizedBox(width: 16),
                                            Text(
                                              AppFormatters.currencyFromCents(item.amountCents),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                                fontFeatures: [FontFeature.tabularFigures()],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
