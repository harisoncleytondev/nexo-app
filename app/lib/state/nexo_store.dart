import 'dart:convert';
import 'package:flutter/material.dart';

enum TransactionType { income, expense, invoicePayment }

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
    this.monthlyIncomeGoalCents = 600000,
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
    this.creditCardId,
    this.linkedInvoiceKey,
    required this.date,
    this.notes = '',
  });

  double get amount => amountCents / 100.0;
  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;
  bool get isInvoicePayment => type == TransactionType.invoicePayment;
}

class BillObligation {
  final String id;
  String title;
  int amountCents;
  DateTime dueDate;
  String category;
  bool isRecurring;
  int recurringDay;
  bool isActive;
  BillStatus status;
  DateTime? paidAt;
  String? linkedTransactionId;

  BillObligation({
    required this.id,
    required this.title,
    required this.amountCents,
    required this.dueDate,
    required this.category,
    this.isRecurring = false,
    this.recurringDay = 10,
    this.isActive = true,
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

  CreditCardItem({
    required this.id,
    required this.name,
    required this.limitCents,
    required this.closingDay,
    required this.dueDay,
  });

  double get limit => limitCents / 100.0;
}

class CardInstallmentItem {
  final String id;
  final String purchaseId;
  final String cardId;
  String description;
  String category;
  final int installmentNumber;
  final int totalInstallments;
  int amountCents;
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
  String recurrence;

  AgendaEvent({
    required this.id,
    required this.title,
    required this.date,
    this.time,
    this.description = '',
    this.recurrence = 'Nenhuma',
  });
}

class TodoTask {
  final String id;
  String title;
  String description;
  String priority;
  DateTime? dueDate;
  String? notifyTime;
  bool isDone;

  TodoTask({
    required this.id,
    required this.title,
    this.description = '',
    this.priority = 'Média',
    this.dueDate,
    this.notifyTime,
    this.isDone = false,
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
  int initialBalanceCents = 0;

  UserProfile user = UserProfile(
    name: 'Harison Cleyton',
    email: 'harison@nexo.app',
    monthlyIncomeGoalCents: 600000,
  );
  NotificationPreferences notificationPrefs = NotificationPreferences();

  final Set<String> _paidInvoiceKeys = {'card_nubank_2026_10', 'card_nubank_2026_11'};
  final List<AssistantFeedbackEntry> assistantFeedbackLog = [];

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
    ),
    CreditCardItem(
      id: 'card_inter',
      name: 'Inter Black',
      limitCents: 450000,
      closingDay: 18,
      dueDay: 25,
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
    TransactionItem(
      id: 't_dec_1',
      title: 'Salário Mensal',
      category: 'Salário',
      amountCents: 480000,
      type: TransactionType.income,
      paymentMethod: 'Pix',
      date: DateTime(2026, 12, 5),
    ),
    TransactionItem(
      id: 't_dec_2',
      title: 'Freelance API Go',
      category: 'Freelance',
      amountCents: 120000,
      type: TransactionType.income,
      paymentMethod: 'Pix',
      date: DateTime(2026, 12, 3),
    ),
    TransactionItem(
      id: 't_dec_3',
      title: 'Aluguel Apartamento',
      category: 'Moradia',
      amountCents: 135000,
      type: TransactionType.expense,
      paymentMethod: 'Pix',
      date: DateTime(2026, 12, 5),
    ),
    TransactionItem(
      id: 't_dec_4',
      title: 'Supermercado São José',
      category: 'Alimentação',
      amountCents: 34250,
      type: TransactionType.expense,
      paymentMethod: 'Débito',
      date: DateTime(2026, 12, 4),
    ),
    TransactionItem(
      id: 't_dec_5',
      title: 'Uber + Combustível',
      category: 'Transporte',
      amountCents: 18500,
      type: TransactionType.expense,
      paymentMethod: 'Pix',
      date: DateTime(2026, 12, 3),
    ),
    TransactionItem(
      id: 't_dec_6',
      title: 'Farmácia Pague Menos',
      category: 'Saúde',
      amountCents: 9490,
      type: TransactionType.expense,
      paymentMethod: 'Débito',
      date: DateTime(2026, 12, 2),
    ),
    TransactionItem(
      id: 't_nov_1',
      title: 'Salário Mensal',
      category: 'Salário',
      amountCents: 480000,
      type: TransactionType.income,
      paymentMethod: 'Pix',
      date: DateTime(2026, 11, 5),
    ),
    TransactionItem(
      id: 't_nov_2',
      title: 'Aluguel Apartamento',
      category: 'Moradia',
      amountCents: 135000,
      type: TransactionType.expense,
      paymentMethod: 'Pix',
      date: DateTime(2026, 11, 5),
    ),
    TransactionItem(
      id: 't_nov_3',
      title: 'Mercado e Feira',
      category: 'Alimentação',
      amountCents: 69000,
      type: TransactionType.expense,
      paymentMethod: 'Débito',
      date: DateTime(2026, 11, 16),
    ),
    TransactionItem(
      id: 't_nov_4',
      title: 'Transporte e Gasolina',
      category: 'Transporte',
      amountCents: 24000,
      type: TransactionType.expense,
      paymentMethod: 'Pix',
      date: DateTime(2026, 11, 20),
    ),
    TransactionItem(
      id: 't_nov_5',
      title: 'Jantar & Cinema',
      category: 'Lazer',
      amountCents: 17500,
      type: TransactionType.expense,
      paymentMethod: 'Débito',
      date: DateTime(2026, 11, 24),
    ),
    TransactionItem(
      id: 't_nov_6',
      title: 'Pagamento Fatura Nubank 11/2026',
      category: 'Fatura de Cartão',
      amountCents: 45000,
      type: TransactionType.invoicePayment,
      paymentMethod: 'Saldo Nexo',
      linkedInvoiceKey: 'card_nubank_2026_11',
      date: DateTime(2026, 11, 10),
    ),
    TransactionItem(
      id: 't_oct_1',
      title: 'Salário Mensal',
      category: 'Salário',
      amountCents: 480000,
      type: TransactionType.income,
      paymentMethod: 'Pix',
      date: DateTime(2026, 10, 5),
    ),
    TransactionItem(
      id: 't_oct_2',
      title: 'Aluguel + Condomínio',
      category: 'Moradia',
      amountCents: 135000,
      type: TransactionType.expense,
      paymentMethod: 'Pix',
      date: DateTime(2026, 10, 5),
    ),
    TransactionItem(
      id: 't_oct_3',
      title: 'Alimentação Outubro',
      category: 'Alimentação',
      amountCents: 61000,
      type: TransactionType.expense,
      paymentMethod: 'Débito',
      date: DateTime(2026, 10, 18),
    ),
    TransactionItem(
      id: 't_oct_4',
      title: 'Curso Técnico & Livros',
      category: 'Educação',
      amountCents: 28900,
      type: TransactionType.expense,
      paymentMethod: 'Pix',
      date: DateTime(2026, 10, 22),
    ),
  ];

  final List<BillObligation> billObligations = [
    BillObligation(
      id: 'b_dec_1',
      title: 'Internet Fibra 600Mb',
      amountCents: 10990,
      dueDate: DateTime(2026, 12, 10),
      category: 'Moradia',
      isRecurring: true,
      recurringDay: 10,
      status: BillStatus.pending,
    ),
    BillObligation(
      id: 'b_dec_2',
      title: 'Energia Elétrica (Neoenergia)',
      amountCents: 18500,
      dueDate: DateTime(2026, 12, 14),
      category: 'Moradia',
      isRecurring: true,
      recurringDay: 14,
      status: BillStatus.pending,
    ),
    BillObligation(
      id: 'b_dec_3',
      title: 'IPTU Parcela Final',
      amountCents: 14200,
      dueDate: DateTime(2026, 12, 2),
      category: 'Moradia',
      isRecurring: false,
      recurringDay: 2,
      status: BillStatus.overdue,
    ),
    BillObligation(
      id: 'b_dec_4',
      title: 'Academia Smart',
      amountCents: 11990,
      dueDate: DateTime(2026, 12, 18),
      category: 'Saúde',
      isRecurring: true,
      recurringDay: 18,
      isActive: false,
      status: BillStatus.pending,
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
      description: 'Pagar pelo app do banco',
      priority: 'Alta',
      dueDate: DateTime(2026, 12, 5),
      notifyTime: '15:30',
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

  // ==================== UNIFIED BALANCE & BUSINESS LOGIC ====================

  /// Single unified balance managed 100% by the application.
  int get unifiedBalanceCents {
    var balance = initialBalanceCents;
    for (final t in transactions) {
      if (t.type == TransactionType.income) {
        balance += t.amountCents;
      } else if (t.type == TransactionType.expense && t.creditCardId == null) {
        balance -= t.amountCents;
      } else if (t.type == TransactionType.invoicePayment) {
        balance -= t.amountCents;
      }
    }
    return balance;
  }

  double get currentBalance => unifiedBalanceCents / 100.0;

  int incomeForMonthCents(int year, int month) {
    return transactions
        .where((t) =>
            t.type == TransactionType.income &&
            t.date.year == year &&
            t.date.month == month)
        .fold(0, (sum, t) => sum + t.amountCents);
  }

  /// Consumption expenses in a given month (direct expenses + card installments of that month; never double counts invoicePayment!).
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
          b.isActive &&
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

  int get projectedBalanceCents =>
      unifiedBalanceCents - pendingObligationsCents - openInvoicesCents;

  // ==================== FULL CRUD MUTATIONS ====================

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
  }

  void setInitialBalanceCents(int cents) {
    initialBalanceCents = cents;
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

  void addCategory(CategoryItem item) {
    categories.add(item);
    notifyListeners();
  }

  // Transactions CRUD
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

  // Credit Cards & Invoices CRUD
  void addCreditCard(CreditCardItem card) {
    creditCards.add(card);
    notifyListeners();
  }

  void updateCreditCard(CreditCardItem updated) {
    final idx = creditCards.indexWhere((c) => c.id == updated.id);
    if (idx != -1) {
      creditCards[idx] = updated;
      notifyListeners();
    }
  }

  void deleteCreditCard(String cardId) {
    creditCards.removeWhere((c) => c.id == cardId);
    cardInstallments.removeWhere((i) => i.cardId == cardId);
    notifyListeners();
  }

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

  void updateInstallment(String id, {required String description, required String category, required int amountCents}) {
    final idx = cardInstallments.indexWhere((i) => i.id == id);
    if (idx != -1) {
      cardInstallments[idx]
        ..description = description
        ..category = category
        ..amountCents = amountCents;
      notifyListeners();
    }
  }

  void deleteInstallment(String id) {
    cardInstallments.removeWhere((i) => i.id == id);
    notifyListeners();
  }

  void deleteInvoice(String invoiceKey) {
    cardInstallments.removeWhere((i) => i.invoiceKey == invoiceKey);
    _paidInvoiceKeys.remove(invoiceKey);
    notifyListeners();
  }

  void payInvoice(CreditInvoiceSummary invoice) {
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
        paymentMethod: 'Saldo Nexo',
        linkedInvoiceKey: invoice.key,
        date: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  // Unified Bills & Recurring CRUD
  void addBillObligation(BillObligation obligation) {
    billObligations.insert(0, obligation);
    notifyListeners();
  }

  void updateBillObligation(BillObligation updated) {
    final idx = billObligations.indexWhere((b) => b.id == updated.id);
    if (idx != -1) {
      billObligations[idx] = updated;
      notifyListeners();
    }
  }

  void toggleBillActive(String id, bool active) {
    final idx = billObligations.indexWhere((b) => b.id == id);
    if (idx != -1) {
      billObligations[idx].isActive = active;
      notifyListeners();
    }
  }

  void deleteBillObligation(String id) {
    billObligations.removeWhere((b) => b.id == id);
    notifyListeners();
  }

  void payObligation(String billId) {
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
        type: TransactionType.expense,
        paymentMethod: 'Saldo Nexo',
        date: DateTime.now(),
        notes: 'Pagamento de conta a pagar',
      ),
    );
    notifyListeners();
  }

  // Agenda & Tasks CRUD
  void addEvent(AgendaEvent event) {
    agendaEvents.add(event);
    notifyListeners();
  }

  void updateEvent(AgendaEvent updated) {
    final idx = agendaEvents.indexWhere((e) => e.id == updated.id);
    if (idx != -1) {
      agendaEvents[idx] = updated;
      notifyListeners();
    }
  }

  void deleteEvent(String id) {
    agendaEvents.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  void addTask(TodoTask task) {
    tasks.insert(0, task);
    notifyListeners();
  }

  void updateTask(TodoTask updated) {
    final idx = tasks.indexWhere((t) => t.id == updated.id);
    if (idx != -1) {
      tasks[idx] = updated;
      notifyListeners();
    }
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
      'unified_balance_brl': currentBalance,
      'transactions_count': transactions.length,
      'obligations_count': billObligations.length,
      'cards_count': creditCards.length,
      'agenda_count': agendaEvents.length,
      'tasks_count': tasks.length,
    });
  }

  void clearAllRecords() {
    initialBalanceCents = 0;
    transactions.clear();
    cardInstallments.clear();
    billObligations.clear();
    agendaEvents.clear();
    tasks.clear();
    notifyListeners();
  }
}

final NexoStore nexoStore = NexoStore();
