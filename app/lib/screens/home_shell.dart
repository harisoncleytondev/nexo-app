import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'agenda_tasks_screen.dart';
import 'assistant_screen.dart';
import 'dashboard_screen.dart';
import 'recurring_bills_screen.dart';
import 'reports_screen.dart';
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

  final List<Widget> _screens = const [
    DashboardScreen(),
    TransactionsScreen(),
    RecurringBillsScreen(),
    AgendaTasksScreen(),
    ReportsScreen(),
    AssistantScreen(),
  ];

  final List<({IconData icon, String label})> _navItems = const [
    (icon: Icons.home_rounded, label: 'Início'),
    (icon: Icons.receipt_long_rounded, label: 'Movimentações'),
    (icon: Icons.account_balance_wallet_rounded, label: 'Contas'),
    (icon: Icons.event_note_rounded, label: 'Agenda'),
    (icon: Icons.bar_chart_rounded, label: 'Relatórios'),
    (icon: Icons.smart_toy_rounded, label: 'Assistente'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 760;

    if (isDesktop) {
      final sidebarWidth = _sidebarHidden ? 0.0 : (_sidebarExpanded ? 220.0 : 76.0);

      return Scaffold(
        body: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: sidebarWidth,
              clipBehavior: Clip.hardEdge,
              decoration: const BoxDecoration(
                color: AppColors.card,
                border: Border(right: BorderSide(color: AppColors.border, width: 0.8)),
              ),
              child: _sidebarHidden
                  ? const SizedBox.shrink()
                  : Column(
                      children: [
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            mainAxisAlignment: _sidebarExpanded ? MainAxisAlignment.spaceBetween : MainAxisAlignment.center,
                            children: [
                              if (_sidebarExpanded)
                                const Text(
                                  'Nexo',
                                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primary),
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
                                padding: const EdgeInsets.only(bottom: 6),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => setState(() => _currentIndex = idx),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    height: 46,
                                    padding: EdgeInsets.symmetric(horizontal: _sidebarExpanded ? 14 : 0),
                                    decoration: BoxDecoration(
                                      color: selected ? AppColors.surfaceSoft : Colors.transparent,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: _sidebarExpanded ? MainAxisAlignment.start : MainAxisAlignment.center,
                                      children: [
                                        Icon(item.icon, color: selected ? AppColors.primary : AppColors.textSecondary, size: 22),
                                        if (_sidebarExpanded) ...[
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              item.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: selected ? AppColors.primary : AppColors.textPrimary,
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
                          child: IconButton(
                            tooltip: 'Ocultar barra lateral',
                            icon: const Icon(Icons.visibility_off_outlined, size: 20, color: AppColors.textSecondary),
                            onPressed: () => setState(() => _sidebarHidden = true),
                          ),
                        ),
                      ],
                    ),
            ),
            Expanded(
              child: Stack(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: KeyedSubtree(
                      key: ValueKey(_currentIndex),
                      child: _screens[_currentIndex],
                    ),
                  ),
                  if (_sidebarHidden)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: FloatingActionButton.small(
                        heroTag: 'show_sidebar',
                        backgroundColor: AppColors.card,
                        foregroundColor: AppColors.primary,
                        onPressed: () => setState(() => _sidebarHidden = false),
                        child: const Icon(Icons.menu_rounded),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: KeyedSubtree(
          key: ValueKey(_currentIndex),
          child: _screens[_currentIndex],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        indicatorColor: AppColors.surfaceSoft,
        destinations: _navItems
            .map((item) => NavigationDestination(icon: Icon(item.icon), label: item.label))
            .toList(),
      ),
    );
  }
}
