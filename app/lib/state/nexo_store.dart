import 'dart:convert';
import 'package:flutter/material.dart';

enum TransactionType { income, expense, transfer, invoicePayment }

enum RecurrenceFrequency { weekly, monthly, yearly }

enum BillStatus { pending, paid, overdue, canceled }

enum InvoiceStatus { open, closed, paid }

class UserProfile {
  String name;
  String email;
  int monthlyIncomeGoalCents;
  bool isGuest;
  bool allowAssistantTrainingFeedback;

  UserProfile({
    required this.name,
    required this.email,
    this.monthlyIncomeGoalCents = 500000,
    this.isGuest = false,
    this.allowAssistantTrainingFeedback = true,
  });
}

class NotificationPreferences {
  bool enabled;
  String defaultMorningTime;
  int daysBeforeDue;
  bool notifyOnDueDate;
  bool notifyOverdue;

  NotificationPreferences({
    this.enabled = true,
    this.defaultMorningTime = '06:00',
    this.daysBeforeDue = 3,
    this.notifyOnDueDate = true,
    this.notifyOverdue = true,
  });
}

class AccountWallet {
  final String id;
  String name;
  String type; // Conta Corrente, Carteira, Poupança, Reserva
  String institution;
  int initialBalanceCents;
  bool isActive;

  AccountWallet({
    required this.id,
    required this.name,
    required this.type,
    this.institution = '',
    required this.initialBalanceCents,
    this.isActive = true,
  });
}

class CategoryItem {
  final String id;
  String name;
  bool isIncome;
  int colorValue;

  CategoryItem({
    required this.id,
    required this.name,
    required this.isIncome,
    required this.colorValue,
  });
}

class TransactionItem {
  final String id;
  String title;
  String category;
  int amountCents;
  TransactionType type;
  String paymentMethod;
  String accountId;
  String? destinationAccountId;
  String? creditCardId;
  String? linkedInvoiceKey;
  DateTime date;
  String notes;

  TransactionItem({
    required this.id,
    required this.title,
    required this.category,
    required this.amountCents,
    required this.type,
    required this.paymentMethod,
    required this.accountId,
    this.destinationAccountId,
    this.creditCardId,
    this.linkedInvoiceKey,
    required this.date,
    this.notes = '',
  });

  double get amount => amountCents / 100.0;
  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;
  bool get isTransfer => type == TransactionType.transfer;
  bool get isInvoicePayment => type == TransactionType.invoicePayment;
}

class RecurringRule {
  final String id;
  String title;
  int amountCents;
  bool isIncome;
  RecurrenceFrequency frequency;
  int dueDay;
  String category;
  String accountId;
  bool isActive;
  int notifyDaysBefore;

  RecurringRule({
    required this.id,
    required this.title,
    required this.amountCents,
    this.isIncome = false,
    this.frequency = RecurrenceFrequency.monthly,
    required this.dueDay,
    required this.category,
    required this.accountId,
    this.isActive = true,
    this.notifyDaysBefore = 3,
  });

  double get amount => amountCents / 100.0;
}

class BillObligation {
  final String id;
  final String? ruleId;
  String title;
  int amountCents;
  bool isIncome;
  DateTime dueDate;
  String category;
  String accountId;
  BillStatus status;
  DateTime? paidAt;
  String? linkedTransactionId;

  BillObligation({
    required this.id,
    this.ruleId,
    required this.title,
    required this.amountCents,
    this.isIncome = false,
    required this.dueDate,
    required this.category,
    required this.accountId,
    this.status = BillStatus.pending,
    this.paidAt,
    this.linkedTransactionId,
  });

  double get amount => amountCents / 100.0;
}

class CreditCardItem {
  final String id;
  String name;
  int limitCents;
  int closingDay;
  int dueDay;
  String paymentAccountId;

  CreditCardItem({
    required this.id,
    required this.name,
    required this.limitCents,
    required this.closingDay,
    required this.dueDay,
    required this.paymentAccountId,
  });

  double get limit => limitCents / 100.0;
}

class CardInstallmentItem {
  final String id;
  final String purchaseId;
  final String cardId;
  final String description;
  final String category;
  final int installmentNumber;
  final int totalInstallments;
  final int amountCents;
  final DateTime competenceDate;
  final int invoiceYear;
  final int invoiceMonth;

