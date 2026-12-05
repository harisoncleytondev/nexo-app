import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../state/nexo_store.dart';
import '../theme/app_theme.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final TextEditingController _inputController = TextEditingController();
  bool _loading = false;
  Map<String, dynamic>? _preview;
  String? _error;

  Future<void> _sendToAssistant() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await http.post(
        Uri.parse('http://localhost:8000/infer'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'text': text}),
      );
      if (response.statusCode == 200) {
        setState(() {
          _preview = jsonDecode(response.body) as Map<String, dynamic>;
        });
      } else {
        setState(() => _error = 'Erro ao consultar assistente (${response.statusCode}).');
      }
    } catch (_) {
      setState(() => _error = 'Não foi possível conectar ao serviço NLP em localhost:8000.');
    } finally {
      setState(() => _loading = false);
    }
  }

  void _confirmPreview() {
    if (_preview == null) return;
    final intent = _preview!['intent'] as String;
    final data = _preview!['data'] as Map<String, dynamic>;
    final desc = (data['description'] ?? '').toString();

    if (intent == 'despesa' || intent == 'receita') {
      final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
      nexoStore.addTransaction(TransactionItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: desc.isEmpty ? data['suggested_category'].toString() : desc,
        category: data['suggested_category'].toString(),
        amount: amount,
        isIncome: intent == 'receita',
        paymentMethod: (data['payment_method'] ?? 'Pix').toString(),
        date: DateTime.tryParse(data['date'].toString()) ?? DateTime.now(),
      ));
    } else if (intent == 'agenda') {
      nexoStore.addEvent(AgendaEvent(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: desc,
        date: DateTime.tryParse(data['date'].toString()) ?? DateTime.now(),
        time: data['time'] as String?,
      ));
    } else {
      nexoStore.addTask(TodoTask(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: desc,
        notifyTime: data['time'] as String?,
      ));
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Registro salvo a partir do assistente!')),
    );
    setState(() {
      _preview = null;
      _inputController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Assistente Financeiro')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Spacer(),
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(color: AppColors.surfaceSoft, borderRadius: BorderRadius.circular(24)),
              child: const Icon(Icons.smart_toy_rounded, size: 46, color: AppColors.primary),
            ),
            const SizedBox(height: 18),
            const Text('Assistente Financeiro', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text(
              'Digite uma mensagem sobre seus\ngastos, receitas, agenda ou tarefas.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 20),
            if (_loading) const CircularProgressIndicator(color: AppColors.primary),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.expense), textAlign: TextAlign.center),
            if (_preview != null) ...[
              Card(
                color: AppColors.surfaceSoft,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Prévia: ${_preview!['intent'].toString().toUpperCase()}',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                      const SizedBox(height: 6),
                      Text('Descrição: ${_preview!['data']['description']}'),
                      if (_preview!['data']['amount'] != null)
                        Text('Valor: R\$ ${_preview!['data']['amount']}'),
                      Text('Categoria: ${_preview!['data']['suggested_category']}'),
                      Text('Data: ${_preview!['data']['date']} | Hora: ${_preview!['data']['time'] ?? '06:00 (padrão)'}'),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _confirmPreview,
                        child: const Text('Confirmar e salvar'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    onSubmitted: (_) => _sendToAssistant(),
                    decoration: InputDecoration(
                      hintText: 'Ex: Gastei 20 reais no mercado',
                      filled: true,
                      fillColor: AppColors.card,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.primary,
                  child: IconButton(
                    icon: const Icon(Icons.send_rounded, color: Colors.white),
                    onPressed: _sendToAssistant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
