// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/pages/lock_page.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('lock timeout default 1 min, persists', () async {
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    expect(store.lockTimeoutMinutes, 1);
    await store.setLockTimeoutMinutes(5);
    final store2 = Store();
    await store2.load();
    expect(store2.lockTimeoutMinutes, 5);
  });

  test('security answer hashed, case/space insensitive', () async {
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    await store.setPin('1234');
    await store.setSecurityQuestion('First school?', '  Ananda   Mohan ');
    expect(store.hasSecurityQuestion, isTrue);
    expect(store.verifySecurityAnswer('ananda mohan'), isTrue);
    expect(store.verifySecurityAnswer('wrong'), isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('security_answer_hash'), isNot(contains('ananda')));
    await store.removePin();
    expect(store.hasSecurityQuestion, isFalse);
    expect(store.pinSet, isFalse);
  });

  testWidgets('wrong PIN tries left, 5 wrong = cooldown, forgot flow',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    await store.setPin('1234');
    await store.setSecurityQuestion('First school?', 'Ananda');
    var unlocked = false;
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: LockPage(store: store, onUnlocked: () => unlocked = true),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    Future<void> enter(String pin) async {
      for (final d in pin.split('')) {
        await tester.tap(find.text(d).last);
        await tester.pump(const Duration(milliseconds: 120));
      }
      await tester.pump(const Duration(milliseconds: 300));
    }

    await enter('9999');
    expect(find.textContaining('4 tries left'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await enter('9999');
    }
    expect(find.textContaining('wait 30 seconds'), findsWidgets);
    // Correct PIN during cooldown does not unlock.
    await enter('1234');
    expect(unlocked, isFalse);
    // Forgot PIN still works during cooldown.
    await tester.tap(find.byKey(const ValueKey('forgot-pin')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('First school?'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '  ananda ');
    await tester.tap(find.text('Check answer'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Set a new PIN'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '5678');
    await tester.enterText(find.byType(TextField).last, '5678');
    await tester.tap(find.text('Save new PIN'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(unlocked, isTrue);
    expect(store.verifyPin('5678'), isTrue);
  });
}