  CardInstallmentItem({
    required this.id,
    required this.purchaseId,
    required this.cardId,
    required this.description,
    required this.category,
    required this.installmentNumber,
    required this.totalInstallments,
    required this.amountCents,
    required this.competenceDate,
    required this.invoiceYear,
    required this.invoiceMonth,
  });

  String get invoiceKey => '${cardId}_${invoiceYear}_${invoiceMonth.toString().padLeft(2, '0')}';
  double get amount => amountCents / 100.0;
}

class CreditInvoiceSummary {
  final String key;
  final CreditCardItem card;
  final int year;
  final int month;
  final List<CardInstallmentItem> items;
  final InvoiceStatus status;

  CreditInvoiceSummary({
    required this.key,
    required this.card,
    required this.year,
    required this.month,
    required this.items,
    required this.status,
  });

  int get totalCents => items.fold(0, (sum, item) => sum + item.amountCents);
  double get total => totalCents / 100.0;
  DateTime get dueDate => DateTime(year, month, card.dueDay.clamp(1, 28));
}

class AgendaEvent {
  final String id;
  String title;
  DateTime date;
  String? time;
  String description;
  String recurrence; // Nenhuma, Diária, Semanal, Mensal
  String? linkedBillId;

  AgendaEvent({
    required this.id,
    required this.title,
    required this.date,
    this.time,
    this.description = '',
    this.recurrence = 'Nenhuma',
    this.linkedBillId,
  });
}

class TodoTask {
  final String id;
  String title;
  String description;
  String priority; // Baixa, Média, Alta
  DateTime? dueDate;
  String? notifyTime;
  bool isDone;
  String? linkedBillId;

  TodoTask({
    required this.id,
    required this.title,
    this.description = '',
    this.priority = 'Média',
    this.dueDate,
    this.notifyTime,
    this.isDone = false,
    this.linkedBillId,
  });
}

class AssistantFeedbackEntry {
  final String originalText;
  final String correctedIntent;
  final String correctedCategory;
  final int? correctedAmountCents;
  final DateTime createdAt;

  AssistantFeedbackEntry({
    required this.originalText,
    required this.correctedIntent,
    required this.correctedCategory,
    this.correctedAmountCents,
    required this.createdAt,
  });
}

class NexoStore extends ChangeNotifier {
  ThemeMode themeMode = ThemeMode.light;
  UserProfile user = UserProfile(
    name: 'Harison Cleyton',
    email: 'harison@nexo.app',
    monthlyIncomeGoalCents: 600000,
  );
  NotificationPreferences notificationPrefs = NotificationPreferences();

  final Set<String> _paidInvoiceKeys = {'card_nubank_2026_10', 'card_nubank_2026_11'};
  final List<AssistantFeedbackEntry> assistantFeedbackLog = [];

  final List<AccountWallet> accounts = [
    AccountWallet(
      id: 'acc_nubank',
      name: 'Nubank',
      type: 'Conta Corrente',
      institution: 'Nu Pagamentos',
      initialBalanceCents: 120000,
    ),
    AccountWallet(
      id: 'acc_inter',
      name: 'Banco Inter',
      type: 'Reserva',
      institution: 'Banco Inter',
      initialBalanceCents: 350000,
    ),
    AccountWallet(
      id: 'acc_wallet',
      name: 'Carteira Física',
      type: 'Dinheiro',
      institution: 'Espécie',
      initialBalanceCents: 18000,
    ),
  ];

  final List<CategoryItem> categories = [
    CategoryItem(id: 'c_food', name: 'Alimentação', isIncome: false, colorValue: 0xFF6D38E8),
    CategoryItem(id: 'c_trans', name: 'Transporte', isIncome: false, colorValue: 0xFF0EA5E9),
    CategoryItem(id: 'c_home', name: 'Moradia', isIncome: false, colorValue: 0xFF10B981),
    CategoryItem(id: 'c_health', name: 'Saúde', isIncome: false, colorValue: 0xFFEF4444),
    CategoryItem(id: 'c_leisure', name: 'Lazer', isIncome: false, colorValue: 0xFFF59E0B),
    CategoryItem(id: 'c_edu', name: 'Educação', isIncome: false, colorValue: 0xFF6366F1),
    CategoryItem(id: 'c_subs', name: 'Assinaturas', isIncome: false, colorValue: 0xFFEC4899),
    CategoryItem(id: 'c_shop', name: 'Compras', isIncome: false, colorValue: 0xFF14B8A6),
    CategoryItem(id: 'c_other', name: 'Outros', isIncome: false, colorValue: 0xFF64748B),
    CategoryItem(id: 'c_sal', name: 'Salário', isIncome: true, colorValue: 0xFF15803D),
    CategoryItem(id: 'c_free', name: 'Freelance', isIncome: true, colorValue: 0xFF0284C7),
    CategoryItem(id: 'c_inv', name: 'Investimentos', isIncome: true, colorValue: 0xFF7C3AED),
  ];

