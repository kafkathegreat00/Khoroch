// ignore_for_file: type=lint
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:khoroch/widgets/app_icons.dart';
import 'package:khoroch/pages/home_page.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('side margin stays 22 (v10.2.1)', () {
    expect(DTSpacing.margin, 22);
  });

  test('v10.2.2: angled shape ONLY on hero, rectangular elsewhere', () {
    // No angled-box shape / ShapeDecoration anywhere in lib.
    final libFiles = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(libFiles, isNotEmpty);
    for (final f in libFiles) {
      final s = f.readAsStringSync();
      expect(s.contains('AngledBoxShape'), isFalse, reason: f.path);
      expect(s.contains('ShapeDecoration'), isFalse, reason: f.path);
      // The one angled clipper lives only in home_page (the hero).
      if (!f.path.endsWith('home_page.dart')) {
        expect(s.contains('_AngledCardClipper'), isFalse, reason: f.path);
        expect(s.contains('hero-angled-card'), isFalse, reason: f.path);
      }
    }
    // Hero keeps its angled full-width treatment: bottom edge
    // slanted, left lower (full height), right higher (-34).
    final home = File('lib/pages/home_page.dart').readAsStringSync();
    expect(home.contains("ValueKey('hero-angled-card')"), isTrue);
    expect(home.contains('clipper: const _AngledCardClipper()'), isTrue);
    expect(home.contains('..lineTo(size.width, size.height - 34)'), isTrue);
    expect(home.contains('..lineTo(0, size.height)'), isTrue);

    // Every page that had angled boxes in v10.2.1 now uses clean
    // rectangular rounded BoxDecoration, with no border lines.
    for (final p in [
      'lib/pages/home_page.dart',
      'lib/pages/settings_page.dart',
      'lib/pages/debts_page.dart',
      'lib/pages/categories_page.dart',
      'lib/pages/stats_page.dart',
      'lib/pages/suggestions_page.dart',
      'lib/pages/edit_page.dart',
      'lib/pages/lock_page.dart',
      'lib/widgets/kit.dart', // EmptyState icon box
    ]) {
      final s = File(p).readAsStringSync();
      expect(s.contains('BoxDecoration('), isTrue, reason: p);
      expect(s.contains('BorderRadius.circular(DTRadius.'), isTrue, reason: p);
      expect(s.contains('border: Border.all'), isFalse, reason: p);
    }
  });

  test('v10.3.3 version in pubspec, no version in credit card', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: 10.3.3+30'));
    final s = File('lib/pages/settings_page.dart').readAsStringSync();
    expect(s.contains("Text('v10.3.3'"), isFalse);
    expect(s.contains("Text('v10.3.2'"), isFalse);
  });

  testWidgets('EmptyState icon box is rectangular rounded, no border',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: const Scaffold(
        body: EmptyState(
          icon: Icons.inbox_outlined,
          title: 'Nothing here',
          body: 'Add something.',
        ),
      ),
    ));
    final boxes = tester
        .widgetList<Container>(find.byType(Container))
        .where((c) => c.decoration is BoxDecoration)
        .map((c) => c.decoration as BoxDecoration)
        .toList();
    expect(boxes, isNotEmpty);
    for (final d in boxes) {
      expect(d.border, isNull);
    }
    expect(
      boxes.any((d) => d.borderRadius == DTShape.squircle(56)),
      isTrue,
    );
    // And no ShapeDecoration anywhere in the tree.
    final decorated = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((d) => d.decoration);
    expect(decorated.whereType<ShapeDecoration>(), isEmpty);
  });

  testWidgets('settings gear + pencil render', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Row(children: [
          KIcon(KIconKind.settings, size: 40),
          Icon(Icons.edit, size: 15),
        ]),
      ),
    ));
    expect(find.byType(KIcon), findsOneWidget);
    expect(find.byIcon(Icons.edit), findsOneWidget);
  });

  test('profile edit buttons gone, pencil overlay in settings', () {
    final s = File('lib/pages/settings_page.dart').readAsStringSync();
    expect(s.contains('profile-pencil'), isTrue);
    expect(s.contains('Upload profile pic'), isFalse);
    expect(s.contains('Change profile pic'), isFalse);
    expect(s.contains('Remove pic'), isFalse);
  });

  testWidgets('avatar opens pic customizer, gear opens Settings, plus add', (tester) async {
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
    await tester.pump(const Duration(milliseconds: 700));
    // Hero is the one angled element: a ClipPath with the angled
    // clipper; no ShapeDecoration (angled box) anywhere on Home.
    final hero =
        tester.widget<ClipPath>(find.byKey(const ValueKey('hero-angled-card')));
    expect(hero.clipper.runtimeType.toString(), '_AngledCardClipper');
    final decorated = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((d) => d.decoration);
    expect(decorated.whereType<ShapeDecoration>(), isEmpty);
    expect(find.byKey(const ValueKey('plus-floating-button')), findsOneWidget);
    expect(
        find.byKey(const ValueKey('settings-floating-button')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('profile-avatar-customize')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Profile picture'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Settings'), findsWidgets);
    expect(find.byKey(const ValueKey('profile-pencil')), findsOneWidget);
    expect(find.text('Upload profile pic'), findsNothing);
    // Back to Home tab via floating menu.
    await tester.tap(find.bySemanticsLabel('Home'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.byKey(const ValueKey('plus-floating-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    // Manual add page: expense/income entry form.
    expect(find.textContaining('Expense'), findsWidgets);
  });
}
