// ignore_for_file: type=lint
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/pages/home_page.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v10.3.0: rename to Baksho, clean floating nav pill (leaf
/// shape looked broken/clipped on Salman's screenshot),
/// floating plus+AI pair fully visible, Fraunces greeting.
void main() {
  test('nav pill symmetric, segmented symmetric, greeting serif', () {
    expect(DTShape.navPill.topLeft, DTShape.navPill.topRight);
    expect(DTShape.navPill.bottomLeft, DTShape.navPill.bottomRight);
    expect(DTShape.segmentedTrack.topLeft.x,
        DTShape.segmentedTrack.topRight.x);
    // Source check (calling GoogleFonts in a plain test tries
    // to fetch the font over the network).
    final tokens =
        File('lib/theme/design_tokens.dart').readAsStringSync();
    expect(tokens.contains('GoogleFonts.fraunces'), isTrue);
    expect(tokens.contains('static TextStyle greeting'), isTrue);
  });

  test('rename: Baksho user-visible, package/internal unchanged', () {
    final home = File('lib/pages/home_page.dart').readAsStringSync();
    expect(home.contains("'BAKSHO'"), isTrue);
    expect(home.contains("'KHOROCH'"), isFalse);
    expect(home.contains('DTTypography.greeting'), isTrue);
    final main = File('lib/main.dart').readAsStringSync();
    expect(main.contains("title: 'Baksho'"), isTrue);
    final pub = File('pubspec.yaml').readAsStringSync();
    expect(pub.contains('version: 10.3.0+27'), isTrue);
    expect(pub.contains('name: khoroch'), isTrue); // installs over
  });

  testWidgets('nav pill + floating pair fully on screen, icons only',
      (tester) async {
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
      home: HomePage(store: store),
    ));
    await tester.pump(const Duration(milliseconds: 900));

    final nav = tester.getRect(find.byKey(const ValueKey('floating-menu')));
    expect(nav.left, greaterThan(0));
    expect(nav.right, lessThan(390));
    expect(nav.bottom, lessThanOrEqualTo(844));
    // Symmetric pill decoration, no shadow.
    final menu =
        tester.widget<Container>(find.byKey(const ValueKey('floating-menu')));
    final d = menu.decoration as BoxDecoration;
    expect(d.borderRadius, DTShape.navPill);
    expect(d.boxShadow, anyOf(isNull, isEmpty));
    for (final label in ['Home', 'Debts', 'Insights', 'Categories']) {
      expect(find.text(label), findsNothing, reason: label);
    }

    // Pair fully visible, clear gap above nav, inside right edge.
    final plus =
        tester.getRect(find.byKey(const ValueKey('plus-floating-button')));
    final ai = tester.getRect(find.byKey(const ValueKey('ai-round-button')));
    expect(ai.right, lessThan(390));
    expect(plus.left, greaterThan(0));
    expect(ai.left - plus.right, greaterThanOrEqualTo(8));
    expect(nav.top - ai.bottom, greaterThanOrEqualTo(10));
    expect(find.text('BAKSHO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