  final List<CreditCardItem> creditCards = [
    CreditCardItem(
      id: 'card_nubank',
      name: 'Nubank Ultravioleta',
      limitCents: 600000,
      closingDay: 3,
      dueDay: 10,
      paymentAccountId: 'acc_nubank',
    ),
    CreditCardItem(
      id: 'card_inter',
      name: 'Inter Black',
      limitCents: 450000,
      closingDay: 18,
      dueDay: 25,
      paymentAccountId: 'acc_inter',
    ),
  ];

  final List<CardInstallmentItem> cardInstallments = [
    CardInstallmentItem(
      id: 'inst_1',
      purchaseId: 'pur_monitor',
      cardId: 'card_nubank',
      description: 'Monitor Dell 27"',
      category: 'Compras',
      installmentNumber: 1,
      totalInstallments: 3,
      amountCents: 45000,
      competenceDate: DateTime(2026, 11, 12),
      invoiceYear: 2026,
      invoiceMonth: 11,
    ),
    CardInstallmentItem(
      id: 'inst_2',
      purchaseId: 'pur_monitor',
      cardId: 'card_nubank',
      description: 'Monitor Dell 27"',
      category: 'Compras',
      installmentNumber: 2,
      totalInstallments: 3,
      amountCents: 45000,
      competenceDate: DateTime(2026, 12, 12),
      invoiceYear: 2026,
      invoiceMonth: 12,
    ),
    CardInstallmentItem(
      id: 'inst_3',
      purchaseId: 'pur_monitor',
      cardId: 'card_nubank',
      description: 'Monitor Dell 27"',
      category: 'Compras',
      installmentNumber: 3,
      totalInstallments: 3,
      amountCents: 45000,
      competenceDate: DateTime(2027, 1, 12),
      invoiceYear: 2027,
      invoiceMonth: 1,
    ),
    CardInstallmentItem(
      id: 'inst_4',
      purchaseId: 'pur_stream',
      cardId: 'card_nubank',
      description: 'Game Pass + Spotify',
      category: 'Assinaturas',
      installmentNumber: 1,
      totalInstallments: 1,
      amountCents: 6490,
      competenceDate: DateTime(2026, 12, 2),
      invoiceYear: 2026,
      invoiceMonth: 12,
    ),
    CardInstallmentItem(
      id: 'inst_5',
      purchaseId: 'pur_market',
      cardId: 'card_inter',
      description: 'Atacadão Compras do Mês',
      category: 'Alimentação',
      installmentNumber: 1,
      totalInstallments: 1,
      amountCents: 48500,
      competenceDate: DateTime(2026, 12, 3),
      invoiceYear: 2026,
      invoiceMonth: 12,
    ),
  ];

