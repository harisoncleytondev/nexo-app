import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state_view.dart';
import 'new_transaction_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  int _filterIndex = 0; // 0: Todas, 1: Receitas, 2: Despesas
  String _searchQuery = '';
  bool _showSearch = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final filtered = nexoStore.transactions.where((item) {
          if (_filterIndex == 1 && !item.isIncome) return false;
          if (_filterIndex == 2 && item.isIncome) return false;
          if (_searchQuery.isNotEmpty &&
              !item.title.toLowerCase().contains(_searchQuery.toLowerCase()) &&
              !item.category.toLowerCase().contains(_searchQuery.toLowerCase())) {
            return false;
          }
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            centerTitle: false,
            title: _showSearch
                ? TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Buscar movimentação...',
                      border: InputBorder.none,
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  )
                : const Text('Movimentações', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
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
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  children: [
                    _FilterPill(label: 'Todas', selected: _filterIndex == 0, onTap: () => setState(() => _filterIndex = 0)),
                    const SizedBox(width: 8),
                    _FilterPill(label: 'Receitas', selected: _filterIndex == 1, onTap: () => setState(() => _filterIndex = 1)),
                    const SizedBox(width: 8),
                    _FilterPill(label: 'Despesas', selected: _filterIndex == 2, onTap: () => setState(() => _filterIndex = 2)),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyStateView(
                        icon: Icons.receipt_long_rounded,
                        title: 'Nenhuma movimentação encontrada',
                        subtitle: 'Tente outro filtro ou registre uma nova movimentação agora.',
                        actionLabel: 'Nova Despesa',
                        onAction: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const NewTransactionScreen()),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(20),
                        itemCount: filtered.length,
                        itemBuilder: (context, idx) {
                          final item = filtered[idx];
                          final amount = item.amount.toStringAsFixed(2).replaceAll('.', ',');
                          final dateStr = '${item.date.day.toString().padLeft(2, '0')}/${item.date.month.toString().padLeft(2, '0')}';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Dismissible(
                              key: Key(item.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                decoration: BoxDecoration(
                                  color: AppColors.expenseSoft,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(Icons.delete_outline_rounded, color: AppColors.expense),
                              ),
                              onDismissed: (_) => nexoStore.deleteTransaction(item.id),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                tileColor: AppColors.card,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: const BorderSide(color: AppColors.border, width: 0.7),
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: item.isIncome ? AppColors.incomeSoft : AppColors.surfaceSoft,
                                  child: Icon(
                                    item.isIncome ? Icons.arrow_upward_rounded : Icons.shopping_bag_rounded,
                                    color: item.isIncome ? AppColors.income : AppColors.primary,
                                  ),
                                ),
                                title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text('${item.category} • $dateStr • ${item.paymentMethod}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                trailing: Text(
                                  '${item.isIncome ? '+' : '-'} R\$ $amount',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: item.isIncome ? AppColors.income : AppColors.expense,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
