import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../utils/formatters.dart';

class NewTransactionScreen extends StatefulWidget {
  final TransactionItem? existingItem;

  const NewTransactionScreen({super.key, this.existingItem});

  @override
  State<NewTransactionScreen> createState() => _NewTransactionScreenState();
}

class _NewTransactionScreenState extends State<NewTransactionScreen> {
  late TransactionType _type;
  late TextEditingController _titleCtrl;
  late TextEditingController _amountCtrl;
  late TextEditingController _notesCtrl;
  late String _category;
  late String _paymentMethod;
  late String _accountId;
  late String _destAccountId;
  String? _selectedCardId;
  int _installments = 1;
  late DateTime _selectedDate;

  final List<String> _payments = ['Pix', 'Débito', 'Cartão de Crédito', 'Dinheiro', 'Boleto'];

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    _type = item?.type == TransactionType.invoicePayment
        ? TransactionType.expense
        : (item?.type ?? TransactionType.expense);
    _titleCtrl = TextEditingController(text: item?.title ?? '');
    _amountCtrl = TextEditingController(
      text: item != null ? (item.amountCents / 100.0).toStringAsFixed(2).replaceAll('.', ',') : '',
    );
    _notesCtrl = TextEditingController(text: item?.notes ?? '');
    _accountId = item?.accountId ?? nexoStore.accounts.first.id;
    _destAccountId = item?.destinationAccountId ??
        (nexoStore.accounts.length > 1 ? nexoStore.accounts[1].id : nexoStore.accounts.first.id);
    _paymentMethod = item != null && _payments.contains(item.paymentMethod) ? item.paymentMethod : 'Pix';
    _selectedDate = item?.date ?? DateTime(2026, 12, 5);
    _selectedCardId = nexoStore.creditCards.firstOrNull?.id;