  final List<TransactionItem> transactions = [
    // December 2026
    TransactionItem(
      id: 't_dec_1',
      title: 'Salário Mensal',
      category: 'Salário',
      amountCents: 480000,
      type: TransactionType.income,
      paymentMethod: 'Pix',
      accountId: 'acc_nubank',
      date: DateTime(2026, 12, 5),
    ),
    TransactionItem(
      id: 't_dec_2',
      title: 'Freelance API Go',
      category: 'Freelance',
      amountCents: 120000,
      type: TransactionType.income,
      paymentMethod: 'Pix',
      accountId: 'acc_inter',
      date: DateTime(2026, 12, 3),
    ),
    TransactionItem(
      id: 't_dec_3',
      title: 'Aluguel Apartamento',
      category: 'Moradia',
      amountCents: 135000,
      type: TransactionType.expense,
      paymentMethod: 'Pix',
      accountId: 'acc_nubank',
      date: DateTime(2026, 12, 5),
    ),
    TransactionItem(
      id: 't_dec_4',
      title: 'Supermercado São José',
      category: 'Alimentação',
      amountCents: 34250,
      type: TransactionType.expense,
      paymentMethod: 'Débito',
      accountId: 'acc_nubank',
      date: DateTime(2026, 12, 4),
    ),
    TransactionItem(
      id: 't_dec_5',
      title: 'Uber + Combustível',
      category: 'Transporte',
      amountCents: 18500,
      type: TransactionType.expense,
      paymentMethod: 'Pix',
      accountId: 'acc_nubank',
      date: DateTime(2026, 12, 3),
    ),
    TransactionItem(
      id: 't_dec_6',
      title: 'Farmácia Pague Menos',
      category: 'Saúde',
      amountCents: 9490,
      type: TransactionType.expense,
      paymentMethod: 'Débito',
      accountId: 'acc_nubank',
      date: DateTime(2026, 12, 2),
    ),
    TransactionItem(
      id: 't_dec_7',
      title: 'Aporte Reserva de Emergência',
      category: 'Transferência',
      amountCents: 50000,
      type: TransactionType.transfer,
      paymentMethod: 'Transferência',
      accountId: 'acc_nubank',
      destinationAccountId: 'acc_inter',
      date: DateTime(2026, 12, 5),
    ),
    // November 2026
    TransactionItem(
      id: 't_nov_1',
      title: 'Salário Mensal',
      category: 'Salário',
      amountCents: 480000,
      type: TransactionType.income,
      paymentMethod: 'Pix',
      accountId: 'acc_nubank',
      date: DateTime(2026, 11, 5),
    ),
    TransactionItem(
      id: 't_nov_2',
      title: 'Aluguel Apartamento',
      category: 'Moradia',
      amountCents: 135000,
      type: TransactionType.expense,
      paymentMethod: 'Pix',
      accountId: 'acc_nubank',
      date: DateTime(2026, 11, 5),
    ),
    TransactionItem(
      id: 't_nov_3',
      title: 'Mercado e Feira',
      category: 'Alimentação',
      amountCents: 69000,
      type: TransactionType.expense,
      paymentMethod: 'Débito',
      accountId: 'acc_nubank',
      date: DateTime(2026, 11, 16),
    ),
    TransactionItem(
      id: 't_nov_4',
      title: 'Transporte e Gasolina',
      category: 'Transporte',
      amountCents: 24000,
      type: TransactionType.expense,
      paymentMethod: 'Pix',
      accountId: 'acc_nubank',
      date: DateTime(2026, 11, 20),
    ),
    TransactionItem(
      id: 't_nov_5',
      title: 'Jantar & Cinema',
      category: 'Lazer',
      amountCents: 17500,
      type: TransactionType.expense,
      paymentMethod: 'Débito',
      accountId: 'acc_nubank',
      date: DateTime(2026, 11, 24),
    ),
    TransactionItem(
      id: 't_nov_6',
      title: 'Pagamento Fatura Nubank 11/2026',
      category: 'Fatura de Cartão',
      amountCents: 45000,
      type: TransactionType.invoicePayment,
      paymentMethod: 'Saldo em Conta',
      accountId: 'acc_nubank',
      linkedInvoiceKey: 'card_nubank_2026_11',
      date: DateTime(2026, 11, 10),
    ),
    // October 2026
    TransactionItem(
      id: 't_oct_1',
      title: 'Salário Mensal',
      category: 'Salário',
      amountCents: 480000,
      type: TransactionType.income,
      paymentMethod: 'Pix',
      accountId: 'acc_nubank',
      date: DateTime(2026, 10, 5),
    ),
    TransactionItem(
      id: 't_oct_2',
      title: 'Aluguel + Condomínio',
      category: 'Moradia',
      amountCents: 135000,
      type: TransactionType.expense,
      paymentMethod: 'Pix',
      accountId: 'acc_nubank',
      date: DateTime(2026, 10, 5),
    ),
    TransactionItem(
      id: 't_oct_3',
      title: 'Alimentação Outubro',
      category: 'Alimentação',
      amountCents: 61000,
      type: TransactionType.expense,
      paymentMethod: 'Débito',
      accountId: 'acc_nubank',
      date: DateTime(2026, 10, 18),
    ),
    TransactionItem(
      id: 't_oct_4',
      title: 'Curso Técnico & Livros',
      category: 'Educação',
      amountCents: 28900,
      type: TransactionType.expense,
      paymentMethod: 'Pix',
      accountId: 'acc_inter',
      date: DateTime(2026, 10, 22),
    ),
    // September 2026 (Q3)
    TransactionItem(
      id: 't_sep_1',
      title: 'Salário Mensal',
      category: 'Salário',
      amountCents: 460000,
      type: TransactionType.income,
      paymentMethod: 'Pix',
      accountId: 'acc_nubank',
      date: DateTime(2026, 9, 5),
    ),
    TransactionItem(
      id: 't_sep_2',
      title: 'Despesas Moradia Setembro',
      category: 'Moradia',
      amountCents: 132000,
      type: TransactionType.expense,
      paymentMethod: 'Pix',
      accountId: 'acc_nubank',
      date: DateTime(2026, 9, 6),
    ),
    TransactionItem(
      id: 't_sep_3',
      title: 'Supermercado Setembro',
      category: 'Alimentação',
      amountCents: 58000,
      type: TransactionType.expense,
      paymentMethod: 'Débito',
      accountId: 'acc_nubank',
      date: DateTime(2026, 9, 15),
    ),
  ];

