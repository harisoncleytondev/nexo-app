import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state_view.dart';

class AgendaTasksScreen extends StatefulWidget {
  const AgendaTasksScreen({super.key});

  @override
  State<AgendaTasksScreen> createState() => _AgendaTasksScreenState();
}

class _AgendaTasksScreenState extends State<AgendaTasksScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  void _showAddDialog() {
    final isAgenda = _tabController.index == 0;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final timeCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAgenda ? 'Novo Compromisso' : 'Nova Tarefa (To-Do)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'O quê (Título)')),
            if (isAgenda)
              TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Descrição (opcional)')),
            TextField(
              controller: timeCtrl,
              decoration: const InputDecoration(
                labelText: 'Horário de notificação (opcional)',
                hintText: 'Ex: 14:30 (vazio = 06:00)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(
            onPressed: () {
              final title = titleCtrl.text.trim();
              if (title.isEmpty) return;
              final time = timeCtrl.text.trim().isEmpty ? null : timeCtrl.text.trim();
              if (isAgenda) {
                nexoStore.addEvent(AgendaEvent(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  title: title,
                  date: DateTime.now(),
                  time: time,
                  description: descCtrl.text.trim(),
                ));
              } else {
                nexoStore.addTask(TodoTask(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  title: title,
                  notifyTime: time,
                ));
              }
              Navigator.pop(ctx);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final events = nexoStore.agendaEvents;
        final tasks = nexoStore.tasks;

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
            onPressed: _showAddDialog,
            child: const Icon(Icons.add_rounded),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              events.isEmpty
                  ? EmptyStateView(
                      icon: Icons.event_available_rounded,
                      title: 'Nenhum compromisso na agenda',
                      subtitle: 'Adicione compromissos com data, horário ou lembrete automático às 06h00.',
                      actionLabel: 'Novo Compromisso',
                      onAction: _showAddDialog,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: events.length,
                      itemBuilder: (context, index) {
                        final ev = events[index];
                        final dateStr = '${ev.date.day.toString().padLeft(2, '0')}/${ev.date.month.toString().padLeft(2, '0')}';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Card(
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: AppColors.surfaceSoft,
                                child: Icon(Icons.event_rounded, color: AppColors.primary),
                              ),
                              title: Text(ev.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                              subtitle: Text(
                                '$dateStr • ${ev.time ?? 'Sem horário'} • Notificar: ${ev.time ?? '06:00 (padrão)'}'
                                '${ev.description.isNotEmpty ? '\n${ev.description}' : ''}',
                              ),
                              isThreeLine: ev.description.isNotEmpty,
                            ),
                          ),
                        );
                      },
                    ),
              tasks.isEmpty
                  ? EmptyStateView(
                      icon: Icons.checklist_rounded,
                      title: 'Nenhuma tarefa pendente',
                      subtitle: 'Crie tarefas com horário personalizado ou receba lembrete diário às 06h00.',
                      actionLabel: 'Nova Tarefa',
                      onAction: _showAddDialog,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: tasks.length,
                      itemBuilder: (context, index) {
                        final task = tasks[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Card(
                            child: CheckboxListTile(
                              activeColor: AppColors.primary,
                              value: task.isDone,
                              onChanged: (val) => nexoStore.toggleTask(task.id, val ?? false),
                              title: Text(
                                task.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  decoration: task.isDone ? TextDecoration.lineThrough : null,
                                ),
                              ),
                              subtitle: Text('Prioridade: ${task.priority} • Notificação: ${task.notifyTime ?? '06:00 (padrão)'}'),
                            ),
                          ),
                        );
                      },
                    ),
            ],
          ),
        );
      },
    );
  }
}
