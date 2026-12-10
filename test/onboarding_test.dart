// ignore_for_file: type=lint
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/services/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('fresh install shows onboarding', () async {
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    expect(store.loaded, isTrue);
    expect(store.onboarded, isFalse);
  });

  test('old v4 flag does not hide the landing', () async {
    SharedPreferences.setMockInitialValues({'onboarded_v4': true});
    final store = Store();
    await store.load();
    expect(store.onboarded, isFalse);
  });

  test('completing onboarding persists', () async {
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    await store.completeOnboarding('Salman');
    final again = Store();
    await again.load();
    expect(again.onboarded, isTrue);
    expect(again.userName, 'Salman');
  });
}
