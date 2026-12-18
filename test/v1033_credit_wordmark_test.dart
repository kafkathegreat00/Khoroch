// ignore_for_file: type=lint
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/pages/home_page.dart';
import 'package:khoroch/pages/settings_page.dart';
import 'package:khoroch/services/l10n.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v10.3.3 Salman: credit = "Created by" above the card, inside
/// only photo + Naimur Rahman as tall as the photo, no app
/// name/icon/version/bottom text. Home BAKSHO in Baloo 2,
/// tap bounces letters one by one.
void main() {
  test('version + wordmark font token', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: 10.3.6+33'));
    final tokens = File('lib/theme/design_tokens.dart').readAsStringSync();
    expect(tokens.contains('GoogleFonts.baloo2'), isTrue);
    expect(tokens.contains('static TextStyle wordmark'), isTrue);
    final home = File('lib/pages/home_page.dart').readAsStringSync();
    expect(home.contains('BouncingLetters('), isTrue);
    expect(home.contains('DTTypography.wordmark'), isTrue);
    final settings = File('lib/pages/settings_page.dart').readAsStringSync();
    expect(settings.contains("Text('Created by'"), isTrue);
    expect(settings.contains('Dreamed, designed'), isFalse);
    expect(settings.contains('Where every taka'), isFalse);
  });

  testWidgets(
      'credit card: Created by above, photo + name only, '
      'name matches photo height', (tester) async {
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

    final createdBy = tester.getRect(find.text('Created by'));
    final card = tester.getRect(find.byKey(const ValueKey('credit-card')));
    expect(createdBy.bottom, lessThanOrEqualTo(card.top));

    final photo = tester.getRect(find.byKey(const ValueKey('credit-photo')));
    final name = tester.getRect(find.byKey(const ValueKey('credit-name')));
    expect(name.height, closeTo(photo.height, 1));
    expect(name.top, closeTo(photo.top, 1));

    // Inside the card: no app name, version, or bottom text.
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('credit-card')),
            matching: find.text('BAKSHO')),
        findsNothing);
    expect(find.textContaining('v10.'), findsNothing);
    expect(find.text('Naimur\nRahman'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wordmark tap bounces letters one by one', (tester) async {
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
    await tester.pump(const Duration(milliseconds: 3000));

    // Six letters, each its own widget.
    for (var i = 0; i < 6; i++) {
      expect(find.byKey(ValueKey('wordmark-letter-$i')), findsOneWidget);
    }
    final restTop =
        tester.getTopLeft(find.byKey(const ValueKey('wordmark-letter-0'))).dy;
    final restLastTop =
        tester.getTopLeft(find.byKey(const ValueKey('wordmark-letter-5'))).dy;

    await tester.tap(find.byKey(const ValueKey('home-wordmark')));
    // Sample the bounce: first letter rises well before the
    // last (stagger = one by one, not all together).
    var maxFirstRise = 0.0;
    var maxStaggerGap = 0.0;
    for (var step = 0; step < 14; step++) {
      await tester.pump(const Duration(milliseconds: 50));
      final firstRise = restTop -
          tester.getTopLeft(find.byKey(const ValueKey('wordmark-letter-0'))).dy;
      final lastRise = restLastTop -
          tester.getTopLeft(find.byKey(const ValueKey('wordmark-letter-5'))).dy;
      if (firstRise > maxFirstRise) maxFirstRise = firstRise;
      if (firstRise - lastRise > maxStaggerGap) {
        maxStaggerGap = firstRise - lastRise;
      }
    }
    expect(maxFirstRise, greaterThan(4));
    expect(maxStaggerGap, greaterThan(3));

    // Settles: position stable once the bounce finishes
    // (font loading can shift the header once, so compare
    // two settled samples rather than the pre-tap position).
    await tester.pump(const Duration(milliseconds: 900));
    final settledTop =
        tester.getTopLeft(find.byKey(const ValueKey('wordmark-letter-0'))).dy;
    await tester.pump(const Duration(milliseconds: 500));
    final settledTop2 =
        tester.getTopLeft(find.byKey(const ValueKey('wordmark-letter-0'))).dy;
    expect(settledTop2, closeTo(settledTop, 1));
    expect(tester.takeException(), isNull);
  });

  test('splash orange clean, no credit/tagline; icon files; no app pattern',
      () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main.contains('backgroundColor: ink.lime'), isTrue);
    expect(main.contains("'BAK\\nSHO'"), isTrue);
    expect(main.contains('by Naimur Rahman'), isFalse);
    expect(main.contains('Type it like you say it'), isFalse);
    final onb = File('lib/pages/onboarding_page.dart').readAsStringSync();
    expect(onb.contains('by Naimur Rahman'), isFalse);
    for (final f in [
      'widget/android/app/src/main/res/drawable/ic_launcher_foreground.png.b64',
      'widget/android/app/src/main/res/mipmap-mdpi/ic_launcher.png.b64',
      'widget/android/app/src/main/res/mipmap-hdpi/ic_launcher.png.b64',
      'widget/android/app/src/main/res/mipmap-xhdpi/ic_launcher.png.b64',
      'widget/android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png.b64',
      'widget/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png.b64',
      // icon-preview.png is a local binary preview, not pushed to the
      // text-only snapshot repo, so it must not be asserted in CI.
    ]) {
      expect(File(f).existsSync() && File(f).lengthSync() > 100, isTrue,
          reason: f);
    }
    // Cardboard/box pattern is logo-only: no pattern painter in app.
    final lib = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.readAsStringSync())
        .join();
    expect(lib.contains('CardboardPattern'), isFalse);
    expect(lib.contains('PixelBox'), isFalse);
  });

  testWidgets('Bangla toggle: default English, persists, Bangla UI + digits',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    SeenNew.instance.debugReset();
    final store = Store();
    await store.load();
    expect(store.language.name, 'english');
    store.onboarded = true;
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: SettingsPage(store: store),
    ));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('language-toggle')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Language'), findsOneWidget);
    await tester.tap(find.text('Bangla'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(store.language.name, 'bangla');
    expect(find.text('ভাষা'), findsOneWidget);
    expect(find.text('বাংলা'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_language'), 'bangla');
    expect(tester.takeException(), isNull);
    expect(L10n.digits('123'), '১২৩');
    expect('Settings'.tr, 'সেটিংস');
    // Reset global language for other tests.
    await store.setLanguage(AppLanguage.english);
  });
}
