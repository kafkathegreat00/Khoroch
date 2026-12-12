// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/pages/home_page.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v7: totally new app — verdict home, dominant typed-AI bar with
/// review restate, icon-only nav, wallets, calendar daily totals.
void main() {
  Future<Store> seededStore() async {
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    store.onboarded = true;
    await store.setBudget(15000);
    final now = DateTime.now();
    await store.addExpense(Expense(
      id: 'e1',
      amount: 50,
      categoryId: 'food',
      note: 'Cha',
      date: now,
      createdAt: now,
    ));
    await store.addExpense(Expense(
      id: 'e2',
      amount: 80,
      categoryId: 'transport',
      note: 'Rickshaw',
      date: now,
      createdAt: now,
      wallet: 'bKash',
    ));
    return store;
  }

  void tallView(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Widget app(Store store) => MaterialApp(
        theme: khorochTheme(Brightness.light),
        home: HomePage(store: store),
      );

  testWidgets('verdict home: left to spend, AI bar, icon-only nav',
      (tester) async {
    tallView(tester);
    final store = await seededStore();
    await tester.pumpWidget(app(store));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('LEFT TO SPEND'), findsOneWidget);
    expect(find.text('LEFT TO SPEND'), findsOneWidget); // digit-roll odometer
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('Cha'), findsWidgets);
    // v9.1: round floating AI button; tap expands the text box.
    expect(find.byKey(const ValueKey('ai-round-button')), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byKey(const ValueKey('ai-round-button')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const ValueKey('ai-expand-box')), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.textContaining('Type in Bangla'), findsOneWidget);
    // v10.2: icon-only floating menu, no labels.
    expect(find.byKey(const ValueKey('floating-menu')), findsOneWidget);
    for (final label in ['Home', 'Debts', 'Insights', 'Categories', 'Settings']) {
      expect(find.text(label), findsNothing);
    }
    // Wallet chips with month totals.
    expect(find.textContaining('bKash'), findsWidgets);
    expect(find.textContaining('Cash'), findsWidgets);
  });

  testWidgets('OK click shows review restate with Save all total',
      (tester) async {
    final store = await seededStore();
    await tester.pumpWidget(app(store));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byKey(const ValueKey('ai-round-button')));
    await tester.pump(const Duration(milliseconds: 600));

    await tester.enterText(find.byType(TextField), 'cha 50 rickshaw 80');
    await tester.pump(const Duration(milliseconds: 400));
    // v10: no cards while typing, only after OK/send click.
    expect(find.byKey(const ValueKey('ai-review-card')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('ai-send-button')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Save all ৳130'), findsOneWidget);
  });

  testWidgets('empty home teaches the AI bar', (tester) async {
    tallView(tester);
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    store.onboarded = true;
    await tester.pumpWidget(app(store));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('SPENT THIS MONTH'), findsOneWidget);
    expect(find.text('Your expenses will show up here'), findsOneWidget);
    expect(find.text('Today'), findsWidgets);
    expect(find.text('Safe to use'), findsOneWidget);
  });
}
