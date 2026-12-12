// ignore_for_file: type=lint
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/pages/home_page.dart';
import 'package:khoroch/pages/settings_page.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v10.2.2: geometric shape play, big animated AI floating
/// window, OK -> cards only, back -> AI box as it was,
/// segmented 'Immediately' fix, credit redesign.
void main() {
  test('shape system: diagonal-pair asymmetric, no slant', () {
    for (final r in [
      DTShape.button,
      DTShape.chip,
      DTShape.badge,
      DTShape.iconTile,
      DTShape.avatar,
      DTShape.squircle(46),
    ]) {
      // Generous diagonal, tighter other diagonal.
      expect(r.topLeft, r.bottomRight);
      expect(r.topRight, r.bottomLeft);
      expect(r.topLeft.x, greaterThan(r.topRight.x));
    }
    // Applied across the app, cards stay rectangular (other test).
    final home = File('lib/pages/home_page.dart').readAsStringSync();
    // v10.3: floating pair + nav are clean circles/pill, no leaf.
    expect(home.contains('DTShape.navPill'), isTrue);
    expect(home.contains('DTShape.squircle(52)'), isFalse);
    expect(DTShape.navPill.topLeft, DTShape.navPill.topRight);
    expect(DTShape.segmentedTrack.topLeft, DTShape.segmentedTrack.topRight);
    expect(home.contains('DiamondDot'), isTrue);
    final kit = File('lib/widgets/kit.dart').readAsStringSync();
    expect(kit.contains('DTShape.badge'), isTrue); // NEW badge
    expect(kit.contains('DTShape.iconTile'), isTrue); // icon containers
    final tokens = File('lib/theme/tokens.dart').readAsStringSync();
    expect(tokens.contains('DTShape.button'), isTrue); // primary buttons
    expect(tokens.contains('DTShape.chip'), isTrue); // chips
  });

  testWidgets('segmented Immediately fits one line, equal width',
      (tester) async {
    var selected = 0;
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 320,
            child: StatefulBuilder(
              builder: (context, setState) => Segmented<int>(
                options: const [
                  (value: 0, label: 'Immediately'),
                  (value: 1, label: '1 minute'),
                  (value: 5, label: '5 minutes'),
                ],
                selected: selected,
                onChanged: (v) => setState(() => selected = v),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    for (final label in ['Immediately', '1 minute', '5 minutes']) {
      // getRect accounts for the FittedBox scale-down transform.
      final size = tester.getRect(find.text(label)).size;
      expect(size.height, lessThan(30), reason: '$label wrapped');
      expect(size.width, lessThanOrEqualTo((320 - 8) / 3),
          reason: '$label overflowed its segment');
      final text = tester.widget<Text>(find.text(label));
      expect(text.maxLines, 1);
      expect(text.softWrap, isFalse);
    }
    expect(find.byType(FittedBox), findsWidgets);
    await tester.tap(find.text('5 minutes'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(selected, 5);
  });

  testWidgets('credit card wording, no generic tagline', (tester) async {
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
    expect(find.text('Dreamed, designed & built by'), findsOneWidget);
    expect(find.text('Naimur Rahman'), findsOneWidget);
    expect(find.text('Where every taka finds its place.'), findsOneWidget);
    expect(find.text('MADE BY'), findsNothing);
    expect(find.textContaining('Type it like you say it'), findsNothing);
    expect(find.byType(DiamondDot), findsWidgets);
  });

  testWidgets('AI window big + typing animates; OK cards only; back restores',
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
    await tester.pump(const Duration(milliseconds: 700));
    // Stepped pumps so switcher animations actually progress.
    Future<void> settle() async {
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));
    }

    await tester.tap(find.byKey(const ValueKey('ai-round-button')));
    await settle();

    // Almost full width, small side margins, tall writing area.
    final box = find.byKey(const ValueKey('ai-expand-box'));
    expect(box, findsOneWidget);
    expect(tester.getSize(box).width, greaterThanOrEqualTo(366));
    expect(tester.getTopLeft(box).dx, lessThanOrEqualTo(12));
    final field = find.byType(TextField);
    final emptyFieldHeight = tester.getSize(field).height;
    expect(emptyFieldHeight, greaterThanOrEqualTo(110));
    expect(
        find.byKey(const ValueKey('ai-field-animated-size')), findsOneWidget);

    // Send starts small/quiet; typing pulse present.
    expect(tester.getSize(find.byKey(const ValueKey('ai-send-button'))).width,
        closeTo(46, 1));
    Finder pulse(int tick) => find.byKey(ValueKey('ai-typing-pulse-$tick'));
    expect(pulse(0), findsOneWidget);

    // Typing long text: pulse restarts, field grows, send morphs.
    await tester.enterText(
        field,
        'cha 50 rickshaw 80 bazar 500 singara 40 college fare 20 '
        'cha 50 rickshaw 80 bazar 500 singara 40 college fare 20 '
        'cha 50 rickshaw 80 bazar 500 singara 40');
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 250));
    expect(pulse(0), findsNothing);
    expect(
        find.byWidgetPredicate((w) =>
            w.key.toString().contains('ai-typing-pulse-') &&
            w is TweenAnimationBuilder<double>),
        findsOneWidget);
    expect(tester.getSize(field).height, greaterThan(emptyFieldHeight));
    expect(tester.getSize(find.byKey(const ValueKey('ai-send-button'))).width,
        closeTo(56, 1));
    // No cards while typing, nothing saved.
    expect(find.byKey(const ValueKey('ai-review-card')), findsNothing);
    expect(store.expenses, isEmpty);

    // Short text + cursor in the middle, then OK.
    await tester.enterText(field, 'cha 50 rickshaw 80');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    final controller = tester.widget<TextField>(field).controller!;
    controller.selection = const TextSelection.collapsed(offset: 3);
    await tester.tap(find.byKey(const ValueKey('ai-send-button')));
    await settle();

    // Cards ONLY: AI box + send hidden, cards editable, unsaved.
    expect(find.byKey(const ValueKey('ai-review-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('ai-expand-box')), findsNothing);
    expect(find.byKey(const ValueKey('ai-send-button')), findsNothing);
    expect(find.byKey(const ValueKey('ai-save-one-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('ai-save-all')), findsOneWidget);
    expect(store.expenses, isEmpty);

    // Visible back: AI box exactly as it was (text + cursor).
    await tester.tap(find.byKey(const ValueKey('ai-review-back')));
    await settle();
    expect(find.byKey(const ValueKey('ai-expand-box')), findsOneWidget);
    expect(find.byKey(const ValueKey('ai-review-card')), findsNothing);
    final restored =
        tester.widget<TextField>(find.byType(TextField)).controller!;
    expect(restored.text, 'cha 50 rickshaw 80');
    expect(restored.selection.baseOffset, 3);

    // OK again, then SYSTEM back also restores the box.
    await tester.tap(find.byKey(const ValueKey('ai-send-button')));
    await settle();
    expect(find.byKey(const ValueKey('ai-review-card')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle();
    expect(find.byKey(const ValueKey('ai-expand-box')), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'cha 50 rickshaw 80');

    // OK -> Save all -> collapsed floating pair, saved.
    await tester.tap(find.byKey(const ValueKey('ai-send-button')));
    await settle();
    await tester.ensureVisible(find.byKey(const ValueKey('ai-save-all')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('ai-save-all')));
    await settle();
    expect(store.expenses.length, 2);
    expect(find.byKey(const ValueKey('ai-round-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('plus-floating-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('ai-expand-box')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home header: BAKSHO wide, avatar-aligned, greeting below',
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
    await tester.pump(const Duration(milliseconds: 1300));
    final word = tester.getRect(find.byKey(const ValueKey('home-wordmark')));
    final avatar =
        tester.getRect(find.byKey(const ValueKey('profile-avatar-settings')));
    final greeting =
        tester.getRect(find.byKey(const ValueKey('home-greeting')));
    // Same row, same height as profile picture, spans much of width.
    expect(word.height, closeTo(avatar.height, 1));
    expect(word.top, closeTo(avatar.top, 1));
    expect(word.width, greaterThan(200));
    expect(word.left, lessThan(avatar.left));
    // Greeting below the wordmark row, with breathing space.
    expect(greeting.top, greaterThan(word.bottom + 16));
    expect(find.textContaining(store.userName), findsWidgets);
    // Hero angled card still below greeting.
    final hero = tester.getRect(find.byKey(const ValueKey('hero-angled-card')));
    expect(hero.top, greaterThan(greeting.bottom));
    expect(tester.takeException(), isNull);
  });
}
