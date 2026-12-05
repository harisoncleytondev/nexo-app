import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state_view.dart';
import 'new_transaction_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  int _typeFilter = 0; // 0: Todas, 1: Receitas, 2: Despesas, 3: Transferências
  String _periodFilter = 'Todos';
  String _accountFilter = 'Todas';
  String _categoryFilter = 'Todas';
  String _paymentFilter = 'Todos';
  String _searchQuery = '';

  static const List<String> _periods = [
    'Todos',
    '12/2026',
    '11/2026',
    '10/2026',
    '09/2026',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final accountOptions = ['Todas', ...nexoStore.accounts.map((a) => a.name)];
        final categoryOptions = [
          'Todas',
          ...{...nexoStore.transactions.map((t) => t.category)},
        ];
        final paymentOptions = [
          'Todos',
          ...{...nexoStore.transactions.map((t) => t.paymentMethod)},
        ];

        final filtered = nexoStore.transactions.where((item) {
          if (_typeFilter == 1 && !item.isIncome) return false;
          if (_typeFilter == 2 && !(item.isExpense || item.isInvoicePayment)) return false;
          if (_typeFilter == 3 && !item.isTransfer) return false;

          if (_periodFilter != 'Todos') {
            final parts = _periodFilter.split('/');
            final m = int.parse(parts[0]);
            final y = int.parse(parts[1]);
            if (item.date.month != m || item.date.year != y) return false;
          }

          final accName = nexoStore.accountName(item.accountId);
          final destName = item.destinationAccountId != null ? nexoStore.accountName(item.destinationAccountId!) : '';
          if (_accountFilter != 'Todas' && accName != _accountFilter && destName != _accountFilter) {
            return false;
          }

          if (_categoryFilter != 'Todas' && item.category != _categoryFilter) return false;
          if (_paymentFilter != 'Todos' && item.paymentMethod != _paymentFilter) return false;

          if (_searchQuery.isNotEmpty) {
            final q = _searchQuery.toLowerCase();
            if (!item.title.toLowerCase().contains(q) &&
                !item.category.toLowerCase().contains(q) &&
                !accName.toLowerCase().contains(q)) {
              return false;
            }
          }
          return true;
        }).toList()
          ..sort((a, b) => b.date.compareTo(a.date));

        final sumInCents = filtered.where((t) => t.isIncome).fold(0, (s, t) => s + t.amountCents);
        final sumOutCents = filtered
            .where((t) => t.isExpense || t.isInvoicePayment)
            .fold(0, (s, t) => s + t.amountCents);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Movimentações'),
            actions: [
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const NewTransactionScreen()),
                  );
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Novo Lançamento'),
              ),
              const SizedBox(width: 12),
            ],
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1020),
              child: Column(
                children: [
                  // Search Bar + Filters Panel
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          decoration: InputDecoration(
                            hintText: 'Pesquisar por descrição, categoria ou conta...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded),
                                    onPressed: () => setState(() => _searchQuery = ''),
                                  )
                                : null,
                          ),
                          onChanged: (v) => setState(() => _searchQuery = v),
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _FilterPill(label: 'Todas', selected: _typeFilter == 0, onTap: () => setState(() => _typeFilter = 0)),
                              const SizedBox(width: 8),
                              _FilterPill(label: 'Receitas', selected: _typeFilter == 1, onTap: () => setState(() => _typeFilter = 1)),
                              const SizedBox(width: 8),
                              _FilterPill(label: 'Despesas', selected: _typeFilter == 2, onTap: () => setState(() => _typeFilter = 2)),
                              const SizedBox(width: 8),
                              _FilterPill(label: 'Transferências', selected: _typeFilter == 3, onTap: () => setState(() => _typeFilter = 3)),
                              const SizedBox(width: 14),
                              _FilterDropdown(
                                label: 'Período',
                                value: _periodFilter,
                                items: _periods,
                                onChanged: (v) => setState(() => _periodFilter = v ?? 'Todos'),
                              ),
                              const SizedBox(width: 8),
                              _FilterDropdown(
                                label: 'Conta',
                                value: _accountFilter,
                                items: accountOptions,
                                onChanged: (v) => setState(() => _accountFilter = v ?? 'Todas'),
                              ),
                              const SizedBox(width: 8),
                              _FilterDropdown(
                                label: 'Categoria',
                                value: _categoryFilter,
                                items: categoryOptions,
                                onChanged: (v) => setState(() => _categoryFilter = v ?? 'Todas'),
                              ),
                              const SizedBox(width: 8),
                              _FilterDropdown(
                                label: 'Pagamento',
                                value: _paymentFilter,
                                items: paymentOptions,
                                onChanged: (v) => setState(() => _paymentFilter = v ?? 'Todos'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Filtered Summary Strip
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Theme.of(context).dividerColor),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${filtered.length} registros', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          Wrap(
                            spacing: 16,
                            children: [
                              Text(
                                'Entradas: ${AppFormatters.currencyFromCents(sumInCents)}',
                                style: const TextStyle(color: AppColors.income, fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                              Text(
                                'Saídas: ${AppFormatters.currencyFromCents(sumOutCents)}',
                                style: const TextStyle(color: AppColors.expense, fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Transactions List
                  Expanded(
                    child: filtered.isEmpty
                        ? EmptyStateView(
                            icon: Icons.filter_alt_off_rounded,
                            title: 'Nenhuma movimentação neste filtro',
                            subtitle: 'Limpe os filtros aplicados ou cadastre um novo lançamento.',
                            actionLabel: 'Limpar Filtros',
                            onAction: () => setState(() {
                              _typeFilter = 0;
                              _periodFilter = 'Todos';
                              _accountFilter = 'Todas';
                              _categoryFilter = 'Todas';
                              _paymentFilter = 'Todos';
                              _searchQuery = '';
                            }),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                            itemCount: filtered.length,
                            itemBuilder: (context, idx) {
                              final item = filtered[idx];
                              final accLabel = item.isTransfer
                                  ? '${nexoStore.accountName(item.accountId)} -> ${nexoStore.accountName(item.destinationAccountId ?? '')}'
                                  : nexoStore.accountName(item.accountId);

                              final (icon, iconColor, bgSoft, prefix) = switch (item.type) {
                                TransactionType.income => (Icons.south_west_rounded, AppColors.income, AppColors.incomeSoft, '+'),
                                TransactionType.transfer => (Icons.swap_horiz_rounded, AppColors.info, AppColors.infoSoft, '~'),
                                TransactionType.invoicePayment => (Icons.credit_score_rounded, AppColors.warning, AppColors.warningSoft, '-'),
                                TransactionType.expense => (Icons.north_east_rounded, AppColors.expense, AppColors.expenseSoft, '-'),
                              };

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Card(
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                    onTap: item.isInvoicePayment
                                        ? null
                                        : () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) => NewTransactionScreen(existingItem: item),
                                              ),
                                            );
                                          },
                                    leading: CircleAvatar(
                                      backgroundColor: bgSoft,
                                      child: Icon(icon, color: iconColor, size: 20),
                                    ),
                                    title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                                    subtitle: Text(
                                      '${AppFormatters.shortDate(item.date)} • $accLabel • ${item.category} • ${item.paymentMethod}',
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '$prefix ${AppFormatters.currencyFromCents(item.amountCents)}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14.5,
                                            color: item.isIncome
                                                ? AppColors.income
                                                : (item.isTransfer ? AppColors.info : AppColors.expense),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        IconButton(
                                          tooltip: 'Estornar / Excluir',
                                          icon: const Icon(Icons.delete_outline_rounded, size: 19, color: AppColors.textSecondary),
                                          onPressed: () {
                                            nexoStore.deleteTransaction(item.id);
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text('Lançamento "${item.title}" removido.')),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final safeValue = items.contains(value) ? value : items.first;
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: safeValue,
          style: TextStyle(
            fontSize: 12.5,
            color: Theme.of(context).textTheme.bodyLarge?.color,
            fontWeight: FontWeight.w600,
          ),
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 36,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.primaryDark,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }
}
