// ignore_for_file: type=lint
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/pages/home_page.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/app_icons.dart';
import 'package:khoroch/widgets/kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v10.2: angled espresso hero card back, huge greeting,
/// matching icons, premium AI mark, no floating shadow.
void main() {
  testWidgets('angled hero card + huge greeting, pair shadowless',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    SeenNew.instance.debugReset();
    final store = Store();
    await store.load();
    store.onboarded = true;
    await store.setBudget(15000);
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: HomePage(store: store),
    ));
    await tester.pump(const Duration(milliseconds: 1600));

    // Huge greeting typography, then angled edge-to-edge card.
    expect(find.textContaining('Salman'), findsWidgets);
    expect(find.text('LEFT TO SPEND'), findsOneWidget);
    final card = find.byKey(const ValueKey('hero-angled-card'));
    expect(card, findsOneWidget);
    final rect = tester.getRect(card);
    expect(rect.left, closeTo(0, 4)); // edge to edge
    expect(rect.right, closeTo(390, 4));

    // Matching custom icon family in menu + gear + AI.
    expect(find.byType(KIcon), findsWidgets);
    final kinds =
        tester.widgetList<KIcon>(find.byType(KIcon)).map((k) => k.kind).toSet();
    expect(
        kinds,
        containsAll([
          KIconKind.home,
          KIconKind.debts,
          KIconKind.insights,
          KIconKind.categories,
          KIconKind.settings,
          KIconKind.ai,
        ]));

    // Floating pair: 46px, no box shadow anywhere on them or nav.
    for (final key in ['ai-round-button', 'settings-floating-button']) {
      final w = find.byKey(ValueKey(key));
      expect(tester.getSize(w).width, 46, reason: key);
      final container = tester.widget<Container>(
          find.descendant(of: w, matching: find.byType(Container)).first);
      final d = container.decoration as BoxDecoration;
      expect(d.boxShadow, anyOf(isNull, isEmpty), reason: key);
    }
    // Floating menu shadowless, icon-only.
    final menu =
        tester.widget<Container>(find.byKey(const ValueKey('floating-menu')));
    final md = menu.decoration as BoxDecoration;
    expect(md.boxShadow, anyOf(isNull, isEmpty));
    expect(find.text('Home'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('no Border.all / Divider in lib', () {
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is File && f.path.endsWith('.dart')) {
        final src = f.readAsStringSync();
        expect(src.contains('Border.all'), isFalse, reason: f.path);
        expect(src.contains('Divider('), isFalse, reason: f.path);
      }
    }
  });
}
