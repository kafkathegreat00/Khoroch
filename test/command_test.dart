// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/services/command.dart';
import 'package:khoroch/services/store.dart';

void main() {
  test('local command: set budget in Banglish', () {
    final store = Store();
    final result = interpretLocalCommand(store, 'budget 8000 kore dao');
    expect(result.actions.length, 1);
    expect(result.actions.first.type, 'set_budget');
    expect(result.actions.first.args['amount'], 8000);
  });

  test('local command: delete last is destructive', () {
    final store = Store();
    store.expenses = [
      Expense(
        id: 'e1',
        amount: 50,
        categoryId: 'hangout',
        note: 'Tea',
        date: DateTime.now(),
        createdAt: DateTime.now(),
      ),
    ];
    final result = interpretLocalCommand(store, 'last khoroch ta delete koro');
    expect(result.actions.first.type, 'delete_last');
    expect(result.needsConfirm, isTrue);
  });

  test('local command: settle debt by person', () {
    final store = Store();
    store.debts = [
      Debt(
        id: 'd1',
        person: 'Rahim',
        amount: 500,
        direction: DebtDirection.owedToMe,
        note: 'Loan to Rahim',
        date: DateTime.now(),
        createdAt: DateTime.now(),
      ),
    ];
    final result =
        interpretLocalCommand(store, 'Rahim er debt settle koro');
    expect(result.actions.first.type, 'settle_debt');
    expect(result.actions.first.args['person'], 'Rahim');
  });

  test('local command: multiple actions in one command', () {
    final store = Store();
    store.expenses = [
      Expense(
        id: 'e1',
        amount: 50,
        categoryId: 'hangout',
        note: 'Tea',
        date: DateTime.now(),
        createdAt: DateTime.now(),
      ),
    ];
    final result = interpretLocalCommand(
        store, 'budget 8000 kore dao ar last khoroch delete koro');
    expect(result.actions.length, 2);
    expect(result.actions[0].type, 'set_budget');
    expect(result.actions[1].type, 'delete_last');
    expect(result.needsConfirm, isTrue);
  });

  test('local command: long story adds split entries', () {
    final store = Store();
    final result = interpretLocalCommand(store,
        'ajke ami 599 taka shirt kine pore clg e gechi 20 tk vara '
        'diye tarpor singara puri khaisi 40 tk');
    final entries = result.actions
        .expand((a) => (a.args['entries'] as List?) ?? const [])
        .toList();
    expect(entries.length, 3);
  });

  test('local command: tarikh number is date, not amount', () {
    final store = Store();
    final result =
        interpretLocalCommand(store, '3 tarikh e 200 taka cha');
    expect(result.actions.length, 1);
    expect(result.actions.first.type, 'add_entries');
    final entries = result.actions.first.args['entries'] as List;
    expect(entries.length, 1);
    expect(entries.first['amount'], 200);
    expect(entries.first['note'], 'Tea');
    expect((entries.first['date'] as String).substring(8), '03');
  });

  test('local command: gotokal dates the entry yesterday', () {
    final store = Store();
    final result =
        interpretLocalCommand(store, 'gotokal 200 taka cha');
    final entries = result.actions.first.args['entries'] as List;
    final now = DateTime.now();
    final yesterday =
        DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 1));
    expect(entries.first['amount'], 200);
    expect(entries.first['date'],
        yesterday.toIso8601String().substring(0, 10));
  });
}
