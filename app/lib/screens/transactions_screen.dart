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
  int _typeFilter = 0; // 0: Todas, 1: Receitas, 2: Despesas
  String _accountFilter = 'Todas';
  String _categoryFilter = 'Todas';
  String _paymentFilter = 'Todos';
  String _searchQuery = '';
  bool _showSearch = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final accounts = ['Todas', ...{...nexoStore.transactions.map((t) => t.account)}];
        final categories = ['Todas', ...{...nexoStore.transactions.map((t) => t.category)}];
        final payments = ['Todos', ...{...nexoStore.transactions.map((t) => t.paymentMethod)}];

        final filtered = nexoStore.transactions.where((item) {
          if (_typeFilter == 1 && !item.isIncome) return false;
          if (_typeFilter == 2 && item.isIncome) return false;
          if (_accountFilter != 'Todas' && item.account != _accountFilter) return false;
          if (_categoryFilter != 'Todas' && item.category != _categoryFilter) return false;
          if (_paymentFilter != 'Todos' && item.paymentMethod != _paymentFilter) return false;
          if (_searchQuery.isNotEmpty &&
              !item.title.toLowerCase().contains(_searchQuery.toLowerCase()) &&
              !item.category.toLowerCase().contains(_searchQuery.toLowerCase()) &&
              !item.account.toLowerCase().contains(_searchQuery.toLowerCase())) {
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
                    decoration: const InputDecoration(hintText: 'Buscar por nome, categoria ou conta...', border: InputBorder.none),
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
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                child: Row(
                  children: [
                    _FilterPill(label: 'Todas', selected: _typeFilter == 0, onTap: () => setState(() => _typeFilter = 0)),
                    const SizedBox(width: 8),
                    _FilterPill(label: 'Receitas', selected: _typeFilter == 1, onTap: () => setState(() => _typeFilter = 1)),
                    const SizedBox(width: 8),
                    _FilterPill(label: 'Despesas', selected: _typeFilter == 2, onTap: () => setState(() => _typeFilter = 2)),
                  ],
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                child: Row(
                  children: [
                    _DropdownFilter(
                      label: 'Conta',
                      value: _accountFilter,
                      items: accounts,
                      onChanged: (v) => setState(() => _accountFilter = v ?? 'Todas'),
                    ),
                    const SizedBox(width: 8),
                    _DropdownFilter(
                      label: 'Categoria',
                      value: _categoryFilter,
                      items: categories,
                      onChanged: (v) => setState(() => _categoryFilter = v ?? 'Todas'),
                    ),
                    const SizedBox(width: 8),
                    _DropdownFilter(
                      label: 'Pagamento',
                      value: _paymentFilter,
                      items: payments,
                      onChanged: (v) => setState(() => _paymentFilter = v ?? 'Todos'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyStateView(
                        icon: Icons.receipt_long_rounded,
                        title: 'Nenhuma movimentação encontrada',
                        subtitle: 'Ajuste os filtros ou registre uma nova movimentação.',
                        actionLabel: 'Limpar filtros',
                        onAction: () => setState(() {
                          _typeFilter = 0;
                          _accountFilter = 'Todas';
                          _categoryFilter = 'Todas';
                          _paymentFilter = 'Todos';
                          _searchQuery = '';
                        }),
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
                                decoration: BoxDecoration(color: AppColors.expenseSoft, borderRadius: BorderRadius.circular(16)),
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
                                subtitle: Text(
                                  '${item.account} • ${item.category} • $dateStr • ${item.paymentMethod}',
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                                ),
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
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NewTransactionScreen()),
            ),
            child: const Icon(Icons.add_rounded),
          ),
        );
      },
    );
  }
}

class _DropdownFilter extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const _DropdownFilter({required this.label, required this.value, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : items.first,
          style: const TextStyle(fontSize: 12.5, color: AppColors.textPrimary, fontWeight: FontWeight.w600),
          items: items.map((e) => DropdownMenuItem(value: e, child: Text('$label: $e'))).toList(),
          onChanged: onChanged,
        ),
      ),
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
          style: TextStyle(color: selected ? Colors.white : AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ),
    );
  }
}
