import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_client.dart';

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

class CustomScheduleSlot {
  final String date; // YYYY-MM-DD
  final String time; // HH:MM

  const CustomScheduleSlot({required this.date, required this.time});

  Map<String, dynamic> toJson() => {'date': date, 'time': time};

  factory CustomScheduleSlot.fromJson(Map<String, dynamic> json) => CustomScheduleSlot(
        date: json['date'].toString(),
        time: json['time'].toString(),
      );
}

class AgendaEvent {
  final String id;
  String title;
  DateTime date;
  String? time;
  String description;
  String recurrence;
  List<CustomScheduleSlot> customSchedule;

  AgendaEvent({
    required this.id,
    required this.title,
    required this.date,
    this.time,
    this.description = '',
    this.recurrence = 'Nenhuma',
    this.customSchedule = const [],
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
  List<CustomScheduleSlot> customSchedule;

  TodoTask({
    required this.id,
    required this.title,
    this.description = '',
    this.priority = 'Média',
    this.dueDate,
    this.notifyTime,
    this.isDone = false,
    this.customSchedule = const [],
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
  final bool offlineMode;

  NexoStore({this.offlineMode = false});

  ThemeMode themeMode = ThemeMode.light;
  int initialBalanceCents = 0;
  bool isLoading = false;

  UserProfile user = UserProfile(
    name: 'Usuário',
    email: '',
    monthlyIncomeGoalCents: 600000,
  );
  NotificationPreferences notificationPrefs = NotificationPreferences();

  final Set<String> _paidInvoiceKeys = {};
  final List<AssistantFeedbackEntry> assistantFeedbackLog = [];
  final List<CategoryItem> categories = [];
  final List<CreditCardItem> creditCards = [];
  final List<CardInstallmentItem> cardInstallments = [];
  final List<TransactionItem> transactions = [];
  final List<BillObligation> billObligations = [];
  final List<AgendaEvent> agendaEvents = [];
  final List<TodoTask> tasks = [];

  // ==================== AUTH & HYDRATION ====================

  static const MethodChannel _storageChannel = MethodChannel('nexo/storage');

  Future<void> _persistToken(String? token) async {
    if (kIsWeb || (!Platform.isWindows && !Platform.isAndroid)) return;
    try {
      if (token == null || token.isEmpty) {
        await _storageChannel.invokeMethod('clearToken');
      } else {
        await _storageChannel.invokeMethod('saveToken', {'token': token});
      }
    } catch (_) {
      // Ignore in test environments without native channel.
    }
  }

  Future<bool> restoreSession() async {
    if (offlineMode || kIsWeb || (!Platform.isWindows && !Platform.isAndroid)) {
      return false;
    }
    try {
      final savedToken = await _storageChannel.invokeMethod<String>('getToken');
      if (savedToken == null || savedToken.isEmpty) return false;
      apiClient.token = savedToken;
      await loadAllFromBackend();
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        logout();
      } else {
        apiClient.token = null;
      }
      return false;
    } catch (_) {
      apiClient.token = null;
      return false;
    }
  }

  Future<void> authenticateLogin(String email, String password) async {
    final res = await apiClient.post('/auth/login', {
      'email': email,
      'password': password,
    }) as Map<String, dynamic>;
    final token = res['token'] as String;
    apiClient.token = token;
    await _persistToken(token);
    await loadAllFromBackend();
  }

  Future<void> authenticateRegister(String name, String email, String password) async {
    final res = await apiClient.post('/auth/register', {
      'name': name,
      'email': email,
      'password': password,
    }) as Map<String, dynamic>;
    final token = res['token'] as String;
    apiClient.token = token;
    await _persistToken(token);
    await loadAllFromBackend();
  }

  Timer? _syncTimer;
  bool _isSyncing = false;

  void startRealtimeSync() {
    if (offlineMode || apiClient.token == null) return;
    _syncTimer ??= Timer.periodic(const Duration(seconds: 12), (_) => syncSilently());
  }

  void stopRealtimeSync() {
    _syncTimer?.cancel();
    _syncTimer = null;
  }

  Future<void> syncSilently() async {
    if (offlineMode || apiClient.token == null || _isSyncing) return;
    _isSyncing = true;
    try {
      await loadAllFromBackend(silent: true);
    } catch (_) {
      // Ignore transient network errors during background sync.
    } finally {
      _isSyncing = false;
    }
  }

  void logout() {
    stopRealtimeSync();
    apiClient.token = null;
    _persistToken(null);
    initialBalanceCents = 0;
    categories.clear();
    creditCards.clear();
    cardInstallments.clear();
    transactions.clear();
    billObligations.clear();
    agendaEvents.clear();
    tasks.clear();
    _paidInvoiceKeys.clear();
    notifyListeners();
  }

  Future<void> loadAllFromBackend({bool silent = false}) async {
    if (offlineMode || apiClient.token == null) return;
    if (!silent) {
      isLoading = true;
      notifyListeners();
    }

    try {
      final data = await apiClient.get('/bootstrap') as Map<String, dynamic>;
      final u = data['user'] as Map<String, dynamic>;
      final np = data['notification_preferences'] as Map<String, dynamic>;

      user = UserProfile(
        name: u['name'] as String,
        email: u['email'] as String,
        isGuest: (u['is_guest'] as bool?) ?? false,
        monthlyIncomeGoalCents: (u['monthly_income_goal_cents'] as num).toInt(),
        allowAssistantTrainingFeedback: (u['allow_ai_feedback'] as bool?) ?? true,
      );
      initialBalanceCents = (u['initial_balance_cents'] as num).toInt();
      themeMode = switch (u['theme_mode'] as String?) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      };

      notificationPrefs = NotificationPreferences(
        enabled: (np['enabled'] as bool?) ?? true,
        defaultMorningTime: (np['default_morning_time'] as String?) ?? '06:00',
        daysBeforeDue: (np['days_before_due'] as num?)?.toInt() ?? 3,
        notifyOnDueDate: (np['notify_on_due_date'] as bool?) ?? true,
        notifyOverdue: (np['notify_overdue'] as bool?) ?? true,
      );

      categories
        ..clear()
        ..addAll((data['categories'] as List).map((e) => CategoryItem(
              id: e['id'] as String,
              name: e['name'] as String,
              isIncome: e['is_income'] as bool,
              colorValue: (e['color_value'] as num).toInt(),
            )));

      transactions
        ..clear()
        ..addAll((data['transactions'] as List).map((e) => TransactionItem(
              id: e['id'] as String,
              title: e['title'] as String,
              category: e['category'] as String,
              amountCents: (e['amount_cents'] as num).toInt(),
              type: switch (e['type']) {
                'income' => TransactionType.income,
                'invoicePayment' => TransactionType.invoicePayment,
                _ => TransactionType.expense,
              },
              paymentMethod: e['payment_method'] as String,
              creditCardId: e['credit_card_id'] as String?,
              linkedInvoiceKey: e['linked_invoice_key'] as String?,
              date: DateTime.parse(e['date'] as String),
              notes: (e['notes'] as String?) ?? '',
            )));

      billObligations
        ..clear()
        ..addAll((data['bills'] as List).map((e) => BillObligation(
              id: e['id'] as String,
              title: e['title'] as String,
              amountCents: (e['amount_cents'] as num).toInt(),
              dueDate: DateTime.parse(e['due_date'] as String),
              category: e['category'] as String,
              isRecurring: e['is_recurring'] as bool,
              recurringDay: (e['recurring_day'] as num).toInt(),
              isActive: e['is_active'] as bool,
              status: switch (e['status']) {
                'paid' => BillStatus.paid,
                'overdue' => BillStatus.overdue,
                'canceled' => BillStatus.canceled,
                _ => BillStatus.pending,
              },
              linkedTransactionId: e['linked_transaction_id'] as String?,
            )));

      final cardsData = data['cards'] as Map<String, dynamic>;
      creditCards
        ..clear()
        ..addAll((cardsData['cards'] as List).map((e) => CreditCardItem(
              id: e['id'] as String,
              name: e['name'] as String,
              limitCents: (e['limit_cents'] as num).toInt(),
              closingDay: (e['closing_day'] as num).toInt(),
              dueDay: (e['due_day'] as num).toInt(),
            )));

      cardInstallments
        ..clear()
        ..addAll((cardsData['installments'] as List).map((e) => CardInstallmentItem(
              id: e['id'] as String,
              purchaseId: e['purchase_id'] as String,
              cardId: e['card_id'] as String,
              description: e['description'] as String,
              category: e['category'] as String,
              installmentNumber: (e['installment_number'] as num).toInt(),
              totalInstallments: (e['total_installments'] as num).toInt(),
              amountCents: (e['amount_cents'] as num).toInt(),
              competenceDate: DateTime.parse(e['competence_date'] as String),
              invoiceYear: (e['invoice_year'] as num).toInt(),
              invoiceMonth: (e['invoice_month'] as num).toInt(),
            )));

      _paidInvoiceKeys
        ..clear()
        ..addAll((cardsData['paid_invoice_keys'] as List).map((e) => e.toString()));

      agendaEvents
        ..clear()
        ..addAll((data['events'] as List).map((e) => AgendaEvent(
              id: e['id'] as String,
              title: e['title'] as String,
              date: DateTime.parse(e['date'] as String),
              time: e['time'] as String?,
              description: (e['description'] as String?) ?? '',
              recurrence: (e['recurrence'] as String?) ?? 'Nenhuma',
              customSchedule: ((e['custom_schedule'] as List?) ?? [])
                  .map((s) => CustomScheduleSlot.fromJson(s as Map<String, dynamic>))
                  .toList(),
            )));

      tasks
        ..clear()
        ..addAll((data['tasks'] as List).map((e) => TodoTask(
              id: e['id'] as String,
              title: e['title'] as String,
              description: (e['description'] as String?) ?? '',
              priority: (e['priority'] as String?) ?? 'Média',
              dueDate: e['due_date'] != null ? DateTime.parse(e['due_date'] as String) : null,
              notifyTime: e['notify_time'] as String?,
              isDone: (e['is_done'] as bool?) ?? false,
              customSchedule: ((e['custom_schedule'] as List?) ?? [])
                  .map((s) => CustomScheduleSlot.fromJson(s as Map<String, dynamic>))
                  .toList(),
            )));
    } finally {
      if (!silent) isLoading = false;
      notifyListeners();
    }
  }

  // ==================== UNIFIED BALANCE & BUSINESS LOGIC ====================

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
    final now = DateTime.now();
    for (final entry in grouped.entries) {
      final first = entry.value.first;
      final card = creditCards.where((c) => c.id == first.cardId).firstOrNull;
      if (card == null) continue;

      InvoiceStatus status = InvoiceStatus.open;
      if (_paidInvoiceKeys.contains(entry.key)) {
        status = InvoiceStatus.paid;
      } else if (first.invoiceYear < now.year ||
          (first.invoiceYear == now.year && first.invoiceMonth < now.month) ||
          (first.invoiceYear == now.year && first.invoiceMonth == now.month && now.day >= card.closingDay)) {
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

  int get openInvoicesCents {
    final now = DateTime.now();
    return allInvoices
        .where((inv) => inv.status != InvoiceStatus.paid && inv.year == now.year && inv.month == now.month)
        .fold(0, (sum, inv) => sum + inv.totalCents);
  }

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

  // ==================== FULL PERSISTENT CRUD MUTATIONS ====================

  String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    if (!offlineMode && apiClient.token != null) {
      final raw = switch (mode) {
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
        ThemeMode.light => 'light',
      };
      await apiClient.put('/me/theme', {'theme_mode': raw});
    }
  }

  Future<void> refreshSessionAndData() async {
    if (offlineMode || apiClient.token == null) return;
    try {
      final res = await apiClient.post('/auth/refresh') as Map<String, dynamic>;
      final newToken = res['token'] as String?;
      if (newToken != null && newToken.isNotEmpty) {
        apiClient.token = newToken;
        await _persistToken(newToken);
      }
    } catch (_) {
      // Keep current token if refresh fails transiently; loadAllFromBackend will surface auth errors if expired.
    }
    await loadAllFromBackend();
  }

  Future<void> setInitialBalanceCents(int cents) async {
    initialBalanceCents = cents;
    notifyListeners();
    if (!offlineMode) {
      await apiClient.put('/me/balance', {'initial_balance_cents': cents});
    }
  }

  Future<void> updateProfile({
    required String name,
    required String email,
    required int goalCents,
    required bool allowFeedback,
  }) async {
    user
      ..name = name
      ..email = email
      ..monthlyIncomeGoalCents = goalCents
      ..allowAssistantTrainingFeedback = allowFeedback;
    notifyListeners();
    if (!offlineMode) {
      await apiClient.put('/me', {
        'name': name,
        'email': email,
        'monthly_income_goal_cents': goalCents,
        'allow_ai_feedback': allowFeedback,
      });
    }
  }

  Future<void> updateNotificationPreferences(NotificationPreferences prefs) async {
    notificationPrefs = prefs;
    notifyListeners();
    if (!offlineMode) {
      await apiClient.put('/me/notifications', {
        'enabled': prefs.enabled,
        'default_morning_time': prefs.defaultMorningTime,
        'days_before_due': prefs.daysBeforeDue,
        'notify_on_due_date': prefs.notifyOnDueDate,
        'notify_overdue': prefs.notifyOverdue,
      });
    }
  }

  Future<void> addCategory(CategoryItem item) async {
    if (!offlineMode) {
      await apiClient.post('/categories', {
        'name': item.name,
        'is_income': item.isIncome,
        'color_value': item.colorValue,
      });
      await loadAllFromBackend();
      return;
    }
    categories.add(item);
    notifyListeners();
  }

  Future<void> deleteCategory(String id) async {
    if (!offlineMode) {
      await apiClient.delete('/categories/$id');
    }
    categories.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  // Transactions
  Future<void> addTransaction(TransactionItem item) async {
    if (!offlineMode) {
      final res = await apiClient.post('/transactions', {
        'title': item.title,
        'category': item.category,
        'amount_cents': item.amountCents,
        'type': item.isIncome ? 'income' : 'expense',
        'payment_method': item.paymentMethod,
        'date': _isoDate(item.date),
        'notes': item.notes,
      }) as Map<String, dynamic>;
      transactions.insert(
        0,
        TransactionItem(
          id: res['id'] as String,
          title: res['title'] as String,
          category: res['category'] as String,
          amountCents: (res['amount_cents'] as num).toInt(),
          type: item.type,
          paymentMethod: res['payment_method'] as String,
          date: DateTime.parse(res['date'] as String),
          notes: (res['notes'] as String?) ?? '',
        ),
      );
      notifyListeners();
      return;
    }
    transactions.insert(0, item);
    notifyListeners();
  }

  Future<void> updateTransaction(TransactionItem updated) async {
    if (!offlineMode) {
      await apiClient.put('/transactions/${updated.id}', {
        'title': updated.title,
        'category': updated.category,
        'amount_cents': updated.amountCents,
        'type': updated.isIncome ? 'income' : 'expense',
        'payment_method': updated.paymentMethod,
        'date': _isoDate(updated.date),
        'notes': updated.notes,
      });
      await loadAllFromBackend();
      return;
    }
    final idx = transactions.indexWhere((t) => t.id == updated.id);
    if (idx != -1) {
      transactions[idx] = updated;
      notifyListeners();
    }
  }

  Future<void> deleteTransaction(String id) async {
    transactions.removeWhere((t) => t.id == id);
    notifyListeners();
    if (!offlineMode) {
      await apiClient.delete('/transactions/$id');
    }
  }

  // Credit Cards & Invoices
  Future<void> addCreditCard(CreditCardItem card) async {
    if (!offlineMode) {
      await apiClient.post('/cards', {
        'name': card.name,
        'limit_cents': card.limitCents,
        'closing_day': card.closingDay,
        'due_day': card.dueDay,
      });
      await loadAllFromBackend();
      return;
    }
    creditCards.add(card);
    notifyListeners();
  }

  Future<void> updateCreditCard(CreditCardItem updated) async {
    if (!offlineMode) {
      await apiClient.put('/cards/${updated.id}', {
        'name': updated.name,
        'limit_cents': updated.limitCents,
        'closing_day': updated.closingDay,
        'due_day': updated.dueDay,
      });
      await loadAllFromBackend();
      return;
    }
    final idx = creditCards.indexWhere((c) => c.id == updated.id);
    if (idx != -1) {
      creditCards[idx] = updated;
      notifyListeners();
    }
  }

  Future<void> deleteCreditCard(String cardId) async {
    creditCards.removeWhere((c) => c.id == cardId);
    cardInstallments.removeWhere((i) => i.cardId == cardId);
    notifyListeners();
    if (!offlineMode) {
      await apiClient.delete('/cards/$cardId');
    }
  }

  Future<void> addCardPurchase({
    required String cardId,
    required String description,
    required String category,
    required int totalAmountCents,
    required int installments,
    required DateTime purchaseDate,
  }) async {
    if (!offlineMode) {
      await apiClient.post('/cards/$cardId/purchases', {
        'description': description,
        'category': category,
        'total_amount_cents': totalAmountCents,
        'installments': installments,
        'purchase_date': _isoDate(purchaseDate),
      });
      await loadAllFromBackend();
      return;
    }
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

  Future<void> updateInstallment(
    String id, {
    required String description,
    required String category,
    required int amountCents,
  }) async {
    if (!offlineMode) {
      await apiClient.put('/installments/$id', {
        'description': description,
        'category': category,
        'amount_cents': amountCents,
      });
      await loadAllFromBackend();
      return;
    }
    final idx = cardInstallments.indexWhere((i) => i.id == id);
    if (idx != -1) {
      cardInstallments[idx]
        ..description = description
        ..category = category
        ..amountCents = amountCents;
      notifyListeners();
    }
  }

  Future<void> deleteInstallment(String id) async {
    cardInstallments.removeWhere((i) => i.id == id);
    notifyListeners();
    if (!offlineMode) {
      await apiClient.delete('/installments/$id');
    }
  }

  Future<void> deleteInvoice(String invoiceKey) async {
    cardInstallments.removeWhere((i) => i.invoiceKey == invoiceKey);
    _paidInvoiceKeys.remove(invoiceKey);
    notifyListeners();
    if (!offlineMode) {
      await apiClient.delete('/invoices/$invoiceKey');
    }
  }

  Future<void> payInvoice(CreditInvoiceSummary invoice) async {
    if (_paidInvoiceKeys.contains(invoice.key)) return;
    if (!offlineMode) {
      await apiClient.post('/invoices/${invoice.key}/pay');
      await loadAllFromBackend();
      return;
    }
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

  // Bills
  Future<void> addBillObligation(BillObligation obligation) async {
    if (!offlineMode) {
      await apiClient.post('/bills', {
        'title': obligation.title,
        'amount_cents': obligation.amountCents,
        'due_date': _isoDate(obligation.dueDate),
        'category': obligation.category,
        'is_recurring': obligation.isRecurring,
        'recurring_day': obligation.recurringDay,
        'is_active': obligation.isActive,
        'status': obligation.status.name,
      });
      await loadAllFromBackend();
      return;
    }
    billObligations.insert(0, obligation);
    notifyListeners();
  }

  Future<void> updateBillObligation(BillObligation updated) async {
    if (!offlineMode) {
      await apiClient.put('/bills/${updated.id}', {
        'title': updated.title,
        'amount_cents': updated.amountCents,
        'due_date': _isoDate(updated.dueDate),
        'category': updated.category,
        'is_recurring': updated.isRecurring,
        'recurring_day': updated.recurringDay,
        'is_active': updated.isActive,
        'status': updated.status.name,
      });
      await loadAllFromBackend();
      return;
    }
    final idx = billObligations.indexWhere((b) => b.id == updated.id);
    if (idx != -1) {
      billObligations[idx] = updated;
      notifyListeners();
    }
  }

  Future<void> toggleBillActive(String id, bool active) async {
    final idx = billObligations.indexWhere((b) => b.id == id);
    if (idx != -1) {
      billObligations[idx].isActive = active;
      notifyListeners();
    }
    if (!offlineMode) {
      await apiClient.patch('/bills/$id/toggle', {'is_active': active});
    }
  }

  Future<void> deleteBillObligation(String id) async {
    billObligations.removeWhere((b) => b.id == id);
    notifyListeners();
    if (!offlineMode) {
      await apiClient.delete('/bills/$id');
    }
  }

  Future<void> payObligation(String billId) async {
    if (!offlineMode) {
      await apiClient.post('/bills/$billId/pay');
      await loadAllFromBackend();
      return;
    }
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
      ),
    );
    notifyListeners();
  }

  Future<void> unpayObligation(String billId) async {
    if (!offlineMode) {
      await apiClient.post('/bills/$billId/unpay');
      await loadAllFromBackend();
      return;
    }
    final idx = billObligations.indexWhere((b) => b.id == billId);
    if (idx == -1) return;
    final bill = billObligations[idx];
    if (bill.status != BillStatus.paid) return;
    if (bill.linkedTransactionId != null) {
      transactions.removeWhere((t) => t.id == bill.linkedTransactionId);
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    bill
      ..status = bill.dueDate.isBefore(today) ? BillStatus.overdue : BillStatus.pending
      ..paidAt = null
      ..linkedTransactionId = null;
    notifyListeners();
  }

  // Agenda & Tasks
  Future<void> addEvent(AgendaEvent event) async {
    if (!offlineMode) {
      await apiClient.post('/agenda/events', {
        'title': event.title,
        'date': _isoDate(event.date),
        'time': event.time,
        'description': event.description,
        'recurrence': event.recurrence,
        'custom_schedule': event.customSchedule.map((s) => s.toJson()).toList(),
      });
      await loadAllFromBackend();
      return;
    }
    agendaEvents.add(event);
    notifyListeners();
  }

  Future<void> updateEvent(AgendaEvent updated) async {
    if (!offlineMode) {
      await apiClient.put('/agenda/events/${updated.id}', {
        'title': updated.title,
        'date': _isoDate(updated.date),
        'time': updated.time,
        'description': updated.description,
        'recurrence': updated.recurrence,
        'custom_schedule': updated.customSchedule.map((s) => s.toJson()).toList(),
      });
      await loadAllFromBackend();
      return;
    }
    final idx = agendaEvents.indexWhere((e) => e.id == updated.id);
    if (idx != -1) {
      agendaEvents[idx] = updated;
      notifyListeners();
    }
  }

  Future<void> deleteEvent(String id) async {
    agendaEvents.removeWhere((e) => e.id == id);
    notifyListeners();
    if (!offlineMode) {
      await apiClient.delete('/agenda/events/$id');
    }
  }

  Future<void> addTask(TodoTask task) async {
    if (!offlineMode) {
      await apiClient.post('/tasks', {
        'title': task.title,
        'description': task.description,
        'priority': task.priority,
        'due_date': task.dueDate != null ? _isoDate(task.dueDate!) : null,
        'notify_time': task.notifyTime,
        'custom_schedule': task.customSchedule.map((s) => s.toJson()).toList(),
      });
      await loadAllFromBackend();
      return;
    }
    tasks.insert(0, task);
    notifyListeners();
  }

  Future<void> updateTask(TodoTask updated) async {
    if (!offlineMode) {
      await apiClient.put('/tasks/${updated.id}', {
        'title': updated.title,
        'description': updated.description,
        'priority': updated.priority,
        'due_date': updated.dueDate != null ? _isoDate(updated.dueDate!) : null,
        'notify_time': updated.notifyTime,
        'is_done': updated.isDone,
        'custom_schedule': updated.customSchedule.map((s) => s.toJson()).toList(),
      });
      await loadAllFromBackend();
      return;
    }
    final idx = tasks.indexWhere((t) => t.id == updated.id);
    if (idx != -1) {
      tasks[idx] = updated;
      notifyListeners();
    }
  }

  Future<void> toggleTask(String id, bool done) async {
    final idx = tasks.indexWhere((t) => t.id == id);
    if (idx != -1) {
      tasks[idx].isDone = done;
      notifyListeners();
    }
    if (!offlineMode) {
      await apiClient.patch('/tasks/$id/toggle', {'is_done': done});
    }
  }

  Future<void> deleteTask(String id) async {
    tasks.removeWhere((t) => t.id == id);
    notifyListeners();
    if (!offlineMode) {
      await apiClient.delete('/tasks/$id');
    }
  }

  Future<void> recordAssistantFeedback(AssistantFeedbackEntry entry) async {
    if (!user.allowAssistantTrainingFeedback) return;
    assistantFeedbackLog.insert(0, entry);
    notifyListeners();
    if (!offlineMode) {
      await apiClient.post('/assistant/feedback', {
        'original_text': entry.originalText,
        'corrected_intent': entry.correctedIntent,
        'corrected_category': entry.correctedCategory,
        'corrected_amount_cents': entry.correctedAmountCents,
      });
    }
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

  Future<void> clearAllRecords() async {
    initialBalanceCents = 0;
    transactions.clear();
    cardInstallments.clear();
    billObligations.clear();
    agendaEvents.clear();
    tasks.clear();
    _paidInvoiceKeys.clear();
    notifyListeners();
    if (!offlineMode) {
      await apiClient.delete('/me/data');
    }
  }
}

final NexoStore nexoStore = NexoStore();
