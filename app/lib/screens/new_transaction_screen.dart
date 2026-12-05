import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';

class NewTransactionScreen extends StatefulWidget {
  const NewTransactionScreen({super.key});

  @override
  State<NewTransactionScreen> createState() => _NewTransactionScreenState();
}

class _NewTransactionScreenState extends State<NewTransactionScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _amountController = TextEditingController(text: '0,00');
  final TextEditingController _notesController = TextEditingController();
  bool _isIncome = false;
  String _category = 'Alimentação';
  String _paymentMethod = 'Pix';

  final List<String> _categories = ['Alimentação', 'Transporte', 'Moradia', 'Saúde', 'Lazer', 'Salário', 'Outros'];
  final List<String> _payments = ['Pix', 'Crédito', 'Débito', 'Dinheiro', 'Boleto'];

  void _save() {
    final raw = _amountController.text.replaceAll('.', '').replaceAll(',', '.').trim();
    final amount = double.tryParse(raw) ?? 0.0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um valor maior que zero.')),
      );
      return;
    }

    final title = _titleController.text.trim().isEmpty ? _category : _titleController.text.trim();
    nexoStore.addTransaction(
      TransactionItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        category: _category,
        amount: amount,
        isIncome: _isIncome,
        paymentMethod: _paymentMethod,
        date: DateTime.now(),
        notes: _notesController.text.trim(),
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${_isIncome ? 'Receita' : 'Despesa'} salva com sucesso!')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isIncome ? 'Nova Receita' : 'Nova Despesa')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: !_isIncome ? AppColors.primary : AppColors.surfaceSoft,
                      foregroundColor: !_isIncome ? Colors.white : AppColors.textPrimary,
                    ),
                    onPressed: () => setState(() => _isIncome = false),
                    child: const Text('Despesa'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isIncome ? AppColors.income : AppColors.surfaceSoft,
                      foregroundColor: _isIncome ? Colors.white : AppColors.textPrimary,
                    ),
                    onPressed: () => setState(() => _isIncome = true),
                    child: const Text('Receita'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
            decoration: BoxDecoration(
              color: const Color(0xFFEEEEF2),
              borderRadius: BorderRadius.circular(18),
            ),
            child: TextField(
              controller: _amountController,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              decoration: const InputDecoration(
                border: InputBorder.none,
                prefixText: 'R\$ ',
                prefixStyle: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.textSecondary),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  icon: Icon(Icons.edit_rounded, color: AppColors.textSecondary),
                  border: InputBorder.none,
                  labelText: 'Descrição',
                  hintText: 'Ex: Supermercado, Salário...',
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.local_offer_rounded, color: AppColors.textSecondary),
              title: const Text('Categoria', style: TextStyle(fontWeight: FontWeight.w600)),
              trailing: DropdownButton<String>(
                value: _category,
                underline: const SizedBox.shrink(),
                items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _category = v ?? _category),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.credit_card_rounded, color: AppColors.textSecondary),
              title: const Text('Forma de pagamento', style: TextStyle(fontWeight: FontWeight.w600)),
              trailing: DropdownButton<String>(
                value: _paymentMethod,
                underline: const SizedBox.shrink(),
                items: _payments.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                onChanged: (v) => setState(() => _paymentMethod = v ?? _paymentMethod),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: TextField(
                controller: _notesController,
                decoration: const InputDecoration(
                  icon: Icon(Icons.chat_bubble_outline_rounded, color: AppColors.textSecondary),
                  border: InputBorder.none,
                  labelText: 'Observações (opcional)',
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _save,
            child: Text(_isIncome ? 'Salvar Receita' : 'Salvar Despesa'),
          ),
        ],
      ),
    );
  }
}
