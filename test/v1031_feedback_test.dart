// ignore_for_file: type=lint
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/pages/debts_page.dart';
import 'package:khoroch/pages/home_page.dart';
import 'package:khoroch/pages/settings_page.dart';
import 'package:khoroch/pages/suggestions_page.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v10.3.1 Salman feedback + toast fix.
void main() {
  test('leaf shapes gone, clean pill/rect everywhere', () {
    for (final r in [
      DTShape.button,
      DTShape.chip,
      DTShape.badge,
      DTShape.iconTile,
      DTShape.avatar,
      DTShape.squircle(46),
    ]) {
      expect(r.topLeft, r.topRight);
      expect(r.topLeft, r.bottomLeft);
      expect(r.topLeft, r.bottomRight);
    }
    final tokens = File('lib/theme/design_tokens.dart').readAsStringSync();
    expect(tokens.contains('leaf pill'), isFalse);
    expect(tokens.contains('squircle-leaf'), isFalse);
    // Category chips: cream/tan unselected bg, clean pill.
    final edit = File('lib/pages/edit_page.dart').readAsStringSync();
    expect(edit.contains(': ink.surface2'), isTrue);
  });

  test('AI box only field + button, plus orange, no greeting', () {
    final home = File('lib/pages/home_page.dart').readAsStringSync();
    expect(home.contains('home-greeting'), isFalse);
    expect(home.contains('Type it like you say it'), isFalse);
    expect(home.contains('Tap OK — then review'), isFalse);
    expect(home.contains('recentNotes.take(4)'), isFalse);
    expect(home.contains('ai-close-button'), isFalse);
    expect(home.contains("ValueKey('ai-expand-box')"), isTrue);
    expect(home.contains("ValueKey('ai-send-button')"), isTrue);
    // Plus button orange bg.
    final plus = home.indexOf("ValueKey('plus-floating-button')");
    expect(home.substring(plus, plus + 600).contains('color: ink.lime'),
        isTrue);
    // Calendar opens history page; no selected-day block on home.
    expect(home.contains('DayHistoryPage'), isTrue);
    expect(home.contains('No entries on this day.'), isFalse);
  });

  test('toast helper: persist false, auto-dismiss, swipe/tap', () {
    final kit = File('lib/widgets/kit.dart').readAsStringSync();
    expect(kit.contains('persist: false'), isTrue);
    expect(kit.contains('clearSnackBars'), isTrue);
    expect(kit.contains('DismissDirection.horizontal'), isTrue);
    expect(kit.contains('hideCurrentSnackBar'), isTrue);
    // No page builds its own SnackBar anymore.
    for (final f in Directory('lib/pages').listSync().whereType<File>()) {
      expect(f.readAsStringSync().contains('showSnackBar'), isFalse,
          reason: f.path);
    }
  });

  testWidgets('toast auto-dismisses and tap dismisses', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showBakshoToast(context, 'Saved', onUndo: () {}),
            child: const Text('show'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('show'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Saved'), findsOneWidget);
    final bar = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(bar.persist, isFalse);
    expect(bar.duration, const Duration(seconds: 5));
    // Auto-dismiss after duration + exit animation.
    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.text('Saved'), findsNothing);
    // Tap dismiss.
    await tester.tap(find.text('show'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Saved'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800)); await tester.tap(find.byKey(const ValueKey('baksho-toast-close')));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('Saved'), findsNothing);
  });

  test('partial settle both directions, direction-safe', () async {
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    final now = DateTime.now();
    Debt d(String id, double amt, DebtDirection dir) => Debt(
        id: id,
        person: 'Rahim',
        amount: amt,
        direction: dir,
        note: '',
        date: now,
        createdAt: now);
    await store.addDebt(d('a', 1000, DebtDirection.owedToMe));
    await store.addDebt(d('b', 800, DebtDirection.iOwe));
    // Receive part of what Rahim owes.
    final got = await store.settlePartial('Rahim', 300,
        direction: DebtDirection.owedToMe);
    expect(got, 300);
    expect(store.totalOwedToMe, 700);
    expect(store.totalIOwe, 800); // other direction untouched
    // Pay part of what I owe.
    final paid =
        await store.settlePartial('Rahim', 500, direction: DebtDirection.iOwe);
    expect(paid, 500);
    expect(store.totalIOwe, 300);
    expect(store.totalOwedToMe, 700);
    // Overpay clamps.
    final clamped = await store.settlePartial('Rahim', 9999,
        direction: DebtDirection.iOwe);
    expect(clamped, 300);
    expect(store.totalIOwe, 0);
  });

  testWidgets('debts card shows Pay part / Receive part', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    final now = DateTime.now();
    await store.addDebt(Debt(
        id: 'a',
        person: 'Rahim',
        amount: 1000,
        direction: DebtDirection.owedToMe,
        note: '',
        date: now,
        createdAt: now));
    await store.addDebt(Debt(
        id: 'b',
        person: 'Karim',
        amount: 800,
        direction: DebtDirection.iOwe,
        note: '',
        date: now,
        createdAt: now));
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: DebtsPage(store: store),
    ));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Receive part'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Pay part'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Pay part'), findsOneWidget);
    // Open partial dialog, amount field present.
    await tester.tap(find.text('Pay part'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('partial-settle-amount')),
        findsOneWidget);
    await tester.enterText(
        find.byKey(const ValueKey('partial-settle-amount')), '200');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Remaining after this'), findsOneWidget);
    await tester.tap(find.text('Pay'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(store.totalIOwe, 600);
  });

  testWidgets('calendar date tap opens history page', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    SeenNew.instance.debugReset();
    final store = Store();
    await store.load();
    store.onboarded = true;
    final now = DateTime.now();
    await store.addExpense(Expense(
        id: 'e1',
        amount: 50,
        categoryId: 'food',
        note: 'Cha',
        date: now,
        createdAt: now));
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: HomePage(store: store),
    ));
    await tester.pump(const Duration(milliseconds: 900));
    // No greeting, no today-details block at homepage bottom.
    expect(find.byKey(const ValueKey('home-greeting')), findsNothing);
    await tester.scrollUntilVisible(find.text('Calendar'), 400,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('No entries on this day.'), findsNothing);
    // Tap today's date cell.
    await tester.tap(find.text('${now.day}').last);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Cha'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('credit card shows Salman photo', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    SeenNew.instance.debugReset();
    final store = Store();
    await store.load();
    store.onboarded = true;
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: SettingsPage(store: store),
    ));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('credit-card')), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const ValueKey('credit-photo')), findsOneWidget);
    expect(find.text('Naimur\nRahman'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('suggestions super minimal, no clutter', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    final now = DateTime.now();
    await store.addExpense(Expense(
        id: 'e1',
        amount: 2000,
        categoryId: 'food',
        note: 'Biriyani',
        date: now,
        createdAt: now));
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: SuggestionsPage(store: store),
    ));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('AI Suggestions'), findsOneWidget);
    expect(find.text('This month at a glance'), findsNothing);
    expect(find.byType(NewBadge), findsNothing);
    expect(find.textContaining('simple rule'), findsNothing);
    expect(find.textContaining('Cut Food'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('floating menu clearance on shell pages', () {
    expect(DTSpacing.floatingClearance, greaterThanOrEqualTo(128));
    for (final f in [
      'lib/pages/categories_page.dart',
      'lib/pages/debts_page.dart',
      'lib/pages/stats_page.dart',
      'lib/pages/settings_page.dart',
      'lib/pages/suggestions_page.dart',
    ]) {
      expect(File(f).readAsStringSync().contains('floatingClearance'),
          isTrue,
          reason: f);
    }
  });
}
