// ignore_for_file: type=lint
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/services/l10n.dart';
import 'package:khoroch/services/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v10.3.6: full backup/restore (data only lived on the phone
/// with a CSV copy that could not come back), CSV now carries
/// type + wallet, Bangla strings for the new flow.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => L10n.current = AppLanguage.english);

  Future<Store> seeded() async {
    SharedPreferences.setMockInitialValues({});
    final s = Store();
    await s.load();
    final now = DateTime(2026, 12, 18);
    await s.addExpense(Expense(
      id: 'e1',
      amount: 599,
      categoryId: 'food',
      note: 'shirt "lal"',
      date: now,
      createdAt: now,
      wallet: 'bKash',
    ));
    await s.addExpense(Expense(
      id: 'e2',
      amount: 5000,
      categoryId: 'salary',
      note: 'salary',
      date: now,
      createdAt: now,
      isIncome: true,
    ));
    await s.addDebt(Debt(
      id: 'd1',
      person: 'Jihad "vaiya"',
      amount: 300,
      direction: DebtDirection.owedToMe,
      note: 'cha',
      date: now,
      createdAt: now,
    ));
    await s.setBudget(20000);
    await s.setPin('1234');
    await s.setGroqKey('secret-key');
    return s;
  }

  test('backup round-trips and carries no secrets', () async {
    final s = await seeded();
    final backup = s.exportBackup();
    expect(backup.contains('secret-key'), isFalse);
    expect(backup.contains('1234'), isFalse);
    expect(s.previewBackup(backup), (expenses: 2, debts: 1));

    final fresh = Store();
    SharedPreferences.setMockInitialValues({});
    await fresh.load();
    expect(fresh.expenses, isEmpty);
    await fresh.restoreBackup(backup);
    expect(fresh.expenses.length, 2);
    expect(fresh.debts.single.person, 'Jihad "vaiya"');
    expect(fresh.monthlyBudget, 20000);
    expect(fresh.pinSet, isFalse);
  });

  test('wrong paste is rejected and data survives', () async {
    final s = await seeded();
    for (final bad in ['', 'hello', '{"app":"other"}', '[1,2]']) {
      expect(() => s.previewBackup(bad), throwsFormatException);
    }
    expect(s.expenses.length, 2);
  });

  test('restore returns previous state for undo', () async {
    final s = await seeded();
    final empty = Store();
    SharedPreferences.setMockInitialValues({});
    await empty.load();
    final previous = await s.restoreBackup(empty.exportBackup());
    expect(s.expenses, isEmpty);
    await s.restoreBackup(previous);
    expect(s.expenses.length, 2);
    expect(s.pinSet, isTrue);
  });

  test('csv carries type, wallet and escaped quotes', () async {
    final s = await seeded();
    final csv = s.exportCsv();
    expect(csv, contains('date,note,category,type,wallet,amount'));
    expect(csv, contains('"shirt ""lal"""'));
    expect(csv, contains(',expense,"bKash",599'));
    expect(csv, contains(',income,"Cash",5000'));
    expect(csv, contains('"Jihad ""vaiya""",owes me,300'));
  });

  test('bangla backup strings', () {
    L10n.current = AppLanguage.bangla;
    expect('Copy full backup'.tr, 'সম্পূর্ণ ব্যাকআপ অনুলিপি করুন');
    expect('Restore backup'.tr, 'ব্যাকআপ পুনরুদ্ধার করুন');
    final s =
        'Backup has 2 entries and 1 debts. This phone has 3 entries and 0 debts. Restoring replaces them.'
            .tr;
    expect(s, contains('ব্যাকআপে ২টি এন্ট্রি'));
    expect(s, contains('এই ফোনে ৩টি এন্ট্রি'));
  });
}
