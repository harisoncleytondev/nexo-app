import 'dart:io';
import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../state/nexo_store.dart';
import '../utils/formatters.dart';

class ReportExportService {
  static Directory _resolveExportDirectory() {
    if (!kIsWeb && Platform.isWindows) {
      final profile = Platform.environment['USERPROFILE'];
      if (profile != null && profile.isNotEmpty) {
        final downloads = Directory('$profile\\Downloads');
        if (downloads.existsSync()) return downloads;
      }
    }
    return Directory.systemTemp;
  }

  static String _safeSlug(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }

  static Future<String> exportCsv({
    required String periodLabel,
    required List<TransactionItem> transactions,
    required Map<String, double> categoryBreakdown,
    required double totalIncome,
    required double totalExpense,
  }) async {
    final dir = _resolveExportDirectory();
    final fileName = 'nexo_relatorio_${_safeSlug(periodLabel)}.csv';
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');

    final buffer = StringBuffer();
    // UTF-8 BOM so Excel opens accents cleanly
    buffer.write('\uFEFF');
    buffer.writeln('Relatorio Nexo;$periodLabel');
    buffer.writeln('Moeda;BRL');
    buffer.writeln('Gerado em;${AppFormatters.shortDate(DateTime.now())}');
    buffer.writeln('Total Receitas;${totalIncome.toStringAsFixed(2).replaceAll('.', ',')}');
    buffer.writeln('Total Despesas;${totalExpense.toStringAsFixed(2).replaceAll('.', ',')}');
    buffer.writeln('');
    buffer.writeln('Data;Tipo;Descricao;Categoria;Conta;Forma de Pagamento;Valor (R\$)');

    for (final tx in transactions) {
      final typeLabel = switch (tx.type) {
        TransactionType.income => 'Receita',
        TransactionType.expense => 'Despesa',
        TransactionType.transfer => 'Transferencia',
        TransactionType.invoicePayment => 'Pagamento de Fatura',
      };
      buffer.writeln(
        '${AppFormatters.shortDate(tx.date)};$typeLabel;${tx.title.replaceAll(';', ',')};${tx.category};'
        '${nexoStore.accountName(tx.accountId)};${tx.paymentMethod};${tx.amount.toStringAsFixed(2).replaceAll('.', ',')}',
      );
    }

    await file.writeAsString(buffer.toString(), flush: true);
    return file.path;
  }

  static Future<String> exportXlsx({
    required String periodLabel,
    required List<TransactionItem> transactions,
    required Map<String, double> categoryBreakdown,
    required double totalIncome,
    required double totalExpense,
  }) async {
    final dir = _resolveExportDirectory();
    final fileName = 'nexo_relatorio_${_safeSlug(periodLabel)}.xlsx';
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');

    final excel = Excel.createExcel();
    final summarySheet = excel['Resumo'];
    excel.setDefaultSheet('Resumo');
    if (excel.tables.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }

    summarySheet.appendRow([TextCellValue('Relatório Financeiro Nexo'), TextCellValue(periodLabel)]);
    summarySheet.appendRow([TextCellValue('Usuário'), TextCellValue(nexoStore.user.name)]);
    summarySheet.appendRow([TextCellValue('Moeda'), TextCellValue('BRL (R\$)')]);
    summarySheet.appendRow([TextCellValue('Gerado em'), TextCellValue(AppFormatters.shortDate(DateTime.now()))]);
    summarySheet.appendRow([TextCellValue('')]);
    summarySheet.appendRow([TextCellValue('Indicador'), TextCellValue('Valor (R\$)')]);
    summarySheet.appendRow([TextCellValue('Receitas no Período'), DoubleCellValue(totalIncome)]);
    summarySheet.appendRow([TextCellValue('Despesas de Consumo'), DoubleCellValue(totalExpense)]);
    summarySheet.appendRow([TextCellValue('Resultado Líquido'), DoubleCellValue(totalIncome - totalExpense)]);
    summarySheet.appendRow([TextCellValue('Saldo Atual Consolidado'), DoubleCellValue(nexoStore.currentBalance)]);
    summarySheet.appendRow([TextCellValue('')]);
    summarySheet.appendRow([TextCellValue('Categoria'), TextCellValue('Total Despesas (R\$)')]);

    for (final entry in categoryBreakdown.entries) {
      summarySheet.appendRow([TextCellValue(entry.key), DoubleCellValue(entry.value)]);
    }

    final txSheet = excel['Movimentacoes'];
    txSheet.appendRow([
      TextCellValue('Data'),
      TextCellValue('Tipo'),
      TextCellValue('Descrição'),
      TextCellValue('Categoria'),
      TextCellValue('Conta'),
      TextCellValue('Pagamento'),
      TextCellValue('Valor (R\$)'),
    ]);

    for (final tx in transactions) {
      final typeLabel = switch (tx.type) {
        TransactionType.income => 'Receita',
        TransactionType.expense => 'Despesa',
        TransactionType.transfer => 'Transferência',
        TransactionType.invoicePayment => 'Quit. Fatura',
      };
      txSheet.appendRow([
        TextCellValue(AppFormatters.shortDate(tx.date)),
        TextCellValue(typeLabel),
        TextCellValue(tx.title),
        TextCellValue(tx.category),
        TextCellValue(nexoStore.accountName(tx.accountId)),
        TextCellValue(tx.paymentMethod),
        DoubleCellValue(tx.amount),
      ]);
    }

    final bytes = excel.save();
    if (bytes != null) {
      await file.writeAsBytes(bytes, flush: true);
    }
    return file.path;
  }

