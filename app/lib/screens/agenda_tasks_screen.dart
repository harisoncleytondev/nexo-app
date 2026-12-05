import 'package:flutter/material.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/hold_action_menu.dart';
import '../widgets/markdown_widgets.dart';

class AgendaTasksScreen extends StatefulWidget {
  const AgendaTasksScreen({super.key});

  @override
  State<AgendaTasksScreen> createState() => _AgendaTasksScreenState();
}

class _AgendaTasksScreenState extends State<AgendaTasksScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  String _searchQuery = '';
  bool _showSearch = false;
  String _taskFilter = 'Todas';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void _showDetailSheet({AgendaEvent? event, TodoTask? task}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _AgendaItemDetailScreen(
          eventId: event?.id,
          taskId: task?.id,
          onEditEvent: (ev) => _showAddOrEditSheet(existingEvent: ev),
          onEditTask: (t) => _showAddOrEditSheet(existingTask: t),
        ),
      ),
    );
  }

  void _showAddOrEditSheet({AgendaEvent? existingEvent, TodoTask? existingTask}) {
    final isAgenda = existingEvent != null || (existingTask == null && _tabController.index == 0);
    final titleCtrl = TextEditingController(text: existingEvent?.title ?? existingTask?.title ?? '');
    final descCtrl = TextEditingController(text: existingEvent?.description ?? existingTask?.description ?? '');
    DateTime pickedDate = existingEvent?.date ?? existingTask?.dueDate ?? _selectedDate;

    final existingTimeStr = existingEvent?.time ?? existingTask?.notifyTime;
    TimeOfDay? pickedTime;
    if (existingTimeStr != null && existingTimeStr.contains(':')) {
      final parts = existingTimeStr.split(':');
      pickedTime = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    }

    String priority = existingTask?.priority ?? 'Média';
    String recurrence = existingEvent?.recurrence ??
        ((existingTask?.customSchedule.isNotEmpty ?? false) ? 'Personalizada' : 'Nenhuma');
    final List<CustomScheduleSlot> customSlots = List.of(
      existingEvent?.customSchedule ?? existingTask?.customSchedule ?? [],
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(28, 28, 28, MediaQuery.of(ctx).viewInsets.bottom + 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isAgenda
                        ? (existingEvent != null ? 'Editar compromisso' : 'Novo compromisso')
                        : (existingTask != null ? 'Editar tarefa' : 'Nova tarefa'),
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Título'),
                  ),
                  const SizedBox(height: 14),
                  NexoMarkdownEditor(controller: descCtrl),
                  const SizedBox(height: 14),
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
                          icon: const Icon(Icons.calendar_today_rounded, size: 16),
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
                          icon: const Icon(Icons.notifications_none_rounded, size: 17),
                          label: Text(
                            pickedTime == null
                                ? '${nexoStore.notificationPrefs.defaultMorningTime} (auto)'
                                : '${pickedTime!.hour.toString().padLeft(2, '0')}:${pickedTime!.minute.toString().padLeft(2, '0')}',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: recurrence,
                    decoration: const InputDecoration(labelText: 'Repetição / Agenda de alertas'),
                    items: ['Nenhuma', 'Diária', 'Semanal', 'Mensal', 'Personalizada']
                        .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: (v) => setModalState(() => recurrence = v ?? 'Nenhuma'),
                  ),
                  if (recurrence == 'Personalizada') ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Dias e horários personalizados:',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final d = await showDatePicker(
                              context: ctx,
                              initialDate: pickedDate,
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2030),
                            );
                            if (d == null || !ctx.mounted) return;
                            final t = await showTimePicker(
                              context: ctx,
                              initialTime: pickedTime ?? const TimeOfDay(hour: 9, minute: 0),
                            );
                            if (t == null) return;
                            final hhmm =
                                '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                            setModalState(() {
                              customSlots.add(CustomScheduleSlot(date: _isoDate(d), time: hhmm));
                            });
                          },
                          icon: const Icon(Icons.add_alarm_rounded, size: 17),
                          label: const Text('Adicionar dia e hora'),
                        ),
                      ],
                    ),
                    if (customSlots.isEmpty)
                      const Text(
                        'Adicione os dias e horários desejados (ex: hoje 18:00, amanhã 09:00).',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: customSlots.asMap().entries.map((entry) {
                          final i = entry.key;
                          final s = entry.value;
                          final parsed = DateTime.tryParse(s.date);
                          final label = parsed != null ? AppFormatters.dayMonth(parsed) : s.date;
                          return InputChip(
                            label: Text('$label às ${s.time}', style: const TextStyle(fontSize: 12.5)),
                            onDeleted: () => setModalState(() => customSlots.removeAt(i)),
                          );
                        }).toList(),
                      ),
                  ],
                  if (!isAgenda) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: priority,
                      decoration: const InputDecoration(labelText: 'Prioridade'),
                      items: ['Baixa', 'Média', 'Alta']
                          .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                          .toList(),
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

                      final slotsToSave = recurrence == 'Personalizada' ? customSlots : <CustomScheduleSlot>[];

                      if (isAgenda) {
                        final ev = AgendaEvent(
                          id: existingEvent?.id ?? 'ev_${DateTime.now().millisecondsSinceEpoch}',
                          title: title,
                          date: pickedDate,
                          time: timeStr,
                          description: descCtrl.text.trim(),
                          recurrence: recurrence,
                          customSchedule: slotsToSave,
                        );
                        if (existingEvent != null) {
                          nexoStore.updateEvent(ev);
                        } else {
                          nexoStore.addEvent(ev);
                        }
                      } else {
                        final tk = TodoTask(
                          id: existingTask?.id ?? 'tk_${DateTime.now().millisecondsSinceEpoch}',
                          title: title,
                          description: descCtrl.text.trim(),
                          priority: priority,
                          dueDate: pickedDate,
                          notifyTime: timeStr,
                          isDone: existingTask?.isDone ?? false,
                          customSchedule: slotsToSave,
                        );
                        if (existingTask != null) {
                          nexoStore.updateTask(tk);
                        } else {
                          nexoStore.addTask(tk);
                        }
                      }
                      Navigator.pop(ctx);
                    },
                    child: Text((existingEvent != null || existingTask != null) ? 'Salvar alterações' : 'Salvar'),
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
        final isWide = MediaQuery.of(context).size.width >= 880;
        final defaultMorning = nexoStore.notificationPrefs.defaultMorningTime;
        final selectedIso = _isoDate(_selectedDate);

        final dayEvents = nexoStore.agendaEvents.where((e) {
          final sameDay = (e.date.year == _selectedDate.year &&
                  e.date.month == _selectedDate.month &&
                  e.date.day == _selectedDate.day) ||
              e.customSchedule.any((s) => s.date == selectedIso);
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
            title: _showSearch
                ? TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Buscar na agenda ou tarefas...',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  )
                : const Text('Agenda & Tarefas'),
            actions: [
              IconButton(
                tooltip: _showSearch ? 'Fechar busca' : 'Buscar',
                icon: Icon(_showSearch ? Icons.close_rounded : Icons.search_rounded),
                onPressed: () {
                  setState(() {
                    _showSearch = !_showSearch;
                    if (!_showSearch) _searchQuery = '';
                  });
                },
              ),
              if (isWide)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ElevatedButton.icon(
                    onPressed: () => _showAddOrEditSheet(),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Adicionar'),
                  ),
                ),
              const SizedBox(width: 20),
            ],
            bottom: TabBar(
              controller: _tabController,
              labelColor: AppColors.primary,
              indicatorColor: AppColors.primary,
              dividerColor: Theme.of(context).dividerColor,
              tabs: const [
                Tab(text: 'Agenda'),
                Tab(text: 'Tarefas'),
              ],
            ),
          ),
          floatingActionButton: isWide
              ? null
              : FloatingActionButton(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  onPressed: () => _showAddOrEditSheet(),
                  child: const Icon(Icons.add_rounded),
                ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1020),
              child: TabBarView(
                controller: _tabController,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(isWide ? 28 : 20, 20, isWide ? 28 : 20, 32),
                    child: isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 350,
                                child: Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: CalendarDatePicker(
                                      initialDate: _selectedDate,
                                      firstDate: DateTime(2024),
                                      lastDate: DateTime(2030),
                                      onDateChanged: (d) => setState(() => _selectedDate = d),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 28),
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
                              const SizedBox(height: 24),
                              _buildDayEventsPanel(dayEvents, defaultMorning, shrinkWrap: true),
                            ],
                          ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(isWide ? 28 : 20, 16, isWide ? 28 : 20, 8),
                        child: Wrap(
                          spacing: 8,
                          children: ['Todas', 'Pendentes', 'Concluídas'].map((f) {
                            final selected = _taskFilter == f;
                            final isDark = Theme.of(context).brightness == Brightness.dark;
                            return GestureDetector(
                              onTap: () => setState(() => _taskFilter = f),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.primary
                                      : (isDark ? AppColors.surfaceSoftDark : AppColors.surfaceSoft),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Text(
                                  f,
                                  style: TextStyle(
                                    color: selected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimary),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      Expanded(
                        child: filteredTasks.isEmpty
                            ? EmptyStateView(
                                icon: Icons.checklist_rounded,
                                title: 'Nenhuma tarefa encontrada',
                                subtitle: 'Crie tarefas com horário específico, repetição personalizada ou lembrete às $defaultMorning.',
                                actionLabel: 'Nova tarefa',
                                onAction: () => _showAddOrEditSheet(),
                              )
                            : ListView(
                                padding: EdgeInsets.fromLTRB(isWide ? 28 : 20, 10, isWide ? 28 : 20, 48),
                                children: [
                                  Card(
                                    child: Column(
                                      children: filteredTasks.asMap().entries.map((entry) {
                                        final idx = entry.key;
                                        final task = entry.value;
                                        final isLast = idx == filteredTasks.length - 1;
                                        final priColor = switch (task.priority) {
                                          'Alta' => AppColors.expense,
                                          'Baixa' => AppColors.info,
                                          _ => AppColors.warning,
                                        };
                                        final schedSummary = task.customSchedule.isNotEmpty
                                            ? '${task.customSchedule.length} horários personalizados'
                                            : 'Alerta às ${task.notifyTime ?? defaultMorning}';

                                        return Column(
                                          children: [
                                            HoldActionMenu(
                                              title: task.title,
                                              onTap: () => _showDetailSheet(task: task),
                                              onEdit: () => _showAddOrEditSheet(existingTask: task),
                                              onDelete: () => nexoStore.deleteTask(task.id),
                                              child: Padding(
                                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                                child: Row(
                                                  children: [
                                                    Checkbox(
                                                      activeColor: AppColors.primary,
                                                      value: task.isDone,
                                                      onChanged: (v) => nexoStore.toggleTask(task.id, v ?? false),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          Text(
                                                            task.title,
                                                            style: TextStyle(
                                                              fontWeight: FontWeight.w600,
                                                              fontSize: 15,
                                                              decoration: task.isDone ? TextDecoration.lineThrough : null,
                                                            ),
                                                          ),
                                                          const SizedBox(height: 3),
                                                          Text(
                                                            '$schedSummary${task.description.isNotEmpty ? '  •  Toque para ver detalhes' : ''}',
                                                            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                      decoration: BoxDecoration(
                                                        color: priColor.withValues(alpha: 0.12),
                                                        borderRadius: BorderRadius.circular(12),
                                                      ),
                                                      child: Text(
                                                        task.priority,
                                                        style: TextStyle(color: priColor, fontSize: 12, fontWeight: FontWeight.w700),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            if (!isLast) Divider(height: 1, indent: 60, color: Theme.of(context).dividerColor),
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
          AppFormatters.shortDate(_selectedDate),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),
        if (dayEvents.isEmpty)
          Card(
            child: EmptyStateView(
              icon: Icons.event_available_rounded,
              title: 'Dia livre',
              subtitle: 'Nenhum compromisso agendado para esta data.',
              actionLabel: 'Agendar compromisso',
              onAction: () => _showAddOrEditSheet(),
            ),
          )
        else
          Card(
            child: Column(
              children: dayEvents.asMap().entries.map((entry) {
                final idx = entry.key;
                final ev = entry.value;
                final isLast = idx == dayEvents.length - 1;
                final timeLabel = ev.customSchedule.isNotEmpty
                    ? '${ev.customSchedule.length} horários personalizados'
                    : (ev.time ?? '$defaultMorning (auto)');

                return Column(
                  children: [
                    HoldActionMenu(
                      title: ev.title,
                      onTap: () => _showDetailSheet(event: ev),
                      onEdit: () => _showAddOrEditSheet(existingEvent: ev),
                      onDelete: () => nexoStore.deleteEvent(ev.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(color: AppColors.surfaceSoft, shape: BoxShape.circle),
                              child: const Icon(Icons.event_rounded, color: AppColors.primary, size: 19),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(ev.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                                  const SizedBox(height: 3),
                                  Text(
                                    '$timeLabel${ev.description.isNotEmpty ? '  •  Toque para ver detalhes' : ''}',
                                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary, size: 18),
                          ],
                        ),
                      ),
                    ),
                    if (!isLast) Divider(height: 1, indent: 76, color: Theme.of(context).dividerColor),
                  ],
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}

class _AgendaItemDetailScreen extends StatelessWidget {
  final String? eventId;
  final String? taskId;
  final void Function(AgendaEvent event) onEditEvent;
  final void Function(TodoTask task) onEditTask;

  const _AgendaItemDetailScreen({
    this.eventId,
    this.taskId,
    required this.onEditEvent,
    required this.onEditTask,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final AgendaEvent? event = eventId == null
            ? null
            : nexoStore.agendaEvents.cast<AgendaEvent?>().firstWhere(
                  (e) => e?.id == eventId,
                  orElse: () => null,
                );
        final TodoTask? task = taskId == null
            ? null
            : nexoStore.tasks.cast<TodoTask?>().firstWhere(
                  (t) => t?.id == taskId,
                  orElse: () => null,
                );

        if (event == null && task == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detalhes')),
            body: const Center(child: Text('Item não encontrado ou removido.')),
          );
        }

        final isEvent = event != null;
        final title = event?.title ?? task!.title;
        final description = event?.description ?? task!.description;
        final defaultMorning = nexoStore.notificationPrefs.defaultMorningTime;
        final customSlots = event?.customSchedule ?? task!.customSchedule;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final softBg = isDark ? AppColors.surfaceSoftDark : AppColors.surfaceSoft;

        return Scaffold(
          appBar: AppBar(
            title: Text(isEvent ? 'Compromisso' : 'Tarefa'),
            actions: [
              if (task != null)
                IconButton(
                  tooltip: task.isDone ? 'Reabrir tarefa' : 'Concluir tarefa',
                  icon: Icon(
                    task.isDone ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded,
                    color: task.isDone ? AppColors.income : null,
                  ),
                  onPressed: () => nexoStore.toggleTask(task.id, !task.isDone),
                ),
              IconButton(
                tooltip: 'Editar',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () {
                  if (event != null) {
                    onEditEvent(event);
                  } else if (task != null) {
                    onEditTask(task);
                  }
                },
              ),
              IconButton(
                tooltip: 'Excluir',
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.expense),
                onPressed: () async {
                  if (event != null) {
                    await nexoStore.deleteEvent(event.id);
                  } else if (task != null) {
                    await nexoStore.deleteTask(task.id);
                  }
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ],
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              decoration: (task?.isDone ?? false) ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (event != null) ...[
                                _DetailBadge(
                                  icon: Icons.calendar_today_rounded,
                                  label: AppFormatters.shortDate(event.date),
                                  background: softBg,
                                ),
                                _DetailBadge(
                                  icon: Icons.access_time_rounded,
                                  label: event.time ?? '$defaultMorning (auto)',
                                  background: softBg,
                                ),
                                _DetailBadge(
                                  icon: Icons.repeat_rounded,
                                  label: 'Repetição: ${event.recurrence}',
                                  background: softBg,
                                ),
                              ],
                              if (task != null) ...[
                                _DetailBadge(
                                  icon: Icons.flag_outlined,
                                  label: 'Prioridade ${task.priority}',
                                  background: softBg,
                                ),
                                _DetailBadge(
                                  icon: Icons.notifications_none_rounded,
                                  label: task.notifyTime ?? '$defaultMorning (auto)',
                                  background: softBg,
                                ),
                                if (task.dueDate != null)
                                  _DetailBadge(
                                    icon: Icons.event_outlined,
                                    label: 'Prazo: ${AppFormatters.shortDate(task.dueDate!)}',
                                    background: softBg,
                                  ),
                                _DetailBadge(
                                  icon: task.isDone ? Icons.check_circle_rounded : Icons.pending_outlined,
                                  label: task.isDone ? 'Concluída' : 'Pendente',
                                  background: softBg,
                                ),
                              ],
                            ],
                          ),
                          if (customSlots.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            const Text(
                              'Alertas personalizados',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: customSlots.map((slot) {
                                final parsed = DateTime.tryParse(slot.date);
                                final dLabel = parsed != null ? AppFormatters.dayMonth(parsed) : slot.date;
                                return Chip(
                                  avatar: const Icon(
                                    Icons.notifications_active_outlined,
                                    size: 16,
                                    color: AppColors.primary,
                                  ),
                                  label: Text('$dLabel às ${slot.time}', style: const TextStyle(fontSize: 13)),
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Descrição',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (description.trim().isEmpty)
                            const Text(
                              'Nenhuma descrição informada.',
                              style: TextStyle(color: AppColors.textSecondary, fontStyle: FontStyle.italic),
                            )
                          else
                            NexoMarkdownView(data: description),
                        ],
                      ),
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

class _DetailBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;

  const _DetailBadge({
    required this.icon,
    required this.label,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
