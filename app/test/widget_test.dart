import 'package:flutter_test/flutter_test.dart';
import 'package:nexo_app/main.dart';
import 'package:nexo_app/state/nexo_store.dart';

void main() {
  test('Paying a credit card invoice deducts unified balance without double counting consumption expense', () async {
    final store = NexoStore(offlineMode: true);
    store.addCreditCard(CreditCardItem(
      id: 'card_1',
      name: 'Nubank',
      limitCents: 500000,
      closingDay: 5,
      dueDay: 12,
    ));
    await store.addCardPurchase(
      cardId: 'card_1',
      description: 'Monitor',
      category: 'Compras',
      totalAmountCents: 30000,
      installments: 1,
      purchaseDate: DateTime(2026, 12, 1),
    );
    final openInvoice = store.allInvoices.first;
    final beforeConsumption = store.consumptionExpenseForMonthCents(openInvoice.year, openInvoice.month);
    final beforeBalance = store.unifiedBalanceCents;

    await store.payInvoice(openInvoice);

    expect(store.unifiedBalanceCents, equals(beforeBalance - openInvoice.totalCents));
    expect(store.consumptionExpenseForMonthCents(openInvoice.year, openInvoice.month), equals(beforeConsumption));
  });

  test('Paying a pending obligation marks it paid and reduces unified balance', () async {
    final store = NexoStore(offlineMode: true);
    final bill = BillObligation(
      id: 'b1',
      title: 'Internet',
      amountCents: 10000,
      dueDate: DateTime(2026, 12, 10),
      category: 'Moradia',
    );
    await store.addBillObligation(bill);
    final beforeBal = store.unifiedBalanceCents;

    await store.payObligation(bill.id);

    expect(bill.status, equals(BillStatus.paid));
    expect(store.unifiedBalanceCents, equals(beforeBal - bill.amountCents));
  });

  test('Deleting a credit card removes the card and its installments', () async {
    final store = NexoStore(offlineMode: true);
    store.addCreditCard(CreditCardItem(
      id: 'card_del',
      name: 'Inter',
      limitCents: 300000,
      closingDay: 10,
      dueDay: 17,
    ));
    await store.addCardPurchase(
      cardId: 'card_del',
      description: 'Compra',
      category: 'Compras',
      totalAmountCents: 10000,
      installments: 2,
      purchaseDate: DateTime(2026, 12, 1),
    );
    await store.deleteCreditCard('card_del');

    expect(store.creditCards.any((c) => c.id == 'card_del'), isFalse);
    expect(store.cardInstallments.any((i) => i.cardId == 'card_del'), isFalse);
  });

  testWidgets('WelcomeScreen renders Nexo entry actions', (WidgetTester tester) async {
    await tester.pumpWidget(const NexoApp());
    expect(find.text('Nexo'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Criar conta'), findsOneWidget);
  });
}