  final List<RecurringRule> recurringRules = [
    RecurringRule(
      id: 'r_internet',
      title: 'Internet Fibra 600Mb',
      amountCents: 10990,
      dueDay: 10,
      category: 'Moradia',
      accountId: 'acc_nubank',
    ),
    RecurringRule(
      id: 'r_energy',
      title: 'Energia Elétrica (Neoenergia)',
      amountCents: 18500,
      dueDay: 14,
      category: 'Moradia',
      accountId: 'acc_nubank',
    ),
    RecurringRule(
      id: 'r_gym',
      title: 'Academia Smart',
      amountCents: 11990,
      dueDay: 18,
      category: 'Saúde',
      accountId: 'acc_nubank',
    ),
  ];

  final List<BillObligation> billObligations = [
    BillObligation(
      id: 'b_dec_1',
      ruleId: 'r_internet',
      title: 'Internet Fibra 600Mb',
      amountCents: 10990,
      dueDate: DateTime(2026, 12, 10),
      category: 'Moradia',
      accountId: 'acc_nubank',
      status: BillStatus.pending,
    ),
    BillObligation(
      id: 'b_dec_2',
      ruleId: 'r_energy',
      title: 'Energia Elétrica (Neoenergia)',
      amountCents: 18500,
      dueDate: DateTime(2026, 12, 14),
      category: 'Moradia',
      accountId: 'acc_nubank',
      status: BillStatus.pending,
    ),
    BillObligation(
      id: 'b_dec_3',
      title: 'IPTU Parcela Final',
      amountCents: 14200,
      dueDate: DateTime(2026, 12, 2),
      category: 'Moradia',
      accountId: 'acc_nubank',
      status: BillStatus.overdue,
    ),
  ];

  final List<AgendaEvent> agendaEvents = [
    AgendaEvent(
      id: 'ev_1',
      title: 'Consulta Dentista',
      date: DateTime(2026, 12, 6),
      time: '14:30',
      description: 'Clínica Boa Viagem — levar exames',
    ),
    AgendaEvent(
      id: 'ev_2',
      title: 'Revisão Financeira Mensal',
      date: DateTime(2026, 12, 5),
      time: null,
      description: 'Conferir faturas e metas de dezembro',
      recurrence: 'Mensal',
    ),
  ];

  final List<TodoTask> tasks = [
    TodoTask(
      id: 'tk_1',
      title: 'Quitar parcela atrasada do IPTU',
      description: 'Pagar pelo app do Nubank',
      priority: 'Alta',
      dueDate: DateTime(2026, 12, 5),
      notifyTime: '15:30',
      linkedBillId: 'b_dec_3',
    ),
    TodoTask(
      id: 'tk_2',
      title: 'Separar notas fiscais do freelance',
      description: 'Organizar pasta contábil',
      priority: 'Média',
      dueDate: DateTime(2026, 12, 6),
      notifyTime: null,
    ),
  ];

  // ==================== BUSINESS LOGIC & COMPUTED GETTERS ====================

  String accountName(String accountId) {
    final acc = accounts.where((a) => a.id == accountId).firstOrNull;
    return acc?.name ?? 'Conta';
  }

  String cardName(String? cardId) {
    if (cardId == null) return '';
    final c = creditCards.where((x) => x.id == cardId).firstOrNull;
    return c?.name ?? 'Cartão';
  }