    final validCats = _categoriesForType(_type);
    _category = (item != null && validCats.contains(item.category)) ? item.category : validCats.first;
  }

  List<String> _categoriesForType(TransactionType t) {
    if (t == TransactionType.transfer) return ['Transferência'];
    final wantIncome = t == TransactionType.income;
    final list = nexoStore.categories.where((c) => c.isIncome == wantIncome).map((c) => c.name).toList();
    return list.isEmpty ? ['Outros'] : list;
  }

  void _changeType(TransactionType next) {
    setState(() {
      _type = next;
      final cats = _categoriesForType(next);
      if (!cats.contains(_category)) {
        _category = cats.first;
      }
    });
  }

  void _save() {
    final cents = AppFormatters.parseToCents(_amountCtrl.text);
    if (cents <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um valor válido maior que zero.')),
      );
      return;
    }

    if (_type == TransactionType.transfer && _accountId == _destAccountId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione contas diferentes para origem e destino.')),
      );
      return;
    }

    final defaultTitle = _type == TransactionType.transfer ? 'Transferência entre contas' : _category;
    final title = _titleCtrl.text.trim().isEmpty ? defaultTitle : _titleCtrl.text.trim();

    // Credit card purchase routes to installment invoice engine (Rule 6.2)
    if (widget.existingItem == null &&
        _type == TransactionType.expense &&
        _paymentMethod == 'Cartão de Crédito' &&
        _selectedCardId != null) {
      nexoStore.addCardPurchase(
        cardId: _selectedCardId!,
        description: title,
        category: _category,
        totalAmountCents: cents,
        installments: _installments,
        purchaseDate: _selectedDate,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Compra lançada na fatura em ${_installments}x sem duplicidade!')),
      );
      Navigator.of(context).pop();
      return;
    }

    final tx = TransactionItem(
      id: widget.existingItem?.id ?? 'tx_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      category: _type == TransactionType.transfer ? 'Transferência' : _category,
      amountCents: cents,
      type: _type,
      paymentMethod: _type == TransactionType.transfer ? 'Transferência' : _paymentMethod,
      accountId: _accountId,
      destinationAccountId: _type == TransactionType.transfer ? _destAccountId : null,
      date: _selectedDate,
      notes: _notesCtrl.text.trim(),
    );

    if (widget.existingItem != null) {
      nexoStore.updateTransaction(tx);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Movimentação atualizada!')));
    } else {
      nexoStore.addTransaction(tx);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Movimentação registrada com sucesso!')));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingItem != null;
    final categories = _categoriesForType(_type);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar Movimentação' : 'Novo Lançamento'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              // Type Selector: Despesa / Receita / Transferência
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    icon: Icon(Icons.north_east_rounded, size: 18),
                    label: Text('Despesa'),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    icon: Icon(Icons.south_west_rounded, size: 18),
                    label: Text('Receita'),
                  ),
                  ButtonSegment(
                    value: TransactionType.transfer,
                    icon: Icon(Icons.swap_horiz_rounded, size: 18),
                    label: Text('Transferência'),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (set) => _changeType(set.first),
              ),
              const SizedBox(height: 20),

              // Amount Input
              TextField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                decoration: const InputDecoration(
                  labelText: 'Valor (R\$)',
                  hintText: '0,00',
                  prefixText: 'R\$ ',
                ),
              ),
              const SizedBox(height: 14),

              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Descrição',
                  hintText: 'Ex: Supermercado, Salário, Reserva...',
                  prefixIcon: Icon(Icons.description_outlined),
                ),
              ),
              const SizedBox(height: 14),

              // Date Picker
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) setState(() => _selectedDate = picked);
                },
                icon: const Icon(Icons.calendar_today_rounded, size: 18),
                label: Text('Data: ${AppFormatters.shortDate(_selectedDate)}'),
              ),
              const SizedBox(height: 14),

              if (_type == TransactionType.transfer) ...[
                DropdownButtonFormField<String>(
                  initialValue: _accountId,
                  decoration: const InputDecoration(
                    labelText: 'Conta de Origem (Saída)',
                    prefixIcon: Icon(Icons.call_made_rounded),
                  ),
                  items: nexoStore.accounts
                      .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _accountId = v ?? _accountId),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _destAccountId,
                  decoration: const InputDecoration(
                    labelText: 'Conta de Destino (Entrada)',
                    prefixIcon: Icon(Icons.call_received_rounded),
                  ),
                  items: nexoStore.accounts
                      .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _destAccountId = v ?? _destAccountId),
                ),
              ] else ...[
                DropdownButtonFormField<String>(
                  initialValue: categories.contains(_category) ? _category : categories.first,
                  decoration: const InputDecoration(
                    labelText: 'Categoria',
                    prefixIcon: Icon(Icons.local_offer_outlined),
                  ),
                  items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setState(() => _category = v ?? _category),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _paymentMethod,
                  decoration: const InputDecoration(
                    labelText: 'Forma de pagamento',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  items: _payments.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                  onChanged: (v) => setState(() => _paymentMethod = v ?? _paymentMethod),
                ),
                const SizedBox(height: 14),
                if (_type == TransactionType.expense &&
                    _paymentMethod == 'Cartão de Crédito' &&
                    nexoStore.creditCards.isNotEmpty &&
                    !isEditing) ...[
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedCardId,
                          decoration: const InputDecoration(labelText: 'Cartão de Crédito'),
                          items: nexoStore.creditCards
                              .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                              .toList(),
                          onChanged: (v) => setState(() => _selectedCardId = v),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<int>(
                          initialValue: _installments,
                          decoration: const InputDecoration(labelText: 'Parcelas'),
                          items: List.generate(12, (i) => i + 1)
                              .map((n) => DropdownMenuItem(value: n, child: Text('${n}x')))
                              .toList(),
                          onChanged: (v) => setState(() => _installments = v ?? 1),
                        ),
                      ),
                    ],
                  ),
                ] else
                  DropdownButtonFormField<String>(
                    initialValue: _accountId,
                    decoration: InputDecoration(
                      labelText: _type == TransactionType.income ? 'Conta de destino' : 'Conta de pagamento',
                      prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                    ),
                    items: nexoStore.accounts
                        .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                        .toList(),
                    onChanged: (v) => setState(() => _accountId = v ?? _accountId),
                  ),
              ],

              const SizedBox(height: 14),
              TextField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Observações (opcional)',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _save,
                child: Text(isEditing ? 'Salvar Alterações' : 'Confirmar Lançamento'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
