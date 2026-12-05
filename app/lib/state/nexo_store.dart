import 'package:flutter/material.dart';

class TransactionItem {
  final String id;
  final String title;
  final String category;
  final double amount;
  final bool isIncome;
  final String paymentMethod;
  final String account;
  final DateTime date;
  final String notes;

  TransactionItem({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.isIncome,
    required this.paymentMethod,
    this.account = 'Nubank',
    required this.date,
    this.notes = '',
  });
}

class RecurringBill {
  final String id;
  final String title;
  final double amount;
  final int dueDay;
  bool isActive;

  RecurringBill({
    required this.id,
    required this.title,
    required this.amount,
    required this.dueDay,
    this.isActive = true,
  });
}

class AgendaEvent {
  final String id;
  final String title;
  final DateTime date;
  final String? time;
  final String description;

  AgendaEvent({
    required this.id,
    required this.title,
    required this.date,
    this.time,
    this.description = '',
  });
}

class TodoTask {
  final String id;
  final String title;
  final String priority;
  final String? notifyTime;
  bool isDone;

  TodoTask({
    required this.id,
    required this.title,
    this.priority = 'Média',
    this.notifyTime,
    this.isDone = false,
  });
}

class NexoStore extends ChangeNotifier {
  final List<TransactionItem> transactions = [
    TransactionItem(
      id: 't1',
      title: 'Salário',
      category: 'Salário',
      amount: 3500.00,
      isIncome: true,
      paymentMethod: 'Pix',
      date: DateTime(2026, 12, 5),
    ),
    TransactionItem(
      id: 't2',
      title: 'Restaurante',
      category: 'Alimentação',
      amount: 45.00,
      isIncome: false,
      paymentMethod: 'Débito',
      date: DateTime(2026, 12, 4),
    ),
    TransactionItem(
      id: 't3',
      title: 'Uber',
      category: 'Transporte',
      amount: 18.00,
      isIncome: false,
      paymentMethod: 'Pix',
      date: DateTime(2026, 12, 4),
    ),
    TransactionItem(
      id: 't4',
      title: 'Supermercado',
      category: 'Alimentação',
      amount: 120.00,
      isIncome: false,
      paymentMethod: 'Crédito',
      date: DateTime(2026, 11, 27),
    ),
    TransactionItem(
      id: 't5',
      title: 'Game Pass',
      category: 'Lazer',
      amount: 29.90,
      isIncome: false,
      paymentMethod: 'Crédito',
      date: DateTime(2026, 11, 26),
    ),
  ];

  final List<RecurringBill> recurringBills = [
    RecurringBill(id: 'b1', title: 'Internet', amount: 100.00, dueDay: 10, isActive: true),
    RecurringBill(id: 'b2', title: 'Aluguel', amount: 1200.00, dueDay: 5, isActive: true),
    RecurringBill(id: 'b3', title: 'Academia', amount: 99.00, dueDay: 15, isActive: false),
  ];

  final List<AgendaEvent> agendaEvents = [
    AgendaEvent(
      id: 'e1',
      title: 'Dentista',
      date: DateTime(2026, 12, 6),
      time: '14:30',
      description: 'Consulta de rotina',
    ),
    AgendaEvent(
      id: 'e2',
      title: 'Reunião do Projeto Nexo',
      date: DateTime(2026, 12, 7),
      time: null,
      description: 'Revisão de sprint',
    ),
  ];

  final List<TodoTask> tasks = [
    TodoTask(id: 'k1', title: 'Pagar fatura do cartão', priority: 'Alta', notifyTime: '15:00', isDone: false),
    TodoTask(id: 'k2', title: 'Comprar ração do cachorro', priority: 'Média', notifyTime: null, isDone: false),
  ];

  double get totalIncome => transactions
      .where((t) => t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get totalExpense => transactions
      .where((t) => !t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get currentBalance => totalIncome - totalExpense;

  Map<String, double> get expenseByCategory {
    final map = <String, double>{};
    for (final t in transactions.where((t) => !t.isIncome)) {
      map[t.category] = (map[t.category] ?? 0.0) + t.amount;
    }
    return map;
  }

  void addTransaction(TransactionItem item) {
    transactions.insert(0, item);
    notifyListeners();
  }

  void deleteTransaction(String id) {
    transactions.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  void toggleBill(String id, bool active) {
    final idx = recurringBills.indexWhere((b) => b.id == id);
    if (idx != -1) {
      recurringBills[idx].isActive = active;
      notifyListeners();
    }
  }

  void addBill(RecurringBill bill) {
    recurringBills.add(bill);
    notifyListeners();
  }

  void addEvent(AgendaEvent event) {
    agendaEvents.add(event);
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
}

final NexoStore nexoStore = NexoStore();
