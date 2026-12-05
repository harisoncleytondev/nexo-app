import 'package:flutter_test/flutter_test.dart';
import 'package:nexo_app/main.dart';
import 'package:nexo_app/state/nexo_store.dart';

void main() {
  test('Paying a credit card invoice deducts unified balance without double counting consumption expense', () {
    final store = NexoStore();
    final openInvoice = store.allInvoices.firstWhere((inv) => inv.status != InvoiceStatus.paid);
    final beforeConsumption = store.consumptionExpenseForMonthCents(openInvoice.year, openInvoice.month);
    final beforeBalance = store.unifiedBalanceCents;

    store.payInvoice(openInvoice);

    expect(store.unifiedBalanceCents, equals(beforeBalance - openInvoice.totalCents));
    expect(store.consumptionExpenseForMonthCents(openInvoice.year, openInvoice.month), equals(beforeConsumption));
  });

  test('Paying a pending obligation marks it paid and reduces unified balance', () {
    final store = NexoStore();
    final pending = store.billObligations.firstWhere((b) => b.status == BillStatus.pending);
    final beforeBal = store.unifiedBalanceCents;

    store.payObligation(pending.id);

    expect(pending.status, equals(BillStatus.paid));
    expect(store.unifiedBalanceCents, equals(beforeBal - pending.amountCents));
  });

  test('Deleting a credit card removes the card and its installments', () {
    final store = NexoStore();
    final cardId = store.creditCards.first.id;
    store.deleteCreditCard(cardId);

    expect(store.creditCards.any((c) => c.id == cardId), isFalse);
    expect(store.cardInstallments.any((i) => i.cardId == cardId), isFalse);
  });

  testWidgets('WelcomeScreen renders Nexo entry actions', (WidgetTester tester) async {
    await tester.pumpWidget(const NexoApp());
    expect(find.text('Nexo'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Criar conta'), findsOneWidget);
  });
}
