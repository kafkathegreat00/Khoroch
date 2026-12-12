// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/pages/home_page.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Round floating AI button + expand box; v10 palette and
/// OK-button-before-cards flow.
void main() {
  test('palette is Salman v10 palette', () {
    const l = DTColorTokens.light;
    expect(l.bg, const Color(0xFFF9FAFB));
    expect(l.surface, const Color(0xFFFFFFFF)); // card white
    expect(l.ink, const Color(0xFF111827)); // charcoal
    expect(l.hero, const Color(0xFF111827));
    expect(l.accent, const Color(0xFFFB7185)); // coral
    const d = DTColorTokens.dark;
    expect(d.bg, const Color(0xFF0B1220));
    expect(d.ink, const Color(0xFFF9FAFB));
    expect(d.accent, const Color(0xFFFB7185));
    // Category inks are the chart palette.
    expect(DTCategoryInk.palette, contains(0xFF6366F1));
    expect(DTCategoryInk.palette, contains(0xFF14B8A6));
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
    expect(find.text('AI'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    // Click expands into the redesigned box.
    await tester.tap(find.byKey(const ValueKey('ai-round-button')));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const ValueKey('ai-expand-box')), findsOneWidget);
    expect(find.text('Khoroch AI'), findsOneWidget);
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
