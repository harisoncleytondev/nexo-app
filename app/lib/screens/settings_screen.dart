import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/notification_service.dart';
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
            constraints: const BoxConstraints(maxWidth: 500),
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Perfil do Usuário', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nome completo')),
                  const SizedBox(height: 12),
                  TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'E-mail')),
                  const SizedBox(height: 12),
                  TextField(
                    controller: goalCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Renda mensal de referência (R\$)'),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Permitir aprendizado com correções da IA (LGPD)', style: TextStyle(fontSize: 13.5)),
                    subtitle: const Text('Armazena correções autorizadas para retreino local do modelo.', style: TextStyle(fontSize: 12)),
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
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Perfil atualizado com sucesso!')),
                      );
                    },
                    child: const Text('Salvar Perfil'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openCategoriesAndAccountsSheet() {
    final catCtrl = TextEditingController();
    bool isIncomeCat = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Contas & Categorias Personalizadas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  const Text('Contas cadastradas:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  const SizedBox(height: 6),
                  ...nexoStore.accounts.map((acc) => SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text('${acc.name} (${acc.type})'),
                        subtitle: Text('Saldo atual: ${AppFormatters.currencyFromCents(nexoStore.accountBalanceCents(acc.id))}'),
                        value: acc.isActive,
                        onChanged: (v) {
                          nexoStore.toggleAccountActive(acc.id, v);
                          setModalState(() {});
                        },
                      )),
                  const Divider(height: 24),
                  const Text('Criar nova categoria personalizada:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: catCtrl,
                          decoration: const InputDecoration(labelText: 'Nome da categoria'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      DropdownButton<bool>(
                        value: isIncomeCat,
                        items: const [
                          DropdownMenuItem(value: false, child: Text('Despesa')),
                          DropdownMenuItem(value: true, child: Text('Receita')),
                        ],
                        onChanged: (v) => setModalState(() => isIncomeCat = v ?? false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      final name = catCtrl.text.trim();
                      if (name.isEmpty) return;
                      nexoStore.addCategory(CategoryItem(
                        id: 'cat_${DateTime.now().millisecondsSinceEpoch}',
                        name: name,
                        isIncome: isIncomeCat,
                        colorValue: 0xFF6D38E8,
                      ));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Categoria "$name" adicionada!')),
                      );
                    },
                    child: const Text('Adicionar Categoria'),
                  ),
                ],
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
            constraints: const BoxConstraints(maxWidth: 500),
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Preferências de Notificação', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Ativar notificações nativas do sistema'),
                    value: enabled,
                    onChanged: (v) => setModalState(() => enabled = v),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Horário padrão para itens sem hora fixa'),
                    subtitle: Text('Regra automática matinal: $morningTime'),
                    trailing: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(96, 38), maximumSize: const Size(110, 38)),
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
                      child: Text(morningTime),
                    ),
                  ),
                  DropdownButtonFormField<int>(
                    initialValue: daysBefore,
                    decoration: const InputDecoration(labelText: 'Avisar antes do vencimento'),
                    items: [1, 2, 3, 5, 7]
                        .map((d) => DropdownMenuItem(value: d, child: Text('$d dias antes')))
                        .toList(),
                    onChanged: (v) => setModalState(() => daysBefore = v ?? 3),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Notificar no dia do vencimento'),
                    value: notifyDue,
                    onChanged: (v) => setModalState(() => notifyDue = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Alertar obrigações atrasadas'),
                    value: notifyOverdue,
                    onChanged: (v) => setModalState(() => notifyOverdue = v),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            NotificationService.showNativeNotification(
                              title: 'Teste Nexo ($morningTime)',
                              body: 'Notificações nativas com som configuradas e operacionais!',
                            );
                          },
                          child: const Text('Testar Som/Toast'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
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
                      ),
                    ],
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
        title: const Text('Tema da Interface'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioGroup<ThemeMode>(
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
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.light,
                    title: Text('Claro (Padrão Nexo)'),
                  ),
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.dark,
                    title: Text('Escuro (Noturno)'),
                  ),
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.system,
                    title: Text('Seguir o sistema operacional'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openExportDialog() async {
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
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Exportar Dados Completos (2026)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Text(
                  'Escolha o formato desejado. O arquivo será gravado diretamente na sua pasta Downloads.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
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
                  icon: const Icon(Icons.table_rows_outlined),
                  label: const Text('Exportar CSV (Interoperável)'),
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
                  icon: const Icon(Icons.grid_on_rounded),
                  label: const Text('Exportar Planilha XLSX (Excel)'),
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
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  label: const Text('Exportar Relatório PDF'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _notifySavedFile(String path) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Arquivo gerado em: $path'),
        action: (!kIsWeb && Platform.isWindows)
            ? SnackBarAction(
                label: 'Abrir Pasta',
                onPressed: () => ReportExportService.revealFileInExplorer(path),
              )
            : null,
      ),
    );
  }

  void _openPrivacyAndBackupDialog() {
    final jsonBackup = nexoStore.exportBackupJson();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backup, Privacidade & LGPD'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Em conformidade com a Lei nº 13.709/2018 (LGPD), você possui controle integral sobre retenção, portabilidade e exclusão dos seus dados.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Text('Correções da IA registradas: ${nexoStore.assistantFeedbackLog.length}', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(jsonBackup, style: const TextStyle(fontSize: 11.5, fontFamily: 'Consolas')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: jsonBackup));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Resumo de backup JSON copiado para a área de transferência!')),
              );
            },
            child: const Text('Copiar JSON'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.expense),
            onPressed: () {
              nexoStore.clearAllRecords();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Todos os registros foram zerados (estados vazios ativados).')),
              );
            },
            child: const Text('Zerar Todos os Dados'),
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
        title: const Text('Sobre o Nexo v1.0.0'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: const Text(
            'Nexo — Aplicativo Multiplataforma de Gestão Financeira Pessoal, Cartões, Agenda e Tarefas.\n\n'
            '• Cliente: Flutter (Android & Windows Desktop)\n'
            '• Inteligência Financeira: NLP/ML próprio em Python (FastAPI)\n'
            '• Regras contábeis: Separação estrita entre movimentações efetivadas, obrigações futuras e faturas de cartão sem duplicidade.',
            style: TextStyle(height: 1.45, fontSize: 13.5),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Entendi')),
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
          ThemeMode.system => 'Sistema',
        };

        return Scaffold(
          appBar: AppBar(title: const Text('Configurações')),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  _SettingsCardTile(
                    icon: Icons.person_outline_rounded,
                    title: 'Perfil e Metas',
                    subtitle: '${nexoStore.user.name} • ${nexoStore.user.email}',
                    onTap: _openProfileSheet,
                  ),
                  _SettingsCardTile(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Contas, Carteiras e Categorias',
                    subtitle: '${nexoStore.accounts.length} contas • ${nexoStore.categories.length} categorias ativas',
                    onTap: _openCategoriesAndAccountsSheet,
                  ),
                  _SettingsCardTile(
                    icon: Icons.notifications_none_rounded,
                    title: 'Notificações e Regra Matinal',
                    subtitle: nexoStore.notificationPrefs.enabled
                        ? 'Ativas • Padrão sem hora: ${nexoStore.notificationPrefs.defaultMorningTime} • Aviso ${nexoStore.notificationPrefs.daysBeforeDue}d antes'
                        : 'Silenciadas',
                    onTap: _openNotificationsSheet,
                  ),
                  _SettingsCardTile(
                    icon: Icons.contrast_rounded,
                    title: 'Tema da Interface',
                    subtitle: 'Modo atual: $themeLabel',
                    onTap: _openThemeDialog,
                  ),
                  _SettingsCardTile(
                    icon: Icons.download_rounded,
                    title: 'Exportar Dados (CSV, XLSX, PDF)',
                    subtitle: 'Gerar planilhas e relatórios oficiais na pasta Downloads',
                    onTap: _openExportDialog,
                  ),
                  _SettingsCardTile(
                    icon: Icons.shield_outlined,
                    title: 'Privacidade, Backup & LGPD',
                    subtitle: 'Portabilidade JSON, retenção da IA e limpeza de dados',
                    onTap: _openPrivacyAndBackupDialog,
                  ),
                  _SettingsCardTile(
                    icon: Icons.info_outline_rounded,
                    title: 'Sobre o Nexo',
                    subtitle: 'Versão 1.0.0 • Arquitetura e conformidade',
                    onTap: _openAboutDialog,
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.expense,
                      side: const BorderSide(color: AppColors.expense, width: 1.2),
                    ),
                    onPressed: () {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                        (_) => false,
                      );
                    },
                    icon: const Icon(Icons.logout_rounded, size: 19),
                    label: const Text('Encerrar sessão (Sair da conta)'),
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

class _SettingsCardTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsCardTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          leading: Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 21),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          subtitle: Text(subtitle, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
          trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
          onTap: onTap,
        ),
      ),
    );
  }
}
