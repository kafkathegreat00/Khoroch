// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/pages/home_page.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Round floating AI button + expand box; v10.1 palette and
/// OK-button-before-cards flow.
void main() {
  test('palette is Salman v10.1 palette', () {
    const l = DTColorTokens.light;
    expect(l.bg, const Color(0xFFFAF3E7));
    expect(l.surface, const Color(0xFFFFFFFF)); // white card
    expect(l.ink, const Color(0xFF2A1D16)); // deep espresso
    expect(l.hero, const Color(0xFF2A1D16));
    expect(l.accent, const Color(0xFFD96C27)); // orange
    const d = DTColorTokens.dark;
    expect(d.bg, const Color(0xFF1E150F));
    expect(d.ink, const Color(0xFFFAF3E7));
    expect(d.accent, const Color(0xFFF08A3C));
    // Category inks are the chart palette.
    expect(DTCategoryInk.palette, contains(0xFF4A3220)); // espresso
    expect(DTCategoryInk.palette, contains(0xFFD96C27)); // orange
  });

  testWidgets('round AI button expands to new box and collapses back',
      (tester) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    store.onboarded = true;
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: HomePage(store: store),
    ));
    await tester.pump(const Duration(milliseconds: 600));

    // Collapsed: round button only, no text field.
    expect(find.byKey(const ValueKey('ai-round-button')), findsOneWidget);
    expect(find.bySemanticsLabel('Open Baksho AI'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    // Click expands into the redesigned box.
    await tester.tap(find.byKey(const ValueKey('ai-round-button')));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const ValueKey('ai-expand-box')), findsOneWidget);
    expect(find.text('Baksho AI'), findsNothing); // v10.3.1 field+button only
    expect(find.byType(TextField), findsOneWidget);

    // v10: typing shows NO cards until OK/send is clicked.
    await tester.enterText(find.byType(TextField), 'cha 50 rickshaw 80');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('ai-review-card')), findsNothing);
    expect(store.expenses, isEmpty);

    // OK button -> editable review cards, still nothing saved.
    await tester.ensureVisible(find.byKey(const ValueKey('ai-send-button')));
    await tester.tap(find.byKey(const ValueKey('ai-send-button')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const ValueKey('ai-review-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('ai-save-one-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('ai-save-one-1')), findsOneWidget);
    expect(find.textContaining('Save all'), findsOneWidget);
    expect(store.expenses, isEmpty);

    // Individual Save saves only that one card.
    await tester.ensureVisible(find.byKey(const ValueKey('ai-save-one-0')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('ai-save-one-0')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(store.expenses.length, 1);
    expect(find.byKey(const ValueKey('ai-review-card')), findsOneWidget);

    // Save all saves the rest.
    await tester.ensureVisible(find.byKey(const ValueKey('ai-save-all')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('ai-save-all')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(store.expenses.length, 2);

    // After Save all the composer collapses to the round button.
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byKey(const ValueKey('ai-round-button')), findsOneWidget);
    expect(store.expenses.length, 2);
  });
}
