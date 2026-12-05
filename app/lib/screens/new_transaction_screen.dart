import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class NewTransactionScreen extends StatefulWidget {
  const NewTransactionScreen({super.key});

  @override
  State<NewTransactionScreen> createState() => _NewTransactionScreenState();
}

class _NewTransactionScreenState extends State<NewTransactionScreen> {
  final TextEditingController _amountController = TextEditingController(text: '0,00');
  final TextEditingController _notesController = TextEditingController();
  String _category = 'Alimentação';
  String _paymentMethod = 'Pix';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nova Despesa')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.restaurant_rounded, color: AppColors.primary, size: 32),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            decoration: BoxDecoration(
              color: const Color(0xFFEEEEF2),
              borderRadius: BorderRadius.circular(18),
            ),
            child: TextField(
              controller: _amountController,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.textSecondary),
              decoration: const InputDecoration(
                border: InputBorder.none,
                prefixText: 'R\$ ',
                prefixStyle: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.textSecondary),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _OptionTile(
            icon: Icons.local_offer_rounded,
            title: 'Categoria',
            subtitle: _category,
            onTap: () => setState(() => _category = _category == 'Alimentação' ? 'Transporte' : 'Alimentação'),
          ),
          const SizedBox(height: 12),
          _OptionTile(
            icon: Icons.calendar_today_rounded,
            title: 'Data',
            subtitle: 'Hoje',
            onTap: () {},
          ),
          const SizedBox(height: 12),
          _OptionTile(
            icon: Icons.credit_card_rounded,
            title: 'Forma de pagamento',
            subtitle: _paymentMethod,
            onTap: () => setState(() => _paymentMethod = _paymentMethod == 'Pix' ? 'Crédito' : 'Pix'),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                controller: _notesController,
                decoration: const InputDecoration(
                  icon: Icon(Icons.chat_bubble_outline_rounded, color: AppColors.textSecondary),
                  border: InputBorder.none,
                  labelText: 'Observações (opcional)',
                  hintText: 'Ex: almoço...',
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Despesa salva com sucesso!')),
              );
              Navigator.of(context).pop();
            },
            child: const Text('Salvar Despesa'),
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _OptionTile({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: AppColors.textSecondary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(color: AppColors.textSecondary)),
        trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
      ),
    );
  }
}
