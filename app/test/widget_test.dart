import 'package:flutter_test/flutter_test.dart';
import 'package:nexo_app/main.dart';
import 'package:nexo_app/state/nexo_store.dart';

void main() {
  test('Transfers between own accounts preserve consolidated balance and do not inflate income/expense', () {
    final store = NexoStore();
    final initialConsolidated = store.consolidatedBalanceCents;
    final initialDecIncome = store.incomeForMonthCents(2026, 12);
    final initialDecExpense = store.consumptionExpenseForMonthCents(2026, 12);

    store.addTransaction(TransactionItem(
      id: 'tx_transfer_test',
      title: 'Transferencia Teste',
      category: 'Transferência',
      amountCents: 25000,
      type: TransactionType.transfer,
      paymentMethod: 'Transferência',
      accountId: 'acc_nubank',
      destinationAccountId: 'acc_inter',
      date: DateTime(2026, 12, 5),
    ));

    expect(store.consolidatedBalanceCents, equals(initialConsolidated));
    expect(store.incomeForMonthCents(2026, 12), equals(initialDecIncome));
    expect(store.consumptionExpenseForMonthCents(2026, 12), equals(initialDecExpense));
  });

  test('Paying a credit card invoice deducts account balance without double counting consumption expense', () {
    final store = NexoStore();
    final openInvoice = store.allInvoices.firstWhere((inv) => inv.status != InvoiceStatus.paid);
    final beforeConsumption = store.consumptionExpenseForMonthCents(openInvoice.year, openInvoice.month);
    final beforeAccountBal = store.accountBalanceCents('acc_nubank');

    store.payInvoice(openInvoice, 'acc_nubank');

    expect(store.accountBalanceCents('acc_nubank'), equals(beforeAccountBal - openInvoice.totalCents));
    expect(store.consumptionExpenseForMonthCents(openInvoice.year, openInvoice.month), equals(beforeConsumption));
  });

  test('Paying a pending obligation marks it paid and reduces cash balance', () {
    final store = NexoStore();
    final pending = store.billObligations.firstWhere((b) => b.status == BillStatus.pending);
    final beforeBal = store.accountBalanceCents(pending.accountId);

    store.payObligation(pending.id, pending.accountId);

    expect(pending.status, equals(BillStatus.paid));
    expect(store.accountBalanceCents(pending.accountId), equals(beforeBal - pending.amountCents));
  });

  testWidgets('WelcomeScreen renders Nexo entry actions', (WidgetTester tester) async {
    await tester.pumpWidget(const NexoApp());
    expect(find.text('Nexo'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Criar conta'), findsOneWidget);
  });
}
