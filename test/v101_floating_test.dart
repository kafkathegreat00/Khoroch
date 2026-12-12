// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';
import 'dart:io';

import 'package:khoroch/pages/home_page.dart';
import 'package:khoroch/pages/lock_page.dart';
import 'package:khoroch/services/pdf_report.dart';
import 'package:khoroch/pages/settings_page.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v10.1: orange/cream/deep espresso; AI button + menu float over
/// the screen (no reserved blank space); hero = Today + Safe to use.
void main() {
  test('palette is orange, cream, deep espresso only', () {
    const l = DTColorTokens.light;
    expect(l.bg, const Color(0xFFFAF3E7)); // cream, not pure white
    expect(l.surface, const Color(0xFFFFFFFF)); // white card on cream
    expect(l.hero, const Color(0xFF2A1D16)); // deep espresso
    expect(l.accent, const Color(0xFFD96C27)); // professional orange
    const d = DTColorTokens.dark;
    expect(d.ink, const Color(0xFFFAF3E7)); // cream ink on espresso
    expect(d.accent, const Color(0xFFF08A3C));
  });

  testWidgets('menu + AI float over content, hero clean', (tester) async {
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

    // No reserved bottom bars anywhere in the shell.
    for (final s in tester.widgetList<Scaffold>(find.byType(Scaffold))) {
      expect(s.bottomNavigationBar, isNull);
    }
    // Floating menu + AI button are overlays (Positioned).
    // v10.2: icon-only menu, no text labels.
    expect(find.byKey(const ValueKey('floating-menu')), findsOneWidget);
    expect(find.byKey(const ValueKey('ai-round-button')), findsOneWidget);
    final navY =
        tester.getTopLeft(find.byKey(const ValueKey('floating-menu'))).dy;
    final aiY =
        tester.getTopLeft(find.byKey(const ValueKey('ai-round-button'))).dy;
    expect(aiY, lessThan(navY)); // AI floats above the menu

    // Hero keeps ONLY Today + Safe to use (Salman).
    expect(find.text('Today'), findsWidgets); // hero stat + calendar day
    expect(find.text('Safe to use'), findsOneWidget);
    expect(find.text('This week'), findsNothing);
    expect(find.text('Safe / day'), findsNothing);
    expect(find.text('Budget'), findsNothing);

    // Nav icons only: no labels at all (v10.2 super minimal).
    for (final label in ['Home', 'Debts', 'Insights', 'Categories', 'Settings']) {
      expect(find.text(label), findsNothing, reason: label);
    }
    expect(find.text('Settings'), findsNothing);

    // Floating pair side by side: smaller AI (46) + plus (v10.2.1).
    expect(
        find.byKey(const ValueKey('settings-floating-button')), findsNothing);
    final aiSize =
        tester.getSize(find.byKey(const ValueKey('ai-round-button')));
    expect(aiSize.width, 46);
    final gear = find.byKey(const ValueKey('plus-floating-button'));
    expect(gear, findsOneWidget);
    final gearX = tester.getTopLeft(gear).dx;
    final aiX =
        tester.getTopLeft(find.byKey(const ValueKey('ai-round-button'))).dx;
    expect(gearX, lessThan(aiX)); // pashapashi, plus left of AI

    // NEW label: tap removes it, persistently.
    final badge = find.byKey(const ValueKey('new-badge-home-hero'));
    expect(badge, findsOneWidget);
    await tester.tap(badge);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const ValueKey('new-badge-home-hero')), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('seen_new_ids_v1'), contains('home-hero'));
    // Restart: still gone.
    SeenNew.instance.debugReset();
    await SeenNew.instance.load();
    expect(SeenNew.instance.isSeen('home-hero'), isTrue);

    // Plus opens manual add; avatar opens ONLY profile pic
    // customization (v10.3.1), Settings is in floating menu.
    await tester.tap(gear);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SettingsPage), findsNothing);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byKey(const ValueKey('profile-avatar-customize')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.text('Profile picture'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('no border lines anywhere in lib (Salman: kokhono na)', () {
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is File && f.path.endsWith('.dart')) {
        final src = f.readAsStringSync();
        expect(src.contains('Border.all'), isFalse, reason: f.path);
        expect(src.contains('Divider('), isFalse, reason: f.path);
      }
    }
  });

  test('insights PDF builds real bytes', () async {
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    final bytes = await buildInsightsPdf(store);
    expect(bytes.length, greaterThan(1000));
    expect(insightsPdfFilename(), startsWith('baksho-'));
  });

  test('profile pic stores and clears', () async {
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    await store.setProfilePic(base64Encode([1, 2, 3]));
    expect(store.profilePicBase64, isNotEmpty);
    await store.setProfilePic('');
    expect(store.profilePicBase64, isEmpty);
  });

  testWidgets('PIN zero centred under 2', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: LockPage(store: store, onUnlocked: () {}),
    ));
    await tester.pump(const Duration(milliseconds: 600));
    final two = tester.getCenter(find.text('2'));
    final zero = tester.getCenter(find.text('0'));
    expect((two.dx - zero.dx).abs(), lessThan(2));
  });
}
