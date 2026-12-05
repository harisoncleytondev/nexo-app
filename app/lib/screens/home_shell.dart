import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'agenda_tasks_screen.dart';
import 'assistant_screen.dart';
import 'credit_cards_screen.dart';
import 'dashboard_screen.dart';
import 'recurring_bills_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'transactions_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;
  bool _sidebarExpanded = true;
  bool _sidebarHidden = false;

  void _navigateToTab(int idx) {
    setState(() => _currentIndex = idx);
  }

  late final List<Widget> _screens = [
    DashboardScreen(onNavigateTab: _navigateToTab),
    const TransactionsScreen(),
    const RecurringBillsScreen(),
    const CreditCardsScreen(),
    const AgendaTasksScreen(),
    const ReportsScreen(),
    const AssistantScreen(),
  ];

  final List<({IconData icon, String label})> _navItems = const [
    (icon: Icons.dashboard_rounded, label: 'Início'),
    (icon: Icons.swap_vert_circle_rounded, label: 'Movimentações'),
    (icon: Icons.event_repeat_rounded, label: 'Contas & Fixas'),
    (icon: Icons.credit_card_rounded, label: 'Cartões'),
    (icon: Icons.calendar_month_rounded, label: 'Agenda & To-Do'),
    (icon: Icons.insights_rounded, label: 'Relatórios'),
    (icon: Icons.smart_toy_rounded, label: 'Assistente IA'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 820;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCard : AppColors.card;
    final borderCol = isDark ? AppColors.darkBorder : AppColors.border;
    final softBg = isDark ? AppColors.surfaceSoftDark : AppColors.surfaceSoft;

    if (isDesktop) {
      final sidebarWidth = _sidebarHidden ? 0.0 : (_sidebarExpanded ? 232.0 : 76.0);

      return Scaffold(
        body: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              width: sidebarWidth,
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                color: cardBg,
                border: Border(right: BorderSide(color: borderCol, width: 1)),
              ),
              child: _sidebarHidden
                  ? const SizedBox.shrink()
                  : Column(
                      children: [
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            mainAxisAlignment:
                                _sidebarExpanded ? MainAxisAlignment.spaceBetween : MainAxisAlignment.center,
                            children: [
                              if (_sidebarExpanded)
                                const Row(
                                  children: [
                                    Icon(Icons.account_balance_wallet_rounded, color: AppColors.primary, size: 24),
                                    SizedBox(width: 8),
                                    Text(
                                      'Nexo',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              IconButton(
                                tooltip: _sidebarExpanded ? 'Recolher menu' : 'Expandir menu',
                                icon: Icon(_sidebarExpanded ? Icons.chevron_left_rounded : Icons.chevron_right_rounded),
                                onPressed: () => setState(() => _sidebarExpanded = !_sidebarExpanded),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            itemCount: _navItems.length,
                            itemBuilder: (context, idx) {
                              final item = _navItems[idx];
                              final selected = _currentIndex == idx;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => setState(() => _currentIndex = idx),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    height: 44,
                                    padding: EdgeInsets.symmetric(horizontal: _sidebarExpanded ? 14 : 0),
                                    decoration: BoxDecoration(
                                      color: selected ? softBg : Colors.transparent,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          _sidebarExpanded ? MainAxisAlignment.start : MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          item.icon,
                                          color: selected ? AppColors.primary : AppColors.textSecondary,
                                          size: 21,
                                        ),
                                        if (_sidebarExpanded) ...[
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              item.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: selected
                                                    ? AppColors.primary
                                                    : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
                                                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        Divider(height: 1, color: borderCol),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          child: Row(
                            mainAxisAlignment:
                                _sidebarExpanded ? MainAxisAlignment.spaceBetween : MainAxisAlignment.center,
                            children: [
                              if (_sidebarExpanded)
                                TextButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                                    );
                                  },
                                  icon: const Icon(Icons.settings_outlined, size: 18),
                                  label: const Text('Ajustes', style: TextStyle(fontSize: 13)),
                                ),
                              IconButton(
                                tooltip: 'Ocultar barra lateral',
                                icon: const Icon(Icons.dock_rounded, size: 19, color: AppColors.textSecondary),
                                onPressed: () => setState(() => _sidebarHidden = true),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
            if (_sidebarHidden)
              Container(
                width: 52,
                decoration: BoxDecoration(
                  color: cardBg,
                  border: Border(right: BorderSide(color: borderCol, width: 1)),
                ),
                alignment: Alignment.topCenter,
                padding: const EdgeInsets.only(top: 14),
                child: IconButton(
                  tooltip: 'Mostrar barra lateral',
                  icon: const Icon(Icons.menu_rounded, color: AppColors.primary),
                  onPressed: () => setState(() => _sidebarHidden = false),
                ),
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: KeyedSubtree(
                  key: ValueKey(_currentIndex),
                  child: _screens[_currentIndex],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Mobile Bottom Navigation (shows 5 primary tabs + Drawer/More access)
    final mobileIndex = _currentIndex > 4 ? 4 : _currentIndex;
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: KeyedSubtree(
          key: ValueKey(_currentIndex),
          child: _screens[_currentIndex],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: mobileIndex,
        onDestinationSelected: (idx) {
          if (idx == 4) {
            _showMobileMoreMenu(context);
          } else {
            setState(() => _currentIndex = idx);
          }
        },
        indicatorColor: softBg,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_rounded), label: 'Início'),
          NavigationDestination(icon: Icon(Icons.swap_vert_circle_rounded), label: 'Extrato'),
          NavigationDestination(icon: Icon(Icons.credit_card_rounded), label: 'Cartões'),
          NavigationDestination(icon: Icon(Icons.calendar_month_rounded), label: 'Agenda'),
          NavigationDestination(icon: Icon(Icons.apps_rounded), label: 'Mais'),
        ],
      ),
    );
  }

  void _showMobileMoreMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.event_repeat_rounded, color: AppColors.primary),
                title: const Text('Contas & Obrigações Recorrentes'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _currentIndex = 2);
                },
              ),
              ListTile(
                leading: const Icon(Icons.insights_rounded, color: AppColors.primary),
                title: const Text('Relatórios & Exportação'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _currentIndex = 5);
                },
              ),
              ListTile(
                leading: const Icon(Icons.smart_toy_rounded, color: AppColors.primary),
                title: const Text('Assistente Financeiro IA'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _currentIndex = 6);
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings_rounded, color: AppColors.primary),
                title: const Text('Configurações'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
