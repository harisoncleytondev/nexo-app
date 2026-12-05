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
    _paymentMethod = item != null && _payments.contains(item.paymentMethod) ? item.paymentMethod : 'Pix';
    _selectedDate = item?.date ?? DateTime(2026, 12, 5);
    _selectedCardId = nexoStore.creditCards.firstOrNull?.id;

    final validCats = _categoriesForType(_type);
    _category = (item != null && validCats.contains(item.category)) ? item.category : validCats.first;
  }

  List<String> _categoriesForType(TransactionType t) {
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

    final title = _titleCtrl.text.trim().isEmpty ? _category : _titleCtrl.text.trim();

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
        SnackBar(content: Text('Compra lançada na fatura em ${_installments}x!')),
      );
      Navigator.of(context).pop();
      return;
    }

    final tx = TransactionItem(
      id: widget.existingItem?.id ?? 'tx_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      category: _category,
      amountCents: cents,
      type: _type,
      paymentMethod: _paymentMethod,
      date: _selectedDate,
      notes: _notesCtrl.text.trim(),
    );

    if (widget.existingItem != null) {
      nexoStore.updateTransaction(tx);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Movimentação atualizada!')));
    } else {
      nexoStore.addTransaction(tx);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Movimentação registrada!')));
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
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    icon: Icon(Icons.arrow_downward_rounded, size: 18),
                    label: Text('Despesa'),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    icon: Icon(Icons.arrow_upward_rounded, size: 18),
                    label: Text('Receita'),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (set) => _changeType(set.first),
              ),
              const SizedBox(height: 20),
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
                  hintText: 'Ex: Supermercado, Salário...',
                  prefixIcon: Icon(Icons.description_outlined),
                ),
              ),
              const SizedBox(height: 14),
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
              if (_type == TransactionType.expense &&
                  _paymentMethod == 'Cartão de Crédito' &&
                  nexoStore.creditCards.isNotEmpty &&
                  !isEditing) ...[
                const SizedBox(height: 14),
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
                child: Text(isEditing ? 'Salvar alterações' : 'Confirmar lançamento'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
