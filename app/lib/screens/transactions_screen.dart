import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/hold_action_menu.dart';
import 'new_transaction_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  int _typeFilter = 0; // 0: Todas, 1: Receitas, 2: Despesas
  String _periodFilter = 'Todos';
  String _categoryFilter = 'Todas';
  String _paymentFilter = 'Todos';
  String _searchQuery = '';
  bool _showAdvancedFilters = false;
  bool _showSearchBar = false;

  static const List<String> _periods = ['Todos', '12/2026', '11/2026', '10/2026'];

  int get _activeAdvancedCount {
    var c = 0;
    if (_periodFilter != 'Todos') c++;
    if (_categoryFilter != 'Todas') c++;
    if (_paymentFilter != 'Todos') c++;
    return c;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final isWide = MediaQuery.of(context).size.width >= 820;
        final categoryOptions = ['Todas', ...{...nexoStore.transactions.map((t) => t.category)}];
        final paymentOptions = ['Todos', ...{...nexoStore.transactions.map((t) => t.paymentMethod)}];

        final filtered = nexoStore.transactions.where((item) {
          if (_typeFilter == 1 && !item.isIncome) return false;
          if (_typeFilter == 2 && !(item.isExpense || item.isInvoicePayment)) return false;

          if (_periodFilter != 'Todos') {
            final parts = _periodFilter.split('/');
            if (item.date.month != int.parse(parts[0]) || item.date.year != int.parse(parts[1])) {
              return false;
            }
          }

          if (_categoryFilter != 'Todas' && item.category != _categoryFilter) return false;
          if (_paymentFilter != 'Todos' && item.paymentMethod != _paymentFilter) return false;

          if (_searchQuery.isNotEmpty) {
            final q = _searchQuery.toLowerCase();
            if (!item.title.toLowerCase().contains(q) &&
                !item.category.toLowerCase().contains(q)) {
              return false;
            }
          }
          return true;
        }).toList()
          ..sort((a, b) => b.date.compareTo(a.date));

        return Scaffold(
          appBar: AppBar(
            title: _showSearchBar
                ? TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Buscar por descrição ou categoria...',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  )
                : const Text('Movimentações'),
            actions: [
              IconButton(
                tooltip: _showSearchBar ? 'Fechar busca' : 'Buscar',
                icon: Icon(_showSearchBar ? Icons.close_rounded : Icons.search_rounded),
                onPressed: () {
                  setState(() {
                    _showSearchBar = !_showSearchBar;
                    if (!_showSearchBar) _searchQuery = '';
                  });
                },
              ),
              TextButton.icon(
                onPressed: () => setState(() => _showAdvancedFilters = !_showAdvancedFilters),
                icon: Icon(
                  _showAdvancedFilters ? Icons.filter_list_off_rounded : Icons.tune_rounded,
                  size: 18,
                ),
                label: Text(_activeAdvancedCount > 0 ? 'Filtros ($_activeAdvancedCount)' : 'Filtros'),
              ),
              if (isWide)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const NewTransactionScreen()),
                      );
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Adicionar'),
                  ),
                ),
              const SizedBox(width: 20),
            ],
          ),
          floatingActionButton: isWide
              ? null
              : FloatingActionButton(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const NewTransactionScreen()),
                  ),
                  child: const Icon(Icons.add_rounded),
                ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(isWide ? 28 : 20, 4, isWide ? 28 : 20, 12),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _TypePill(label: 'Todas', selected: _typeFilter == 0, onTap: () => setState(() => _typeFilter = 0)),
                          const SizedBox(width: 8),
                          _TypePill(label: 'Receitas', selected: _typeFilter == 1, onTap: () => setState(() => _typeFilter = 1)),
                          const SizedBox(width: 8),
                          _TypePill(label: 'Despesas', selected: _typeFilter == 2, onTap: () => setState(() => _typeFilter = 2)),
                        ],
                      ),
                    ),
                  ),
                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 180),
                    crossFadeState: _showAdvancedFilters ? CrossFadeState.showFirst : CrossFadeState.showSecond,
                    firstChild: Padding(
                      padding: EdgeInsets.fromLTRB(isWide ? 28 : 20, 0, isWide ? 28 : 20, 16),
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _FilterSelect(
                            label: 'Período',
                            value: _periodFilter,
                            items: _periods,
                            onChanged: (v) => setState(() => _periodFilter = v ?? 'Todos'),
                          ),
                          _FilterSelect(
                            label: 'Categoria',
                            value: _categoryFilter,
                            items: categoryOptions,
                            onChanged: (v) => setState(() => _categoryFilter = v ?? 'Todas'),
                          ),
                          _FilterSelect(
                            label: 'Pagamento',
                            value: _paymentFilter,
                            items: paymentOptions,
                            onChanged: (v) => setState(() => _paymentFilter = v ?? 'Todos'),
                          ),
                          if (_activeAdvancedCount > 0)
                            TextButton(
                              onPressed: () => setState(() {
                                _periodFilter = 'Todos';
                                _categoryFilter = 'Todas';
                                _paymentFilter = 'Todos';
                              }),
                              child: const Text('Limpar'),
                            ),
                        ],
                      ),
                    ),
                    secondChild: const SizedBox.shrink(),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? EmptyStateView(
                            icon: Icons.receipt_long_rounded,
                            title: 'Nenhuma movimentação encontrada',
                            subtitle: 'Altere os filtros selecionados ou registre uma nova movimentação.',
                            actionLabel: 'Limpar filtros',
                            onAction: () => setState(() {
                              _typeFilter = 0;
                              _periodFilter = 'Todos';
                              _categoryFilter = 'Todas';
                              _paymentFilter = 'Todos';
                              _searchQuery = '';
                            }),
                          )
                        : ListView(
                            padding: EdgeInsets.fromLTRB(isWide ? 28 : 20, 4, isWide ? 28 : 20, 40),
                            children: [
                              Card(
                                child: Column(
                                  children: filtered.asMap().entries.map((entry) {
                                    final idx = entry.key;
                                    final item = entry.value;
                                    final isLast = idx == filtered.length - 1;

                                    final (icon, iconColor, bgSoft, prefix) = switch (item.type) {
                                      TransactionType.income => (Icons.arrow_upward_rounded, AppColors.income, AppColors.incomeSoft, '+'),
                                      TransactionType.invoicePayment => (Icons.credit_card_rounded, AppColors.warning, AppColors.warningSoft, '-'),
                                      TransactionType.expense => (Icons.arrow_downward_rounded, AppColors.primary, AppColors.surfaceSoft, '-'),
                                    };

                                    return Column(
                                      children: [
                                        HoldActionMenu(
                                          title: item.title,
                                          onTap: item.isInvoicePayment
                                              ? null
                                              : () => Navigator.of(context).push(
                                                    MaterialPageRoute(
                                                      builder: (_) => NewTransactionScreen(existingItem: item),
                                                    ),
                                                  ),
                                          onEdit: item.isInvoicePayment
                                              ? null
                                              : () => Navigator.of(context).push(
                                                    MaterialPageRoute(
                                                      builder: (_) => NewTransactionScreen(existingItem: item),
                                                    ),
                                                  ),
                                          onDelete: () {
                                            nexoStore.deleteTransaction(item.id);
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text('"${item.title}" excluído.')),
                                            );
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: 42,
                                                  height: 42,
                                                  decoration: BoxDecoration(color: bgSoft, shape: BoxShape.circle),
                                                  child: Icon(icon, color: iconColor, size: 20),
                                                ),
                                                const SizedBox(width: 16),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        item.title,
                                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                                      ),
                                                      const SizedBox(height: 3),
                                                      Text(
                                                        '${AppFormatters.dayMonth(item.date)}  •  ${item.paymentMethod}',
                                                        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Column(
                                                  crossAxisAlignment: CrossAxisAlignment.end,
                                                  children: [
                                                    Text(
                                                      '$prefix ${AppFormatters.currencyFromCents(item.amountCents)}'.trim(),
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.w700,
                                                        fontSize: 15,
                                                        fontFeatures: const [FontFeature.tabularFigures()],
                                                        color: item.isIncome ? AppColors.income : AppColors.expense,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      item.category,
                                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        if (!isLast) Divider(height: 1, indent: 78, color: Theme.of(context).dividerColor),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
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

class _FilterSelect extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const _FilterSelect({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final safeValue = items.contains(value) ? value : items.first;
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: safeValue,
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context).textTheme.bodyLarge?.color,
            fontWeight: FontWeight.w500,
          ),
          items: items.map((e) => DropdownMenuItem(value: e, child: Text('$label: $e'))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TypePill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 38,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : (isDark ? AppColors.surfaceSoftDark : AppColors.surfaceSoft),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimary),
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }
}
