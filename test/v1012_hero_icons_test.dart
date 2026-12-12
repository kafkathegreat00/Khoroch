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

/// v10.1.2: hero no card background, matching custom menu icons,
/// premium AI spark, no shadow on floating buttons/menu.
void main() {
  testWidgets('hero bare on cream, floating pair shadowless 46',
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
    await tester.pump(const Duration(milliseconds: 700));

    // Hero verdict text exists; no navy card decoration behind it:
    // the only forest-filled containers are nav + AI button +
    // suggestions pill, none wrapping the LEFT TO SPEND label.
    expect(find.text('LEFT TO SPEND'), findsOneWidget);
    final labelPos = tester.getCenter(find.text('LEFT TO SPEND'));
    for (final c in tester.widgetList<Container>(find.byType(Container))) {
      final d = c.decoration;
      if (d is BoxDecoration && d.color == InkTone.light.forest) {
        final box = tester.getRect(find.byWidget(c));
        expect(box.contains(labelPos), isFalse,
            reason: 'hero label must not sit on a navy card');
      }
    }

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
    // Nav container (forest, xl radius) shadowless too.
    var navChecked = false;
    for (final c in tester.widgetList<Container>(find.byType(Container))) {
      final d = c.decoration;
      if (d is BoxDecoration &&
          d.color == InkTone.light.forest &&
          d.borderRadius == BorderRadius.circular(DTRadius.xl)) {
        expect(d.boxShadow, anyOf(isNull, isEmpty));
        navChecked = true;
      }
    }
    expect(navChecked, isTrue);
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
