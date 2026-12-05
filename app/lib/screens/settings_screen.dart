import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/report_export_service.dart';
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'welcome_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  void _openProfileSheet() {
    final nameCtrl = TextEditingController(text: nexoStore.user.name);
    final emailCtrl = TextEditingController(text: nexoStore.user.email);
    final goalCtrl = TextEditingController(
      text: (nexoStore.user.monthlyIncomeGoalCents / 100.0).toStringAsFixed(2).replaceAll('.', ','),
    );
    bool allowFeedback = nexoStore.user.allowAssistantTrainingFeedback;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: EdgeInsets.fromLTRB(28, 28, 28, MediaQuery.of(ctx).viewInsets.bottom + 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Perfil', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 18),
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nome')),
                  const SizedBox(height: 12),
                  TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'E-mail')),
                  const SizedBox(height: 12),
                  TextField(
                    controller: goalCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Renda mensal estimada (R\$)'),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Permitir aprendizado com correções da IA'),
                    value: allowFeedback,
                    onChanged: (v) => setModalState(() => allowFeedback = v),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      final name = nameCtrl.text.trim();
                      final email = emailCtrl.text.trim();
                      if (name.isEmpty || email.isEmpty) return;
                      nexoStore.updateProfile(
                        name: name,
                        email: email,
                        goalCents: AppFormatters.parseToCents(goalCtrl.text),
                        allowFeedback: allowFeedback,
                      );
                      Navigator.pop(ctx);
                    },
                    child: const Text('Salvar alterações'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openCategoriesSheet() {
    final catCtrl = TextEditingController();
    bool isIncomeCat = false;
    int selectedColor = 0xFF6D38E8;
    const palette = [
      0xFF6D38E8,
      0xFF0EA5E9,
      0xFF10B981,
      0xFFEF4444,
      0xFFF59E0B,
      0xFFEC4899,
      0xFF14B8A6,
      0xFF6366F1,
      0xFF64748B,
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520, maxHeight: 620),
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 22, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: ListenableBuilder(
                listenable: nexoStore,
                builder: (context, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Categorias personalizadas',
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: catCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nome da categoria',
                        hintText: 'Ex: Mercado, Investimentos...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Despesa'), icon: Icon(Icons.arrow_downward_rounded, size: 16)),
                        ButtonSegment(value: true, label: Text('Receita'), icon: Icon(Icons.arrow_upward_rounded, size: 16)),
                      ],
                      selected: {isIncomeCat},
                      onSelectionChanged: (s) => setModalState(() => isIncomeCat = s.first),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: palette.map((c) {
                        final active = c == selectedColor;
                        return GestureDetector(
                          onTap: () => setModalState(() => selectedColor = c),
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: Color(c),
                              shape: BoxShape.circle,
                              border: active ? Border.all(color: Theme.of(ctx).colorScheme.onSurface, width: 2.5) : null,
                            ),
                            child: active ? const Icon(Icons.check, size: 15, color: Colors.white) : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final name = catCtrl.text.trim();
                        if (name.isEmpty) return;
                        await nexoStore.addCategory(CategoryItem(
                          id: 'cat_${DateTime.now().millisecondsSinceEpoch}',
                          name: name,
                          isIncome: isIncomeCat,
                          colorValue: selectedColor,
                        ));
                        catCtrl.clear();
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Adicionar categoria'),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Categorias cadastradas',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: nexoStore.categories.length,
                        separatorBuilder: (_, __) => Divider(height: 1, color: Theme.of(ctx).dividerColor),
                        itemBuilder: (_, idx) {
                          final cat = nexoStore.categories[idx];
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 10,
                              backgroundColor: Color(cat.colorValue),
                            ),
                            title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                            subtitle: Text(
                              cat.isIncome ? 'Receita' : 'Despesa',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                            trailing: IconButton(
                              tooltip: 'Excluir categoria',
                              icon: const Icon(Icons.delete_outline_rounded, size: 19, color: AppColors.expense),
                              onPressed: () => nexoStore.deleteCategory(cat.id),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openNotificationsSheet() {
    final current = nexoStore.notificationPrefs;
    bool enabled = current.enabled;
    String morningTime = current.defaultMorningTime;
    int daysBefore = current.daysBeforeDue;
    bool notifyDue = current.notifyOnDueDate;
    bool notifyOverdue = current.notifyOverdue;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: EdgeInsets.fromLTRB(28, 28, 28, MediaQuery.of(ctx).viewInsets.bottom + 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Notificações', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Notificações nativas com som'),
                    value: enabled,
                    onChanged: (v) => setModalState(() => enabled = v),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Horário padrão (itens sem hora)'),
                    trailing: TextButton(
                      onPressed: () async {
                        final parts = morningTime.split(':');
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
                        );
                        if (picked != null) {
                          setModalState(() {
                            morningTime = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                          });
                        }
                      },
                      child: Text(morningTime, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                  ),
                  DropdownButtonFormField<int>(
                    initialValue: daysBefore,
                    decoration: const InputDecoration(labelText: 'Antecedência de vencimentos'),
                    items: [1, 2, 3, 5, 7]
                        .map((d) => DropdownMenuItem(value: d, child: Text('$d dias antes')))
                        .toList(),
                    onChanged: (v) => setModalState(() => daysBefore = v ?? 3),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Avisar no dia do vencimento'),
                    value: notifyDue,
                    onChanged: (v) => setModalState(() => notifyDue = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Avisar contas atrasadas'),
                    value: notifyOverdue,
                    onChanged: (v) => setModalState(() => notifyOverdue = v),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      nexoStore.updateNotificationPreferences(NotificationPreferences(
                        enabled: enabled,
                        defaultMorningTime: morningTime,
                        daysBeforeDue: daysBefore,
                        notifyOnDueDate: notifyDue,
                        notifyOverdue: notifyOverdue,
                      ));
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

  void _openThemeDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tema'),
        content: RadioGroup<ThemeMode>(
          groupValue: nexoStore.themeMode,
          onChanged: (val) {
            if (val != null) {
              nexoStore.setThemeMode(val);
              Navigator.pop(ctx);
            }
          },
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<ThemeMode>(value: ThemeMode.light, title: Text('Claro')),
              RadioListTile<ThemeMode>(value: ThemeMode.dark, title: Text('Escuro')),
              RadioListTile<ThemeMode>(value: ThemeMode.system, title: Text('Automático (sistema)')),
            ],
          ),
        ),
      ),
    );
  }

  void _openExportSheet() {
    final allMonths = List.generate(12, (i) => (year: 2026, month: i + 1));
    final byCat = nexoStore.categoryExpensesForPeriod(allMonths);
    final totalInc = allMonths.fold(0, (s, ym) => s + nexoStore.incomeForMonthCents(ym.year, ym.month)) / 100.0;
    final totalExp = allMonths.fold(0, (s, ym) => s + nexoStore.consumptionExpenseForMonthCents(ym.year, ym.month)) / 100.0;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Exportar dados', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final p = await ReportExportService.exportCsv(
                      periodLabel: 'Consolidado 2026',
                      transactions: nexoStore.transactions,
                      categoryBreakdown: byCat,
                      totalIncome: totalInc,
                      totalExpense: totalExp,
                    );
                    _notifySavedFile(p);
                  },
                  icon: const Icon(Icons.table_rows_outlined, size: 18),
                  label: const Text('Exportar CSV'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final p = await ReportExportService.exportXlsx(
                      periodLabel: 'Consolidado 2026',
                      transactions: nexoStore.transactions,
                      categoryBreakdown: byCat,
                      totalIncome: totalInc,
                      totalExpense: totalExp,
                    );
                    _notifySavedFile(p);
                  },
                  icon: const Icon(Icons.grid_on_rounded, size: 18),
                  label: const Text('Exportar Excel (.xlsx)'),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final p = await ReportExportService.exportPdf(
                      periodLabel: 'Consolidado 2026',
                      transactions: nexoStore.transactions,
                      categoryBreakdown: byCat,
                      totalIncome: totalInc,
                      totalExpense: totalExp,
                    );
                    _notifySavedFile(p);
                  },
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                  label: const Text('Exportar PDF'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _notifySavedFile(String? path) {
    if (!mounted || path == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: const Text('Arquivo salvo com sucesso'),
        action: (!kIsWeb && Platform.isWindows)
            ? SnackBarAction(
                label: 'Abrir pasta',
                onPressed: () => ReportExportService.revealFileInExplorer(path),
              )
            : null,
      ),
    );
  }

  void _openPrivacyDialog() {
    final jsonBackup = nexoStore.exportBackupJson();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Privacidade e Backup'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: const Text(
            'Você pode copiar um resumo estruturado em JSON para backup ou limpar todos os registros locais (LGPD).',
            style: TextStyle(height: 1.45),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: jsonBackup));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Backup JSON copiado!')),
              );
            },
            child: const Text('Copiar backup'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.expense),
            onPressed: () {
              nexoStore.clearAllRecords();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Registros limpos com sucesso.')),
              );
            },
            child: const Text('Zerar dados'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
        ],
      ),
    );
  }

  void _openAboutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sobre o Nexo'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: const Text(
            'Versão 1.0.0\n\nGestão financeira pessoal, cartões, agenda e assistente em linguagem natural para Android e Windows.',
            style: TextStyle(height: 1.45),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: nexoStore,
      builder: (context, _) {
        final themeLabel = switch (nexoStore.themeMode) {
          ThemeMode.light => 'Claro',
          ThemeMode.dark => 'Escuro',
          ThemeMode.system => 'Automático',
        };

        return Scaffold(
          appBar: AppBar(
            title: const Text('Configurações'),
            actions: [
              IconButton(
                tooltip: 'Sincronizar dados',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () async {
                  await nexoStore.refreshSessionAndData();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Preferências e dados sincronizados.')),
                  );
                },
              ),
            ],
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 48),
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 10),
                    child: Text('Preferências', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                  ),
                  Card(
                    child: Column(
                      children: [
                        _GroupedRow(
                          icon: Icons.person_outline_rounded,
                          title: 'Perfil',
                          trailingText: nexoStore.user.name.split(' ').first,
                          onTap: _openProfileSheet,
                        ),
                        Divider(height: 1, indent: 56, color: Theme.of(context).dividerColor),
                        _GroupedRow(
                          icon: Icons.local_offer_outlined,
                          title: 'Categorias',
                          trailingText: '${nexoStore.categories.length} ativas',
                          onTap: _openCategoriesSheet,
                        ),
                        Divider(height: 1, indent: 56, color: Theme.of(context).dividerColor),
                        _GroupedRow(
                          icon: Icons.notifications_none_rounded,
                          title: 'Notificações',
                          trailingText: nexoStore.notificationPrefs.enabled
                              ? nexoStore.notificationPrefs.defaultMorningTime
                              : 'Desativadas',
                          onTap: _openNotificationsSheet,
                        ),
                        Divider(height: 1, indent: 56, color: Theme.of(context).dividerColor),
                        _GroupedRow(
                          icon: Icons.contrast_rounded,
                          title: 'Tema',
                          trailingText: themeLabel,
                          onTap: _openThemeDialog,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 10),
                    child: Text('Dados e sistema', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                  ),
                  Card(
                    child: Column(
                      children: [
                        _GroupedRow(
                          icon: Icons.download_rounded,
                          title: 'Exportar dados',
                          trailingText: 'CSV, XLSX, PDF',
                          onTap: _openExportSheet,
                        ),
                        Divider(height: 1, indent: 56, color: Theme.of(context).dividerColor),
                        _GroupedRow(
                          icon: Icons.shield_outlined,
                          title: 'Privacidade e backup',
                          onTap: _openPrivacyDialog,
                        ),
                        Divider(height: 1, indent: 56, color: Theme.of(context).dividerColor),
                        _GroupedRow(
                          icon: Icons.help_outline_rounded,
                          title: 'Sobre o app',
                          trailingText: 'v1.0',
                          onTap: _openAboutDialog,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.expense,
                      side: BorderSide(color: AppColors.expense.withValues(alpha: 0.4), width: 1.2),
                    ),
                    onPressed: () {
                      nexoStore.logout();
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                        (_) => false,
                      );
                    },
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Sair da conta'),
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

class _GroupedRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailingText;
  final VoidCallback onTap;

  const _GroupedRow({
    required this.icon,
    required this.title,
    this.trailingText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Icon(icon, size: 22, color: AppColors.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            if (trailingText != null) ...[
              Text(trailingText!, style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary)),
              const SizedBox(width: 6),
            ],
            const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
