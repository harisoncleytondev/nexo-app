import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final TextEditingController _inputController = TextEditingController();
  bool _loading = false;
  String? _originalPrompt;
  String? _predictedIntent;
  double _confidence = 0.0;

  // Editable preview fields (RF-039, RF-040)
  String _editIntent = 'despesa';
  final TextEditingController _editDescCtrl = TextEditingController();
  final TextEditingController _editAmountCtrl = TextEditingController();
  String _editCategory = 'Alimentação';
  String _editAccount = 'acc_nubank';
  String _editDate = '2026-12-05';
  String? _editTime;
  bool _hasPreview = false;
  bool _usedOfflineFallback = false;

  Map<String, dynamic> _localFallbackInfer(String text) {
    final lower = text.toLowerCase();
    String intent = 'despesa';
    String category = 'Outros';
    if (lower.contains('recebi') || lower.contains('salário') || lower.contains('salario') || lower.contains('freela')) {
      intent = 'receita';
      category = lower.contains('freela') ? 'Freelance' : 'Salário';
    } else if (lower.contains('reunião') || lower.contains('reuniao') || lower.contains('consulta') || lower.contains('dentista')) {
      intent = 'agenda';
      category = 'Compromisso';
    } else if (lower.contains('lembrar') || lower.contains('tarefa')) {
      intent = 'tarefa';
      category = 'Tarefa';
    } else if (lower.contains('mercado') || lower.contains('coca') || lower.contains('almoço') || lower.contains('ifood')) {
      category = 'Alimentação';
    } else if (lower.contains('uber') || lower.contains('gasolina')) {
      category = 'Transporte';
    }

    final numMatch = RegExp(r'(\d+(?:[.,]\d{1,2})?)').firstMatch(lower);
    final amount = numMatch != null ? double.tryParse(numMatch.group(1)!.replaceAll(',', '.')) : null;

    return {
      'intent': intent,
      'confidence': 0.75,
      'data': {
        'amount': (intent == 'despesa' || intent == 'receita') ? amount : null,
        'description': text.trim(),
        'suggested_category': category,
        'payment_method': lower.contains('pix') ? 'Pix' : 'Débito',
        'date': '2026-12-05',
        'time': null,
      },
    };
  }

  Future<void> _sendToAssistant([String? preset]) async {
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty) return;
    if (preset != null) _inputController.text = preset;

    setState(() {
      _loading = true;
      _usedOfflineFallback = false;
    });

    Map<String, dynamic> parsed;
    try {
      final response = await http
          .post(
            Uri.parse('http://localhost:8000/infer'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'text': text}),
          )
          .timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        parsed = jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        _usedOfflineFallback = true;
        parsed = _localFallbackInfer(text);
      }
    } catch (_) {
      _usedOfflineFallback = true;
      parsed = _localFallbackInfer(text);
    }

    final data = parsed['data'] as Map<String, dynamic>;
    final amountVal = (data['amount'] as num?)?.toDouble();

    setState(() {
      _loading = false;
      _hasPreview = true;
      _originalPrompt = text;
      _predictedIntent = parsed['intent'].toString();
      _confidence = (parsed['confidence'] as num?)?.toDouble() ?? 0.8;

      _editIntent = _predictedIntent!;
      _editDescCtrl.text = (data['description'] ?? text).toString();
      _editAmountCtrl.text = amountVal != null ? amountVal.toStringAsFixed(2).replaceAll('.', ',') : '';
      _editCategory = (data['suggested_category'] ?? 'Alimentação').toString();
      _editDate = (data['date'] ?? '2026-12-05').toString();
      _editTime = data['time']?.toString();
    });
  }

  void _confirmAndSave() {
    if (!_hasPreview) return;
    final desc = _editDescCtrl.text.trim().isEmpty ? _editCategory : _editDescCtrl.text.trim();
    final cents = AppFormatters.parseToCents(_editAmountCtrl.text);
    final parsedDate = DateTime.tryParse(_editDate) ?? DateTime(2026, 12, 5);

    if ((_editIntent == 'despesa' || _editIntent == 'receita') && cents <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe o valor da movimentação na prévia antes de confirmar (RF-038).')),
      );
      return;
    }

    // Record feedback if user corrected intent or category (RF-041)
    if (_originalPrompt != null && _editIntent != _predictedIntent) {
      nexoStore.recordAssistantFeedback(AssistantFeedbackEntry(
        originalText: _originalPrompt!,
        correctedIntent: _editIntent,
        correctedCategory: _editCategory,
        correctedAmountCents: cents > 0 ? cents : null,
        createdAt: DateTime.now(),
      ));
    }

    if (_editIntent == 'despesa' || _editIntent == 'receita') {
      nexoStore.addTransaction(TransactionItem(
        id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
        title: desc,
        category: _editCategory,
        amountCents: cents,
        type: _editIntent == 'receita' ? TransactionType.income : TransactionType.expense,
        paymentMethod: 'Pix',
        accountId: _editAccount,
        date: parsedDate,
      ));
    } else if (_editIntent == 'agenda') {
      nexoStore.addEvent(AgendaEvent(
        id: 'ai_ev_${DateTime.now().millisecondsSinceEpoch}',
        title: desc,
        date: parsedDate,
        time: _editTime,
      ));
    } else {
      nexoStore.addTask(TodoTask(
        id: 'ai_tk_${DateTime.now().millisecondsSinceEpoch}',
        title: desc,
        dueDate: parsedDate,
        notifyTime: _editTime,
      ));
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Prévia confirmada e gravada com sucesso!')),
    );

    setState(() {
      _hasPreview = false;
      _inputController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final allCategories = {
      ...nexoStore.categories.map((c) => c.name),
      'Compromisso',
      'Tarefa',
    }.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Assistente Financeiro (NLP Próprio)')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    children: [
                      const SizedBox(height: 12),
                      Center(
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(color: AppColors.surfaceSoft, borderRadius: BorderRadius.circular(22)),
                          child: const Icon(Icons.smart_toy_rounded, size: 40, color: AppColors.primary),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Interpretação em Linguagem Natural',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Nenhum lançamento é gravado automaticamente: revise ou corrija a prévia abaixo antes de confirmar.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          ActionChip(
                            label: const Text('Gastei 45,90 no mercado hoje no pix'),
                            onPressed: () => _sendToAssistant('Gastei 45,90 no mercado hoje no pix'),
                          ),
                          ActionChip(
                            label: const Text('Recebi 1200 de freela'),
                            onPressed: () => _sendToAssistant('Recebi 1200 de freela'),
                          ),
                          ActionChip(
                            label: const Text('Dentista dia 18 as 14h30'),
                            onPressed: () => _sendToAssistant('Dentista dia 18 as 14h30'),
                          ),
                          ActionChip(
                            label: const Text('Lembrar de pagar internet'),
                            onPressed: () => _sendToAssistant('Lembrar de pagar internet'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      if (_loading)
                        const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())),
                      if (_hasPreview)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Prévia Estruturada (Editável)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(color: AppColors.surfaceSoft, borderRadius: BorderRadius.circular(12)),
                                      child: Text(
                                        _usedOfflineFallback
                                            ? 'Modo Local'
                                            : 'Confiança ${(100 * _confidence).toStringAsFixed(0)}%',
                                        style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                DropdownButtonFormField<String>(
                                  initialValue: ['despesa', 'receita', 'agenda', 'tarefa'].contains(_editIntent)
                                      ? _editIntent
                                      : 'despesa',
                                  decoration: const InputDecoration(labelText: 'Intenção identificada'),
                                  items: const [
                                    DropdownMenuItem(value: 'despesa', child: Text('Despesa')),
                                    DropdownMenuItem(value: 'receita', child: Text('Receita')),
                                    DropdownMenuItem(value: 'agenda', child: Text('Compromisso na Agenda')),
                                    DropdownMenuItem(value: 'tarefa', child: Text('Tarefa (To-Do)')),
                                  ],
                                  onChanged: (v) => setState(() => _editIntent = v ?? _editIntent),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _editDescCtrl,
                                  decoration: const InputDecoration(labelText: 'Descrição extraída'),
                                ),
                                if (_editIntent == 'despesa' || _editIntent == 'receita') ...[
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _editAmountCtrl,
                                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                          decoration: const InputDecoration(labelText: 'Valor (R\$)'),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: DropdownButtonFormField<String>(
                                          initialValue: _editAccount,
                                          decoration: const InputDecoration(labelText: 'Conta'),
                                          items: nexoStore.accounts
                                              .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                                              .toList(),
                                          onChanged: (v) => setState(() => _editAccount = v ?? _editAccount),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                const SizedBox(height: 12),
                                DropdownButtonFormField<String>(
                                  initialValue: allCategories.contains(_editCategory) ? _editCategory : allCategories.first,
                                  decoration: const InputDecoration(labelText: 'Categoria sugerida'),
                                  items: allCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                                  onChanged: (v) => setState(() => _editCategory = v ?? _editCategory),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Data resolvida: $_editDate • Horário/Notificação: ${_editTime ?? '${nexoStore.notificationPrefs.defaultMorningTime} (padrão)'}',
                                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => setState(() => _hasPreview = false),
                                        child: const Text('Descartar'),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: _confirmAndSave,
                                        child: const Text('Confirmar e Gravar'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputController,
                        onSubmitted: (_) => _sendToAssistant(),
                        decoration: const InputDecoration(
                          hintText: 'Digite aqui: ex. "Paguei 120 de luz hoje no pix"...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 52,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: _sendToAssistant,
                        child: const Icon(Icons.send_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
