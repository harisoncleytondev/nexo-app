import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AgendaTasksScreen extends StatefulWidget {
  const AgendaTasksScreen({super.key});

  @override
  State<AgendaTasksScreen> createState() => _AgendaTasksScreenState();
}

class _AgendaTasksScreenState extends State<AgendaTasksScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  final List<Map<String, dynamic>> _events = [
    {'title': 'Dentista', 'when': 'Amanhã • 14:30', 'desc': 'Consulta de rotina', 'notify': '14:30'},
    {'title': 'Reunião do Projeto Nexo', 'when': 'Segunda • Sem horário', 'desc': 'Revisão de sprint', 'notify': '06:00 (padrão)'},
  ];

  final List<Map<String, dynamic>> _tasks = [
    {'title': 'Pagar fatura do cartão', 'priority': 'Alta', 'notify': '15:00', 'done': false},
    {'title': 'Comprar ração do cachorro', 'priority': 'Média', 'notify': '06:00 (padrão)', 'done': false},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda & Tarefas'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Agenda'),
            Tab(text: 'Tarefas (To-Do)'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () {},
        child: const Icon(Icons.add_rounded),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: _events.length,
            itemBuilder: (context, index) {
              final ev = _events[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.surfaceSoft,
                      child: Icon(Icons.event_rounded, color: AppColors.primary),
                    ),
                    title: Text(ev['title'] as String, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${ev['when']}\n${ev['desc']} • Notificar: ${ev['notify']}'),
                    isThreeLine: true,
                  ),
                ),
              );
            },
          ),
          ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: _tasks.length,
            itemBuilder: (context, index) {
              final task = _tasks[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: CheckboxListTile(
                    activeColor: AppColors.primary,
                    value: task['done'] as bool,
                    onChanged: (val) => setState(() => _tasks[index]['done'] = val ?? false),
                    title: Text(
                      task['title'] as String,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: (task['done'] as bool) ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    subtitle: Text('Prioridade: ${task['priority']} • Notificação: ${task['notify']}'),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
