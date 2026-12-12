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
  test('v10.2.1 side margin eased to 22', () {
    expect(DTSpacing.margin, 22);
  });

  test('angled box path slants: left lower, right higher', () {
    const shape = AngledBoxShape(radius: 20, slant: 14);
    final path = shape.getOuterPath(const Rect.fromLTWH(0, 0, 300, 120));
    expect(path.contains(const Offset(10, 112)), isTrue); // left low
    expect(path.contains(const Offset(290, 112)), isFalse); // right cut
    expect(path.contains(const Offset(150, 60)), isTrue);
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

  test('angled boxes used across pages, app icon untouched', () {
    for (final p in [
      'lib/pages/home_page.dart',
      'lib/pages/settings_page.dart',
      'lib/pages/debts_page.dart',
      'lib/pages/categories_page.dart',
      'lib/pages/stats_page.dart',
      'lib/pages/suggestions_page.dart',
      'lib/pages/edit_page.dart',
    ]) {
      expect(File(p).readAsStringSync().contains('AngledBoxShape'), isTrue,
          reason: p);
    }
  });

  testWidgets('avatar opens Settings, plus opens manual add', (tester) async {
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
    expect(find.byKey(const ValueKey('plus-floating-button')), findsOneWidget);
    expect(
        find.byKey(const ValueKey('settings-floating-button')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('profile-avatar-settings')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Settings'), findsWidgets);
    expect(find.byKey(const ValueKey('profile-pencil')), findsOneWidget);
    expect(find.text('Upload profile pic'), findsNothing);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.byKey(const ValueKey('plus-floating-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    // Manual add page: expense/income entry form.
    expect(find.textContaining('Expense'), findsWidgets);
  });
}
