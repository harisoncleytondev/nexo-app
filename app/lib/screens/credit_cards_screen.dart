import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state_view.dart';

class CreditCardsScreen extends StatefulWidget {
  const CreditCardsScreen({super.key});

  @override
  State<CreditCardsScreen> createState() => _CreditCardsScreenState();
}

class _CreditCardsScreenState extends State<CreditCardsScreen> {
  String? _selectedCardId;

  void _showNewCardSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final limitCtrl = TextEditingController(text: '3.000,00');
    final closeCtrl = TextEditingController(text: '5');
    final dueCtrl = TextEditingController(text: '12');
    String accId = nexoStore.accounts.first.id;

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
                  const Text('Novo Cartão de Crédito', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nome do cartão (ex: XP Visa)')),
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
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: accId,
                    decoration: const InputDecoration(labelText: 'Conta para pagamento da fatura'),
                    items: nexoStore.accounts
                        .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                        .toList(),
                    onChanged: (v) => setModalState(() => accId = v ?? accId),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      final name = nameCtrl.text.trim();
                      final limitCents = AppFormatters.parseToCents(limitCtrl.text);
                      if (name.isEmpty || limitCents <= 0) return;
                      nexoStore.addCreditCard(CreditCardItem(
                        id: 'card_${DateTime.now().millisecondsSinceEpoch}',
                        name: name,
                        limitCents: limitCents,
                        closingDay: (int.tryParse(closeCtrl.text) ?? 5).clamp(1, 28),
                        dueDay: (int.tryParse(dueCtrl.text) ?? 12).clamp(1, 28),
                        paymentAccountId: accId,
                      ));
                      Navigator.pop(ctx);
                    },
                    child: const Text('Salvar Cartão'),
                  ),
                ],
              ),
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
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Nova Compra no Cartão', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text(
                    'Parcelas são distribuídas automaticamente entre as faturas sem duplicar despesas ao quitar.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Descrição da compra')),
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
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Compra parcelada em ${installments}x lançada nas faturas!')),
                      );
                    },
                    child: const Text('Lançar Compra no Cartão'),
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
        final cards = nexoStore.creditCards;
        if (cards.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Cartões & Faturas')),
            body: EmptyStateView(
              icon: Icons.credit_card_off_rounded,
              title: 'Nenhum cartão cadastrado',
              subtitle: 'Cadastre seus cartões para controlar limites, parcelamentos e faturas sem duplicidade.',
              actionLabel: 'Novo Cartão',
              onAction: () => _showNewCardSheet(context),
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
            title: const Text('Cartões & Faturas'),
            actions: [
              TextButton.icon(
                onPressed: () => _showNewCardSheet(context),
                icon: const Icon(Icons.add_card_rounded, size: 18),
                label: const Text('Novo Cartão'),
              ),
              const SizedBox(width: 8),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            onPressed: () => _showNewPurchaseSheet(context, activeCard),
            icon: const Icon(Icons.add_shopping_cart_rounded),
            label: const Text('Compra / Parcelado'),
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 88),
                children: [
                  // Card Selector Chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: cards.map((c) {
                      final selected = c.id == activeCard.id;
                      return ChoiceChip(
                        label: Text(c.name),
                        selected: selected,
                        onSelected: (_) => setState(() => _selectedCardId = c.id),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // Selected Card Summary Banner
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E1B4B), AppColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(activeCard.name, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                            Text(
                              'Fecha dia ${activeCard.closingDay} • Vence dia ${activeCard.dueDay}',
                              style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Limite disponível estimado', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                Text(
                                  AppFormatters.currencyFromCents(availableCents),
                                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text('Limite total', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                Text(
                                  AppFormatters.currencyFromCents(activeCard.limitCents),
                                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: usedRatio,
                            minHeight: 8,
                            backgroundColor: Colors.white24,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              usedRatio > 0.85 ? AppColors.expense : const Color(0xFF38BDF8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  const Text('Faturas por Competência', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  if (invoices.isEmpty)
                    Card(
                      child: EmptyStateView(
                        icon: Icons.receipt_long_rounded,
                        title: 'Nenhuma compra neste cartão',
                        subtitle: 'Lance compras à vista ou parceladas para acompanhar as faturas.',
                        actionLabel: 'Nova Compra',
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
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          'Fatura ${AppFormatters.monthNames[inv.month]} ${inv.year}',
                                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                        ),
                                        const SizedBox(width: 10),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                          decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(12)),
                                          child: Text(badgeLabel, style: TextStyle(color: badgeColor, fontSize: 11.5, fontWeight: FontWeight.w700)),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      AppFormatters.currencyFromCents(inv.totalCents),
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Vencimento: ${AppFormatters.shortDate(inv.dueDate)} • Conta débito: ${nexoStore.accountName(activeCard.paymentAccountId)}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                                const Divider(height: 22),
                                ...inv.items.map((item) => Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${item.description} • ${item.category}',
                                              style: const TextStyle(fontSize: 13.5),
                                            ),
                                          ),
                                          Text(
                                            AppFormatters.currencyFromCents(item.amountCents),
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                          ),
                                        ],
                                      ),
                                    )),
                                if (inv.status != InvoiceStatus.paid) ...[
                                  const SizedBox(height: 12),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: SizedBox(
                                      width: 210,
                                      height: 42,
                                      child: ElevatedButton.icon(
                                        onPressed: () {
                                          nexoStore.payInvoice(inv, activeCard.paymentAccountId);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Fatura quitada usando ${nexoStore.accountName(activeCard.paymentAccountId)} (sem duplicar despesas)!',
                                              ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(Icons.check_rounded, size: 18),
                                        label: const Text('Quitar Fatura'),
                                      ),
                                    ),
                                  ),
                                ],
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
