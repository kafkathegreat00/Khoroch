// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/pages/categories_page.dart';
import 'package:khoroch/pages/home_page.dart';
import 'package:khoroch/pages/lock_page.dart';
import 'package:khoroch/pages/suggestions_page.dart';
import 'package:khoroch/services/parser.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v7.1: plum/coral palette, editable AI review card, income,
/// Bangladesh wallets, categories page, NEW labels, credit.
void main() {
  Future<Store> seeded() async {
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    store.onboarded = true;
    await store.setBudget(10000);
    final now = DateTime.now();
    await store.addExpense(Expense(
        id: 'e1',
        amount: 36220,
        categoryId: 'mobile',
        note: 'Mobile',
        date: now,
        createdAt: now));
    return store;
  }

  Widget app(Store store) => MaterialApp(
        theme: khorochTheme(Brightness.light),
        home: HomePage(store: store),
      );

  test('income parsing: salary pelam, abbu dise', () {
    final a = parseLocallyAll('salary 20000 pelam');
    expect(a.single.isIncome, isTrue);
    expect(a.single.categoryId, 'salary');
    expect(a.single.amount, 20000);
    final b = parseLocallyAll('abbu 5000 dise');
    expect(b.single.isIncome, isTrue);
    expect(b.single.amount, 5000);
    final c = parseLocallyAll('cha 50');
    expect(c.single.isIncome, isFalse);
  });

  test('Bangladesh wallets recognised by AI parsing', () {
    expect(parseLocallyAll('bkash e 500 pathailam').single.wallet, 'bKash');
    expect(parseLocallyAll('nagad theke 1000 cash out').single.wallet, 'Nagad');
    expect(extractWallet('rocket e taka'), 'Rocket');
    expect(extractWallet('upay diye dilam'), 'Upay');
    expect(extractWallet('cellfin account'), 'CellFin');
    expect(
        walletOptions,
        containsAll([
          'Cash',
          'bKash',
          'Nagad',
          'Rocket',
          'Upay',
          'Tap',
          'CellFin',
          'Bank',
          'Card'
        ]));
  });

  test('income reflects in totals', () async {
    final store = await seeded();
    final now = DateTime.now();
    await store.addExpense(Expense(
        id: 'i1',
        amount: 20000,
        categoryId: 'salary',
        note: 'Salary',
        date: now,
        createdAt: now,
        isIncome: true));
    expect(store.monthIncome, 20000);
    expect(store.monthSpent, 36220);
    expect(store.monthTotal, 16220); // spent - income
    expect(store.monthByCategory.any((e) => e.key == 'salary'), isFalse);
  });

  testWidgets('review card is visible and editable before save',
      (tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = await seeded();
    await tester.pumpWidget(app(store));
    await tester.pump(const Duration(milliseconds: 700));

    // Hero stat does not wrap.
    expect(find.text('৳36,220'), findsWidgets);
    expect(find.byType(NewBadge), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('ai-round-button')));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.enterText(find.byType(TextField).first, 'cha 50 rickshaw 80');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('ai-review-card')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('ai-send-button')));
    await tester.pump(const Duration(milliseconds: 500));
    // Card visible with editable fields + Cancel, nothing saved yet.
    expect(find.byKey(const ValueKey('ai-review-card')), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.textContaining('Save all ৳130'), findsOneWidget);
    expect(store.expenses.length, 1);

    // Edit amount of first draft, then save.
    final amountFields = find
        .byWidgetPredicate((w) => w is TextField && w.controller?.text == '50');
    expect(amountFields, findsWidgets);
    await tester.enterText(amountFields.first, '60');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.byKey(const ValueKey('ai-save-all')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('ai-save-all')));
    await tester.pump(const Duration(milliseconds: 700));
    expect(store.expenses.length, 3);
  });

  testWidgets('income via AI bar saves as income', (tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = await seeded();
    await tester.pumpWidget(app(store));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.byKey(const ValueKey('ai-round-button')));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.enterText(find.byType(TextField).first, 'salary 20000 pelam');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('ai-review-card')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('ai-send-button')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Save income'), findsOneWidget);
    await tester.ensureVisible(find.textContaining('Save income'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.textContaining('Save income'));
    await tester.pump(const Duration(milliseconds: 700));
    expect(store.monthIncome, 20000);
  });

  testWidgets('categories page lists totals and opens detail', (tester) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = await seeded();
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: CategoriesPage(store: store),
    ));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Mobile'), findsWidgets);
    expect(find.text('Salary'), findsWidgets);
    expect(find.text('New category'), findsWidgets);
  });

  testWidgets('suggestions page from real data', (tester) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = await seeded();
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: SuggestionsPage(store: store),
    ));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('AI Suggestions'), findsOneWidget);
    expect(find.textContaining('Cut '), findsWidgets); // v10.3.1 minimal
  });

  test('PIN hashed, verify, remove', () async {
    final store = await seeded();
    await store.setPin('1234');
    expect(store.pinSet, isTrue);
    expect(store.verifyPin('1234'), isTrue);
    expect(store.verifyPin('9999'), isFalse);
    await store.removePin();
    expect(store.pinSet, isFalse);
  });

  testWidgets('lock page wrong then right PIN', (tester) async {
    final store = await seeded();
    await store.setPin('1234');
    var unlocked = false;
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: LockPage(store: store, onUnlocked: () => unlocked = true),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    for (final d in ['9', '9', '9', '9']) {
      await tester.tap(find.text(d).last);
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(find.textContaining('Wrong PIN'), findsOneWidget);
    expect(unlocked, isFalse);
    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.text(d).last);
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(unlocked, isTrue);
  });
}
