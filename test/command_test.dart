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
}
