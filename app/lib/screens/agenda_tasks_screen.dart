import 'package:flutter/material.dart';
import '../services/notification_service.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state_view.dart';

class AgendaTasksScreen extends StatefulWidget {
  const AgendaTasksScreen({super.key});

  @override
  State<AgendaTasksScreen> createState() => _AgendaTasksScreenState();
}

class _AgendaTasksScreenState extends State<AgendaTasksScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  DateTime _selectedDate = DateTime(2026, 12, 5);
  String _searchQuery = '';
  String _taskFilter = 'Todas'; // Todas, Pendentes, Concluídas

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  Future<void> _testNativeNotification() async {
    final pending = nexoStore.tasks.where((t) => !t.isDone).toList();
    final defaultTime = nexoStore.notificationPrefs.defaultMorningTime;
    final nextTime = pending.isNotEmpty ? (pending.first.notifyTime ?? '$defaultTime (padrão)') : '$defaultTime (padrão)';
    final body = pending.isNotEmpty ? pending.first.title : 'Todos os compromissos e tarefas estão sincronizados!';

    await NotificationService.showNativeNotification(
      title: 'Nexo • Lembrete ($nextTime)',
      body: body,
    );
  }

  void _showAddBottomSheet() {
    final isAgenda = _tabController.index == 0;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    DateTime pickedDate = _selectedDate;
    TimeOfDay? pickedTime;
    String priority = 'Média';
    String recurrence = 'Nenhuma';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isAgenda ? 'Novo Compromisso na Agenda' : 'Nova Tarefa (To-Do)',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Se nenhum horário for definido, o Nexo notifica automaticamente todo dia às ${nexoStore.notificationPrefs.defaultMorningTime}.',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'O quê (Título)'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    decoration: const InputDecoration(labelText: 'Descrição / Observações (opcional)'),
                  ),
                  const SizedBox(height: 12),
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
                          icon: const Icon(Icons.calendar_today_rounded, size: 17),
                          label: Text(AppFormatters.dayMonth(pickedDate)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final t = await showTimePicker(
                              context: ctx,
                              initialTime: pickedTime ?? const TimeOfDay(hour: 9, minute: 0),
                            );
                            if (t != null) setModalState(() => pickedTime = t);
                          },
                          icon: const Icon(Icons.notifications_active_outlined, size: 17),
                          label: Text(
                            pickedTime == null
                                ? '${nexoStore.notificationPrefs.defaultMorningTime} (padrão)'
                                : '${pickedTime!.hour.toString().padLeft(2, '0')}:${pickedTime!.minute.toString().padLeft(2, '0')}',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (isAgenda)
                    DropdownButtonFormField<String>(
                      initialValue: recurrence,
                      decoration: const InputDecoration(labelText: 'Repetição'),
                      items: ['Nenhuma', 'Diária', 'Semanal', 'Mensal']
                          .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                          .toList(),
                      onChanged: (v) => setModalState(() => recurrence = v ?? 'Nenhuma'),
                    )
                  else
                    DropdownButtonFormField<String>(
                      initialValue: priority,
                      decoration: const InputDecoration(labelText: 'Prioridade'),
                      items: ['Baixa', 'Média', 'Alta']
                          .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                          .toList(),
                      onChanged: (v) => setModalState(() => priority = v ?? 'Média'),
                    ),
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
                          id: 'ev_${DateTime.now().millisecondsSinceEpoch}',
                          title: title,
                          date: pickedDate,
                          time: timeStr,
                          description: descCtrl.text.trim(),
                          recurrence: recurrence,
                        ));
                      } else {
                        nexoStore.addTask(TodoTask(
                          id: 'tk_${DateTime.now().millisecondsSinceEpoch}',
                          title: title,
                          description: descCtrl.text.trim(),
                          priority: priority,
                          dueDate: pickedDate,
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final isWide = MediaQuery.of(context).size.width >= 900;
        final defaultMorning = nexoStore.notificationPrefs.defaultMorningTime;

        final dayEvents = nexoStore.agendaEvents.where((e) {
          final sameDay = e.date.year == _selectedDate.year &&
              e.date.month == _selectedDate.month &&
              e.date.day == _selectedDate.day;
          final matches = _searchQuery.isEmpty ||
              e.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              e.description.toLowerCase().contains(_searchQuery.toLowerCase());
          return sameDay && matches;
        }).toList();

        final filteredTasks = nexoStore.tasks.where((t) {
          if (_taskFilter == 'Pendentes' && t.isDone) return false;
          if (_taskFilter == 'Concluídas' && !t.isDone) return false;
          if (_searchQuery.isNotEmpty && !t.title.toLowerCase().contains(_searchQuery.toLowerCase())) {
            return false;
          }
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Agenda & Tarefas (To-Do)'),
            actions: [
              TextButton.icon(
                onPressed: _testNativeNotification,
                icon: const Icon(Icons.notifications_active_rounded, size: 18),
                label: const Text('Disparar Alerta Nativo'),
              ),
              const SizedBox(width: 8),
            ],
            bottom: TabBar(
              controller: _tabController,
              labelColor: AppColors.primary,
              indicatorColor: AppColors.primary,
              tabs: [
                Tab(text: 'Agenda (${nexoStore.agendaEvents.length})'),
                Tab(text: 'Tarefas (${nexoStore.tasks.where((t) => !t.isDone).length} pendentes)'),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            onPressed: _showAddBottomSheet,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Adicionar'),
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1060),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Pesquisar compromissos ou tarefas...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                      onChanged: (v) => setState(() => _searchQuery = v),
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        // TAB 0: AGENDA (Side-by-side Calendar + Day Events on Wide screens)
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: isWide
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 360,
                                      child: Card(
                                        child: CalendarDatePicker(
                                          initialDate: _selectedDate,
                                          firstDate: DateTime(2024),
                                          lastDate: DateTime(2030),
                                          onDateChanged: (d) => setState(() => _selectedDate = d),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(child: _buildDayEventsPanel(dayEvents, defaultMorning)),
                                  ],
                                )
                              : ListView(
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
                                    _buildDayEventsPanel(dayEvents, defaultMorning, shrinkWrap: true),
                                  ],
                                ),
                        ),

                        // TAB 1: TAREFAS (TO-DO)
                        Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                              child: Row(
                                children: ['Todas', 'Pendentes', 'Concluídas'].map((f) {
                                  final selected = _taskFilter == f;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(f),
                                      selected: selected,
                                      onSelected: (_) => setState(() => _taskFilter = f),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                            Expanded(
                              child: filteredTasks.isEmpty
                                  ? EmptyStateView(
                                      icon: Icons.checklist_rounded,
                                      title: 'Nenhuma tarefa neste filtro',
                                      subtitle:
                                          'Adicione tarefas com horário específico ou lembrete automático às $defaultMorning.',
                                      actionLabel: 'Nova Tarefa',
                                      onAction: _showAddBottomSheet,
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 80),
                                      itemCount: filteredTasks.length,
                                      itemBuilder: (context, idx) {
                                        final task = filteredTasks[idx];
                                        final priColor = switch (task.priority) {
                                          'Alta' => AppColors.expense,
                                          'Baixa' => AppColors.info,
                                          _ => AppColors.warning,
                                        };
                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 10),
                                          child: Card(
                                            child: ListTile(
                                              leading: Checkbox(
                                                activeColor: AppColors.primary,
                                                value: task.isDone,
                                                onChanged: (v) => nexoStore.toggleTask(task.id, v ?? false),
                                              ),
                                              title: Text(
                                                task.title,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  decoration: task.isDone ? TextDecoration.lineThrough : null,
                                                ),
                                              ),
                                              subtitle: Text(
                                                '${task.dueDate != null ? 'Prazo: ${AppFormatters.shortDate(task.dueDate!)} • ' : ''}'
                                                'Notificação: ${task.notifyTime ?? '$defaultMorning (diário padrão)'}'
                                                '${task.description.isNotEmpty ? '\n${task.description}' : ''}',
                                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                              ),
                                              trailing: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                    decoration: BoxDecoration(
                                                      color: priColor.withValues(alpha: 0.14),
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                    child: Text(
                                                      task.priority,
                                                      style: TextStyle(color: priColor, fontSize: 11.5, fontWeight: FontWeight.w700),
                                                    ),
                                                  ),
                                                  IconButton(
                                                    icon: const Icon(Icons.delete_outline_rounded, size: 19),
                                                    onPressed: () => nexoStore.deleteTask(task.id),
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

  Widget _buildDayEventsPanel(List<AgendaEvent> dayEvents, String defaultMorning, {bool shrinkWrap = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
      children: [
        Text(
          'Compromissos em ${AppFormatters.shortDate(_selectedDate)}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        if (dayEvents.isEmpty)
          Card(
            child: EmptyStateView(
              icon: Icons.event_available_rounded,
              title: 'Dia livre na agenda',
              subtitle: 'Nenhum compromisso registrado para ${AppFormatters.dayMonth(_selectedDate)}.',
              actionLabel: 'Agendar Compromisso',
              onAction: _showAddBottomSheet,
            ),
          )
        else
          ...(dayEvents.map((ev) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.surfaceSoft,
                      child: Icon(Icons.event_rounded, color: AppColors.primary),
                    ),
                    title: Text(ev.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      'Horário/Alerta: ${ev.time ?? '$defaultMorning (padrão)'} • Repetição: ${ev.recurrence}'
                      '${ev.description.isNotEmpty ? '\n${ev.description}' : ''}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => nexoStore.deleteEvent(ev.id),
                    ),
                  ),
                ),
              ))),
      ],
    );
  }
}