  /// Calculates real cash balance of a specific account (Rule 6.4 & 9.2).
  /// Card purchases do NOT deduct cash until the invoice is paid (`invoicePayment`).
  int accountBalanceCents(String accountId) {
    final acc = accounts.where((a) => a.id == accountId).firstOrNull;
    if (acc == null) return 0;

    var balance = acc.initialBalanceCents;
    for (final t in transactions) {
      if (t.type == TransactionType.income && t.accountId == accountId) {
        balance += t.amountCents;
      } else if (t.type == TransactionType.expense &&
          t.accountId == accountId &&
          t.creditCardId == null) {
        balance -= t.amountCents;
      } else if (t.type == TransactionType.invoicePayment && t.accountId == accountId) {
        balance -= t.amountCents;
      } else if (t.type == TransactionType.transfer) {
        if (t.accountId == accountId) balance -= t.amountCents;
        if (t.destinationAccountId == accountId) balance += t.amountCents;
      }
    }
    return balance;
  }

  int get consolidatedBalanceCents => accounts
      .where((a) => a.isActive)
      .fold(0, (sum, a) => sum + accountBalanceCents(a.id));

  double get currentBalance => consolidatedBalanceCents / 100.0;

  /// Effective incomes in a given year/month (excludes transfers!).
  int incomeForMonthCents(int year, int month) {
    return transactions
        .where((t) =>
            t.type == TransactionType.income &&
            t.date.year == year &&
            t.date.month == month)
        .fold(0, (sum, t) => sum + t.amountCents);
  }

  /// Consumption expenses in a given year/month (Rule 6.2: includes direct expenses + card installments of that month; NEVER double-counts invoicePayment or transfers!).
  int consumptionExpenseForMonthCents(int year, int month) {
    final direct = transactions
        .where((t) =>
            t.type == TransactionType.expense &&
            t.creditCardId == null &&
            t.date.year == year &&
            t.date.month == month)
        .fold(0, (sum, t) => sum + t.amountCents);

    final cardInst = cardInstallments
        .where((i) => i.invoiceYear == year && i.invoiceMonth == month)
        .fold(0, (sum, i) => sum + i.amountCents);

    return direct + cardInst;
  }

  Map<String, double> categoryExpensesForPeriod(List<({int year, int month})> months) {
    final map = <String, int>{};
    for (final ym in months) {
      for (final t in transactions.where((x) =>
          x.type == TransactionType.expense &&
          x.creditCardId == null &&
          x.date.year == ym.year &&
          x.date.month == ym.month)) {
        map[t.category] = (map[t.category] ?? 0) + t.amountCents;
      }
      for (final inst in cardInstallments.where(
          (i) => i.invoiceYear == ym.year && i.invoiceMonth == ym.month)) {
        map[inst.category] = (map[inst.category] ?? 0) + inst.amountCents;
      }
    }
    final sorted = map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return {for (final e in sorted) e.key: e.value / 100.0};
  }

  int get pendingObligationsCents => billObligations
      .where((b) =>
          !b.isIncome &&
          (b.status == BillStatus.pending || b.status == BillStatus.overdue))
      .fold(0, (sum, b) => sum + b.amountCents);

  List<CreditInvoiceSummary> get allInvoices {
    final grouped = <String, List<CardInstallmentItem>>{};
    for (final inst in cardInstallments) {
      grouped.putIfAbsent(inst.invoiceKey, () => []).add(inst);
    }
    final result = <CreditInvoiceSummary>[];
    for (final entry in grouped.entries) {
      final first = entry.value.first;
      final card = creditCards.where((c) => c.id == first.cardId).firstOrNull;
      if (card == null) continue;

      InvoiceStatus status = InvoiceStatus.open;
      if (_paidInvoiceKeys.contains(entry.key)) {
        status = InvoiceStatus.paid;
      } else if (first.invoiceYear < 2026 ||
          (first.invoiceYear == 2026 && first.invoiceMonth < 12) ||
          (first.invoiceYear == 2026 && first.invoiceMonth == 12 && 5 >= card.closingDay)) {
        status = InvoiceStatus.closed;
      }

      result.add(CreditInvoiceSummary(
        key: entry.key,
        card: card,
        year: first.invoiceYear,
        month: first.invoiceMonth,
        items: entry.value,
        status: status,
      ));
    }
    result.sort((a, b) {
      final cmpYear = a.year.compareTo(b.year);
      if (cmpYear != 0) return cmpYear;
      return a.month.compareTo(b.month);
    });
    return result;
  }

