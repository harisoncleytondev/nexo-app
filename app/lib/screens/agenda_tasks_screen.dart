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
  DateTime _selectedDate = DateTime(2026, 12, 6);
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  void _triggerNotificationPreview() {
    final pending = nexoStore.tasks.where((t) => !t.isDone).toList();
    final nextTime = pending.isNotEmpty ? (pending.first.notifyTime ?? '06:00 (padrão)') : '06:00 (padrão)';
    final title = pending.isNotEmpty ? pending.first.title : 'Sem tarefas pendentes';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        content: Text('Notificação Nexo ($nextTime): $title'),
        action: SnackBarAction(
          label: 'OK',
          textColor: Colors.white,
          onPressed: () {},
        ),
      ),
    );
  }

  void _showAddBottomSheet() {
    final isAgenda = _tabController.index == 0;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    DateTime pickedDate = _selectedDate;
    TimeOfDay? pickedTime;
    String priority = 'Média';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAgenda ? 'Novo Compromisso' : 'Nova Tarefa (To-Do)',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: 'O quê (Título)',
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 12),
              if (isAgenda) ...[
                TextField(
                  controller: descCtrl,
                  decoration: InputDecoration(
                    labelText: 'Descrição (opcional)',
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final d = await showDatePicker(
                          context: ctx,
                          initialDate: pickedDate,
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2030),
                        );
                        if (d != null) setModalState(() => pickedDate = d);
                      },
                      icon: const Icon(Icons.calendar_today_rounded, size: 18),
                      label: Text('${pickedDate.day.toString().padLeft(2, '0')}/${pickedDate.month.toString().padLeft(2, '0')}'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final t = await showTimePicker(
                          context: ctx,
                          initialTime: pickedTime ?? const TimeOfDay(hour: 6, minute: 0),
                        );
                        if (t != null) setModalState(() => pickedTime = t);
                      },
                      icon: const Icon(Icons.notifications_active_rounded, size: 18),
                      label: Text(
                        pickedTime == null
                            ? '06:00 (padrão)'
                            : '${pickedTime!.hour.toString().padLeft(2, '0')}:${pickedTime!.minute.toString().padLeft(2, '0')}',
                      ),
                    ),
                  ),
                ],
              ),
              if (!isAgenda) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: priority,
                  decoration: InputDecoration(
                    labelText: 'Prioridade',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  items: ['Baixa', 'Média', 'Alta'].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                  onChanged: (v) => setModalState(() => priority = v ?? 'Média'),
                ),
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  final title = titleCtrl.text.trim();
                  if (title.isEmpty) return;
                  final timeStr = pickedTime == null
                      ? null
                      : '${pickedTime!.hour.toString().padLeft(2, '0')}:${pickedTime!.minute.toString().padLeft(2, '0')}';

                  if (isAgenda) {
                    nexoStore.addEvent(AgendaEvent(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      title: title,
                      date: pickedDate,
                      time: timeStr,
                      description: descCtrl.text.trim(),
                    ));
                  } else {
                    nexoStore.addTask(TodoTask(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      title: title,
                      priority: priority,
                      notifyTime: timeStr,
                    ));
                  }
                  Navigator.pop(ctx);
                },
                child: const Text('Salvar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final events = nexoStore.agendaEvents.where((e) {
          final sameDay = e.date.year == _selectedDate.year &&
              e.date.month == _selectedDate.month &&
              e.date.day == _selectedDate.day;
          final matchesSearch = _searchQuery.isEmpty ||
              e.title.toLowerCase().contains(_searchQuery.toLowerCase());
          return sameDay && matchesSearch;
        }).toList();

        final tasks = nexoStore.tasks.where((t) {
          return _searchQuery.isEmpty ||
              t.title.toLowerCase().contains(_searchQuery.toLowerCase());
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Agenda & Tarefas'),
            actions: [
              IconButton(
                tooltip: 'Testar notificação',
                icon: const Icon(Icons.notifications_active_rounded, color: AppColors.primary),
                onPressed: _triggerNotificationPreview,
              ),
            ],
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
            onPressed: _showAddBottomSheet,
            child: const Icon(Icons.add_rounded),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Buscar na agenda ou tarefas...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: AppColors.card,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Card(
                          child: CalendarDatePicker(
                            initialDate: _selectedDate,
                            firstDate: DateTime(2024),
                            lastDate: DateTime(2030),
                            onDateChanged: (d) => setState(() => _selectedDate = d),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (events.isEmpty)
                          EmptyStateView(
                            icon: Icons.event_available_rounded,
                            title: 'Sem compromissos neste dia',
                            subtitle: 'Selecione outra data ou adicione um compromisso.',
                            actionLabel: 'Novo Compromisso',
                            onAction: _showAddBottomSheet,
                          )
                        else
                          ...events.map((ev) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Card(
                                  child: ListTile(
                                    leading: const CircleAvatar(
                                      backgroundColor: AppColors.surfaceSoft,
                                      child: Icon(Icons.event_rounded, color: AppColors.primary),
                                    ),
                                    title: Text(ev.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                                    subtitle: Text(
                                      'Notificar: ${ev.time ?? '06:00 (padrão)'}${ev.description.isNotEmpty ? ' • ${ev.description}' : ''}',
                                    ),
                                  ),
                                ),
                              )),
                      ],
                    ),
                    tasks.isEmpty
                        ? EmptyStateView(
                            icon: Icons.checklist_rounded,
                            title: 'Nenhuma tarefa encontrada',
                            subtitle: 'Crie tarefas com horário personalizado ou lembrete às 06h00.',
                            actionLabel: 'Nova Tarefa',
                            onAction: _showAddBottomSheet,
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
              ),
            ],
          ),
        );
      },
    );
  }
}
