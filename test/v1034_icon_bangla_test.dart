// ignore_for_file: type=lint
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/pages/debts_page.dart';
import 'package:khoroch/pages/privacy_page.dart';
import 'package:khoroch/pages/terms_page.dart';
import 'package:khoroch/pages/suggestions_page.dart';
import 'package:khoroch/services/l10n.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v10.3.4 Salman screenshots: app icon letters cropped by the
/// adaptive mask, Bangla AI Suggestions body still English,
/// Bangla Debts hero amount clipped + "you owe"/"Settle"
/// English + partial button overflow.
void main() {
  tearDown(() => L10n.current = AppLanguage.english);

  test('version, icon safe-zone files, Bangla Groq prompt', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: 10.3.6+33'));
    for (final p in [
      'widget/android/app/src/main/res/drawable/ic_launcher_foreground.png.b64',
      'widget/android/app/src/main/res/mipmap-mdpi/ic_launcher.png.b64',
      'widget/android/app/src/main/res/mipmap-hdpi/ic_launcher.png.b64',
      'widget/android/app/src/main/res/mipmap-xhdpi/ic_launcher.png.b64',
      'widget/android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png.b64',
      'widget/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png.b64',
    ]) {
      expect(File(p).existsSync(), isTrue, reason: p);
    }
    final sugg = File('lib/pages/suggestions_page.dart').readAsStringSync();
    expect(sugg.contains('professional Bangla script'), isTrue);
    expect(sugg.contains('L10n.digits(_aiText!)'), isTrue);
    // Home wordmark natural width, never stretched (BoxFit.fill).
    expect(File('lib/pages/home_page.dart').readAsStringSync(),
        isNot(contains('BoxFit.fill')));
    final kit = File('lib/widgets/kit.dart').readAsStringSync();
    expect(kit.contains('https://www.facebook.com/share/1CbeVWmmL9/'), isTrue);
    expect(
        File('widget/android/app/src/main/kotlin/com/salman/khoroch/MainActivity.kt')
            .readAsStringSync()
            .contains('khoroch/open_url'),
        isTrue);
  });

  test('Bangla suggestion + debt strings translate, digits Bangla', () {
    L10n.current = AppLanguage.bangla;
    expect('Over by ৳500. Essentials only for 19 days.'.tr,
        '৳৫০০ বেশি খরচ হয়েছে। ১৯ দিন শুধু প্রয়োজনীয় খরচ করুন।');
    expect('One big expense: Meal'.tr, 'একটি বড় খরচ: Meal');
    expect('৳3,000 — plan big purchases ahead.'.tr,
        '৳৩,০০০ — বড় কেনাকাটা আগেই পরিকল্পনা করুন।');
    expect('you owe'.tr, 'আপনার দেনা');
    expect('owes you'.tr, 'আপনার কাছে ঋণী');
    expect('Settle ৳800'.tr, 'পরিশোধ করুন ৳৮০০');
    expect('Open debts'.tr, 'বকেয়া ঋণ');
    // Bangla display type gets a taller line height (no clip).
    expect(File('lib/theme/design_tokens.dart').readAsStringSync(),
        contains('s.height! < 1.32 ? 1.32'));
  });

  testWidgets('Bangla debts + suggestions render without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    await store.setLanguage(AppLanguage.bangla);
    final now = DateTime.now();
    await store.addDebt(Debt(
        id: 'a',
        person: 'Rahim',
        amount: 1000,
        direction: DebtDirection.owedToMe,
        note: '',
        date: now,
        createdAt: now));
    await store.addDebt(Debt(
        id: 'b',
        person: 'Karim',
        amount: 800,
        direction: DebtDirection.iOwe,
        note: '',
        date: now,
        createdAt: now));
    await store.addExpense(Expense(
        id: 'e1',
        amount: 3000,
        categoryId: 'food',
        note: 'Meal',
        wallet: 'Cash',
        date: now,
        createdAt: now));
    store.monthlyBudget = 500;

    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: DebtsPage(store: store),
    ));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('আপনার দেনা'), findsWidgets);
    expect(find.text('you owe'), findsNothing);
    await tester.scrollUntilVisible(find.text('আংশিক পরিশোধ করুন'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('পরিশোধ করুন ৳'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: SuggestionsPage(store: store),
    ));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('এআই পরামর্শ'), findsOneWidget);
    expect(find.textContaining('Essentials only'), findsNothing);
    expect(find.textContaining('One big expense'), findsNothing);
    expect(find.textContaining('বেশি খরচ হয়েছে'), findsWidgets);
    expect(tester.takeException(), isNull);
    await store.setLanguage(AppLanguage.english);
  });

  testWidgets('Bangla privacy + terms pages render', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    L10n.current = AppLanguage.bangla;
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: const PrivacyPage(),
    ));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('গোপনীয়তা নীতি'), findsOneWidget);
    expect(find.text('আপনার তথ্য আপনার ফোনেই থাকে'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: const TermsPage(),
    ));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('শর্তাবলি'), findsOneWidget);
    expect(find.text('বাকশো ব্যবহার'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
