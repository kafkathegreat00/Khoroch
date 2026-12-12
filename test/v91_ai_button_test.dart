// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/pages/home_page.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v9.1: round floating AI button + redesigned expand box,
/// three-colour palette only.
void main() {
  test('palette is only off-white, soft black, muted orange', () {
    const l = DTColorTokens.light;
    expect(l.bg, const Color(0xFFF6F3EE)); // soft off-white, not pure
    expect(l.bg, isNot(const Color(0xFFFFFFFF)));
    expect(l.ink, const Color(0xFF161412)); // soft black
    expect(l.hero, const Color(0xFF161412));
    expect(l.accent, const Color(0xFFC75B2B)); // muted orange
    const d = DTColorTokens.dark;
    expect(d.bg, const Color(0xFF161412));
    expect(d.ink, const Color(0xFFF6F3EE));
    expect(d.accent, const Color(0xFFD97A4A));
    // Category inks stay in orange/black/grey family.
    for (final v in DTCategoryInk.palette) {
      final c = Color(v);
      expect(c.b, lessThanOrEqualTo(c.r),
          reason: 'no blue/teal/plum category ink: $v');
    }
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

    // Typing grows the box and shows editable review, nothing saved.
    await tester.enterText(find.byType(TextField), 'cha 50 rickshaw 80');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('ai-review-card')), findsOneWidget);
    expect(store.expenses, isEmpty);

    // Close collapses back to the round button, draft kept.
    await tester.ensureVisible(find.byKey(const ValueKey('ai-close-button')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('ai-close-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(find.byKey(const ValueKey('ai-round-button')), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(store.expenses, isEmpty);
  });
}
