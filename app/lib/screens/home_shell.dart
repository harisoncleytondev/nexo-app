import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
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

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  bool _sidebarExpanded = true;
  bool _sidebarHidden = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    nexoStore.startRealtimeSync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    nexoStore.stopRealtimeSync();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      nexoStore.syncSilently();
      nexoStore.startRealtimeSync();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      nexoStore.stopRealtimeSync();
    }
  }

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
    (icon: Icons.home_rounded, label: 'Início'),
    (icon: Icons.swap_horiz_rounded, label: 'Movimentações'),
    (icon: Icons.event_repeat_rounded, label: 'Contas'),
    (icon: Icons.credit_card_rounded, label: 'Cartões'),
    (icon: Icons.calendar_today_rounded, label: 'Agenda'),
    (icon: Icons.bar_chart_rounded, label: 'Relatórios'),
    (icon: Icons.auto_awesome_rounded, label: 'Assistente'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 820;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCard : AppColors.card;
    final borderCol = isDark ? AppColors.darkBorder : AppColors.border;
    final softBg = isDark ? AppColors.surfaceSoftDark : AppColors.surfaceSoft;

    if (isDesktop) {
      final sidebarWidth = _sidebarHidden ? 0.0 : (_sidebarExpanded ? 216.0 : 72.0);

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
                        const SizedBox(height: 20),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment:
                                _sidebarExpanded ? MainAxisAlignment.spaceBetween : MainAxisAlignment.center,
                            children: [
                              if (_sidebarExpanded)
                                const Row(
                                  children: [
                                    Icon(Icons.account_balance_wallet_rounded, color: AppColors.primary, size: 24),
                                    SizedBox(width: 10),
                                    Text(
                                      'Nexo',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: _sidebarExpanded ? 'Recolher' : 'Expandir',
                                icon: Icon(
                                  _sidebarExpanded ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                                  color: AppColors.textSecondary,
                                ),
                                onPressed: () => setState(() => _sidebarExpanded = !_sidebarExpanded),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: _navItems.length,
                            itemBuilder: (context, idx) {
                              final item = _navItems[idx];
                              final selected = _currentIndex == idx;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => setState(() => _currentIndex = idx),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    height: 44,
                                    padding: EdgeInsets.symmetric(horizontal: _sidebarExpanded ? 14 : 0),
                                    decoration: BoxDecoration(
                                      color: selected ? softBg : Colors.transparent,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          _sidebarExpanded ? MainAxisAlignment.start : MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          item.icon,
                                          color: selected ? AppColors.primary : AppColors.textSecondary,
                                          size: 20,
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
                                                fontSize: 14,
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
                        Padding(
                          padding: const EdgeInsets.all(12),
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
                                  icon: const Icon(Icons.settings_outlined, size: 18, color: AppColors.textSecondary),
                                  label: const Text(
                                    'Ajustes',
                                    style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
                                  ),
                                ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Ocultar menu',
                                icon: const Icon(Icons.view_sidebar_outlined, size: 19, color: AppColors.textSecondary),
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
                padding: const EdgeInsets.only(top: 16),
                child: IconButton(
                  tooltip: 'Mostrar menu',
                  icon: const Icon(Icons.menu_rounded, color: AppColors.primary),
                  onPressed: () => setState(() => _sidebarHidden = false),
                ),
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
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

    const mobileTabToScreenIndex = [0, 1, 3, 4];
    final mappedTab = mobileTabToScreenIndex.indexOf(_currentIndex);
    final mobileIndex = mappedTab != -1 ? mappedTab : 4;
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
            setState(() => _currentIndex = mobileTabToScreenIndex[idx]);
          }
        },
        indicatorColor: softBg,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Início'),
          NavigationDestination(icon: Icon(Icons.swap_horiz_rounded), label: 'Extrato'),
          NavigationDestination(icon: Icon(Icons.credit_card_rounded), label: 'Cartões'),
          NavigationDestination(icon: Icon(Icons.calendar_today_rounded), label: 'Agenda'),
          NavigationDestination(icon: Icon(Icons.more_horiz_rounded), label: 'Mais'),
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
                title: const Text('Contas & Obrigações'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _currentIndex = 2);
                },
              ),
              ListTile(
                leading: const Icon(Icons.bar_chart_rounded, color: AppColors.primary),
                title: const Text('Relatórios'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _currentIndex = 5);
                },
              ),
              ListTile(
                leading: const Icon(Icons.auto_awesome_rounded, color: AppColors.primary),
                title: const Text('Assistente Financeiro'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _currentIndex = 6);
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings_outlined, color: AppColors.primary),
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