  static Future<String> exportPdf({
    required String periodLabel,
    required List<TransactionItem> transactions,
    required Map<String, double> categoryBreakdown,
    required double totalIncome,
    required double totalExpense,
  }) async {
    final dir = _resolveExportDirectory();
    final fileName = 'nexo_relatorio_${_safeSlug(periodLabel)}.pdf';
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('NEXO - Relatorio Financeiro', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                pw.Text(periodLabel, style: const pw.TextStyle(fontSize: 12)),
              ],
            ),
          ),
          pw.Paragraph(
            text: 'Titular: ${nexoStore.user.name} | Moeda: BRL | Gerado em: ${AppFormatters.shortDate(DateTime.now())}',
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: ['Indicador', 'Valor'],
            data: [
              ['Receitas no periodo', AppFormatters.currency(totalIncome)],
              ['Despesas de consumo', AppFormatters.currency(totalExpense)],
              ['Resultado do periodo', AppFormatters.currency(totalIncome - totalExpense)],
              ['Saldo consolidado atual', AppFormatters.currency(nexoStore.currentBalance)],
              ['Saldo previsto (pos-obrigacoes)', AppFormatters.currencyFromCents(nexoStore.projectedBalanceCents)],
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text('Despesas por Categoria', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          if (categoryBreakdown.isEmpty)
            pw.Text('Sem despesas registradas no periodo.')
          else
            pw.TableHelper.fromTextArray(
              headers: ['Categoria', 'Valor', '%'],
              data: categoryBreakdown.entries.map((e) {
                final pct = totalExpense > 0 ? ((e.value / totalExpense) * 100).toStringAsFixed(1) : '0.0';
                return [e.key, AppFormatters.currency(e.value), '$pct%'];
              }).toList(),
            ),
          pw.SizedBox(height: 18),
          pw.Text('Movimentacoes do Periodo', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          if (transactions.isEmpty)
            pw.Text('Nenhuma movimentacao registrada neste filtro.')
          else
            pw.TableHelper.fromTextArray(
              headers: ['Data', 'Descricao', 'Categoria', 'Conta', 'Valor'],
              data: transactions.take(40).map((tx) {
                final sign = tx.isIncome ? '+' : (tx.isTransfer ? '~' : '-');
                return [
                  AppFormatters.shortDate(tx.date),
                  tx.title,
                  tx.category,
                  nexoStore.accountName(tx.accountId),
                  '$sign ${AppFormatters.currency(tx.amount)}',
                ];
              }).toList(),
            ),
        ],
      ),
    );

    await file.writeAsBytes(await pdf.save(), flush: true);
    return file.path;
  }

  static Future<void> revealFileInExplorer(String path) async {
    if (!kIsWeb && Platform.isWindows) {
      await Process.run('explorer.exe', ['/select,', path]);
    }
  }
}