  int get openInvoicesCents => allInvoices
      .where((inv) => inv.status != InvoiceStatus.paid && inv.year == 2026 && inv.month == 12)
      .fold(0, (sum, inv) => sum + inv.totalCents);

  int availableCardLimitCents(String cardId) {
    final card = creditCards.where((c) => c.id == cardId).firstOrNull;
    if (card == null) return 0;
    final used = cardInstallments
        .where((i) => i.cardId == cardId && !_paidInvoiceKeys.contains(i.invoiceKey))
        .fold(0, (sum, i) => sum + i.amountCents);
    return card.limitCents - used;
  }

  /// Projected balance at month end (Section 11.1 / Rule 6.4).
  int get projectedBalanceCents =>
      consolidatedBalanceCents - pendingObligationsCents - openInvoicesCents;

  double get committedIncomePercentage {
    final decIncome = incomeForMonthCents(2026, 12);
    final denominator = decIncome > 0 ? decIncome : user.monthlyIncomeGoalCents;
    if (denominator <= 0) return 0;
    final committed = consumptionExpenseForMonthCents(2026, 12) + pendingObligationsCents;
    return ((committed / denominator) * 100.0).clamp(0.0, 999.0);
  }

  // ==================== MUTATIONS ====================

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
  }

  void updateProfile({required String name, required String email, required int goalCents, required bool allowFeedback}) {
    user
      ..name = name
      ..email = email
      ..monthlyIncomeGoalCents = goalCents
      ..allowAssistantTrainingFeedback = allowFeedback;
    notifyListeners();
  }

  void loginUser({required String name, required String email, bool guest = false}) {
    user = UserProfile(name: name, email: email, isGuest: guest);
    notifyListeners();
  }

  void updateNotificationPreferences(NotificationPreferences prefs) {
    notificationPrefs = prefs;
    notifyListeners();
  }

  void addAccount(AccountWallet wallet) {
    accounts.add(wallet);
    notifyListeners();
  }

  void toggleAccountActive(String id, bool active) {
    final acc = accounts.where((a) => a.id == id).firstOrNull;
    if (acc != null) {
      acc.isActive = active;
      notifyListeners();
    }
  }

  void addCategory(CategoryItem item) {
    categories.add(item);
    notifyListeners();
  }

  void addTransaction(TransactionItem item) {
    transactions.insert(0, item);
    notifyListeners();
  }

  void updateTransaction(TransactionItem updated) {
    final idx = transactions.indexWhere((t) => t.id == updated.id);
    if (idx != -1) {
      transactions[idx] = updated;
      notifyListeners();
    }
  }

  void deleteTransaction(String id) {
    transactions.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  /// Registers a credit card purchase and distributes installments across monthly invoices (RF-026, RF-027).
  void addCardPurchase({
    required String cardId,
    required String description,
    required String category,
    required int totalAmountCents,
    required int installments,
    required DateTime purchaseDate,
  }) {
    final card = creditCards.where((c) => c.id == cardId).firstOrNull;
    if (card == null || installments < 1) return;

    final purchaseId = 'pur_${DateTime.now().millisecondsSinceEpoch}';
    final baseInstallment = totalAmountCents ~/ installments;
    final remainder = totalAmountCents % installments;

    // If bought on or after closingDay, first installment goes to next month
    final monthOffset = purchaseDate.day >= card.closingDay ? 1 : 0;

    for (var i = 0; i < installments; i++) {
      final targetMonthDate = DateTime(purchaseDate.year, purchaseDate.month + monthOffset + i, 1);
      final instCents = i == 0 ? baseInstallment + remainder : baseInstallment;
      cardInstallments.add(CardInstallmentItem(
        id: '${purchaseId}_$i',
        purchaseId: purchaseId,
        cardId: cardId,
        description: installments > 1 ? '$description (${i + 1}/$installments)' : description,
        category: category,
        installmentNumber: i + 1,
        totalInstallments: installments,
        amountCents: instCents,
        competenceDate: purchaseDate,
        invoiceYear: targetMonthDate.year,
        invoiceMonth: targetMonthDate.month,
      ));
    }
    notifyListeners();
  }

  void addCreditCard(CreditCardItem card) {
    creditCards.add(card);
    notifyListeners();
  }

  /// Pays a credit card invoice without double-counting consumption expenses (RF-030, Rule 6.2).
  void payInvoice(CreditInvoiceSummary invoice, String paymentAccountId) {
    if (_paidInvoiceKeys.contains(invoice.key)) return;
    _paidInvoiceKeys.add(invoice.key);
    transactions.insert(
      0,
      TransactionItem(
        id: 'invpay_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Pagamento Fatura ${invoice.card.name} (${invoice.month.toString().padLeft(2, '0')}/${invoice.year})',
        category: 'Fatura de Cartão',
        amountCents: invoice.totalCents,
        type: TransactionType.invoicePayment,
        paymentMethod: 'Saldo em Conta',
        accountId: paymentAccountId,
        linkedInvoiceKey: invoice.key,
        date: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void addRecurringRule(RecurringRule rule, {bool generateNextObligation = true}) {
    recurringRules.add(rule);
    if (generateNextObligation && rule.isActive) {
      final now = DateTime(2026, 12, 5);
      final day = rule.dueDay.clamp(1, 28);
      final dueDate = DateTime(now.year, now.month, day);
      billObligations.add(BillObligation(
        id: 'bill_${DateTime.now().millisecondsSinceEpoch}',
        ruleId: rule.id,
        title: rule.title,
        amountCents: rule.amountCents,
        isIncome: rule.isIncome,
        dueDate: dueDate,
        category: rule.category,
        accountId: rule.accountId,
        status: dueDate.isBefore(now) ? BillStatus.overdue : BillStatus.pending,
      ));
    }
    notifyListeners();
  }

  void toggleRecurringRule(String id, bool active) {
    final idx = recurringRules.indexWhere((r) => r.id == id);
    if (idx != -1) {
      recurringRules[idx].isActive = active;
      notifyListeners();
    }
  }

  /// Marks an obligation as paid and creates the corresponding effective transaction (RF-023, Rule 6.1).
  void payObligation(String billId, String accountId) {
    final idx = billObligations.indexWhere((b) => b.id == billId);
    if (idx == -1) return;
    final bill = billObligations[idx];
    if (bill.status == BillStatus.paid) return;

    final txId = 'tx_bill_${DateTime.now().millisecondsSinceEpoch}';
    bill
      ..status = BillStatus.paid
      ..paidAt = DateTime.now()
      ..linkedTransactionId = txId;

    transactions.insert(
      0,
      TransactionItem(
        id: txId,
        title: bill.title,
        category: bill.category,
        amountCents: bill.amountCents,
        type: bill.isIncome ? TransactionType.income : TransactionType.expense,
        paymentMethod: 'Débito/Conta',
        accountId: accountId,
        date: DateTime.now(),
        notes: 'Liquidação de obrigação agendada',
      ),
    );
    notifyListeners();
  }

  void addBillObligation(BillObligation obligation) {
    billObligations.insert(0, obligation);
    notifyListeners();
  }

  void addEvent(AgendaEvent event) {
    agendaEvents.add(event);
    notifyListeners();
  }

  void deleteEvent(String id) {
    agendaEvents.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  void addTask(TodoTask task) {
    tasks.insert(0, task);
    notifyListeners();
  }

  void toggleTask(String id, bool done) {
    final idx = tasks.indexWhere((t) => t.id == id);
    if (idx != -1) {
      tasks[idx].isDone = done;
      notifyListeners();
    }
  }

  void deleteTask(String id) {
    tasks.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  void recordAssistantFeedback(AssistantFeedbackEntry entry) {
    if (!user.allowAssistantTrainingFeedback) return;
    assistantFeedbackLog.insert(0, entry);
    notifyListeners();
  }

  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'exported_at': DateTime.now().toIso8601String(),
      'user': {'name': user.name, 'email': user.email},
      'accounts_count': accounts.length,
      'transactions_count': transactions.length,
      'obligations_count': billObligations.length,
      'cards_count': creditCards.length,
      'agenda_count': agendaEvents.length,
      'tasks_count': tasks.length,
      'assistant_feedback_count': assistantFeedbackLog.length,
    });
  }

  void clearAllRecords() {
    transactions.clear();
    cardInstallments.clear();
    recurringRules.clear();
    billObligations.clear();
    agendaEvents.clear();
    tasks.clear();
    for (final acc in accounts) {
      acc.initialBalanceCents = 0;
    }
    notifyListeners();
  }
}

final NexoStore nexoStore = NexoStore();
