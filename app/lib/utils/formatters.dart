import 'package:intl/intl.dart';

class AppFormatters {
  static final NumberFormat _brlCurrency = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
    decimalDigits: 2,
  );

  static final NumberFormat _compactCurrency = NumberFormat.compactCurrency(
    locale: 'pt_BR',
    symbol: 'R\$',
    decimalDigits: 1,
  );

  static String currencyFromCents(int cents) {
    return _brlCurrency.format(cents / 100.0);
  }

  static String currency(double amount) {
    return _brlCurrency.format(amount);
  }

  static String compactCurrency(double amount) {
    if (amount.abs() < 1000) {
      return 'R\$ ${amount.toStringAsFixed(0)}';
    }
    return _compactCurrency.format(amount);
  }

  static int parseToCents(String input) {
    final cleaned = input
        .replaceAll('R\$', '')
        .replaceAll(' ', '')
        .trim();
    if (cleaned.isEmpty) return 0;

    String normalized = cleaned;
    if (cleaned.contains(',') && cleaned.contains('.')) {
      normalized = cleaned.replaceAll('.', '').replaceAll(',', '.');
    } else if (cleaned.contains(',')) {
      normalized = cleaned.replaceAll(',', '.');
    }

    final parsed = double.tryParse(normalized) ?? 0.0;
    return (parsed * 100).round();
  }

  static String shortDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  static String dayMonth(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
  }

  static const List<String> monthNames = [
    '',
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  static const List<String> shortMonthNames = [
    '',
    'Jan',
    'Fev',
    'Mar',
    'Abr',
    'Mai',
    'Jun',
    'Jul',
    'Ago',
    'Set',
    'Out',
    'Nov',
    'Dez',
  ];
}
