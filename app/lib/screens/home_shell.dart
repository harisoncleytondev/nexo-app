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

  final List<Widget> _screens = const [
    DashboardScreen(),
    TransactionsScreen(),
    RecurringBillsScreen(),
    AgendaTasksScreen(),
    ReportsScreen(),
    AssistantScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 760;

    if (isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _currentIndex,
              onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
              labelType: NavigationRailLabelType.all,
              selectedIconTheme: const IconThemeData(color: AppColors.primary),
              selectedLabelTextStyle: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
              destinations: const [
                NavigationRailDestination(icon: Icon(Icons.home_rounded), label: Text('Início')),
                NavigationRailDestination(icon: Icon(Icons.receipt_long_rounded), label: Text('Movimentações')),
                NavigationRailDestination(icon: Icon(Icons.account_balance_wallet_rounded), label: Text('Contas')),
                NavigationRailDestination(icon: Icon(Icons.event_note_rounded), label: Text('Agenda')),
                NavigationRailDestination(icon: Icon(Icons.bar_chart_rounded), label: Text('Relatórios')),
                NavigationRailDestination(icon: Icon(Icons.smart_toy_rounded), label: Text('Assistente')),
              ],
            ),
            const VerticalDivider(width: 1, color: AppColors.border),
            Expanded(child: _screens[_currentIndex]),
          ],
        ),
      );
    }

    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        indicatorColor: AppColors.surfaceSoft,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Início'),
          NavigationDestination(icon: Icon(Icons.receipt_long_rounded), label: 'Movimentações'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_rounded), label: 'Contas'),
          NavigationDestination(icon: Icon(Icons.event_note_rounded), label: 'Agenda'),
          NavigationDestination(icon: Icon(Icons.bar_chart_rounded), label: 'Relatórios'),
          NavigationDestination(icon: Icon(Icons.smart_toy_rounded), label: 'Assistente'),
        ],
      ),
    );
  }
}
