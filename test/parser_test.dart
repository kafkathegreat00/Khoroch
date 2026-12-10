// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/services/parser.dart';

void main() {
  test('banglish rickshaw', () {
    final entries = parseLocallyAll('ajke 120 taka rickshaw');
    expect(entries.length, 1);
    expect(entries.first.amount, 120);
    expect(entries.first.categoryId, 'transport');
  });

  test('bangla digit + food', () {
    final entries = parseLocallyAll('আজকে ২৫০ টাকা বিরিয়ানি');
    expect(entries.first.amount, 250);
    expect(entries.first.categoryId, 'food');
  });

  test('number words', () {
    final entries = parseLocallyAll('pachsho taka bazar');
    expect(entries.first.amount, 500);
    expect(entries.first.categoryId, 'groceries');
  });

  test('hajar multiplier', () {
    final entries = parseLocallyAll('2 hajar taka basha vara');
    expect(entries.first.amount, 2000);
  });

  test('self-correction keeps only final intent', () {
    final entries =
        parseLocallyAll('gari bhara na na na cigarette 60 taka');
    expect(entries.length, 1);
    expect(entries.first.amount, 60);
    expect(entries.first.categoryId, 'smoking');
  });

  test('multiple expenses in one utterance', () {
    final entries = parseLocallyAll('120 taka rickshaw ar 50 taka cha');
    expect(entries.length, 2);
    expect(entries[0].amount, 120);
    expect(entries[1].amount, 50);
  });

  test('debt owed to me', () {
    final entries = parseLocallyAll('Rahim ke 500 taka dhar dilam');
    expect(entries.length, 1);
    expect(entries.first.kind, EntryKind.debt);
    expect(entries.first.direction, DebtDirection.owedToMe);
    expect(entries.first.person, 'Rahim');
    expect(entries.first.amount, 500);
  });

  test('debt I owe', () {
    final entries =
        parseLocallyAll('Rahim er kach theke 500 taka dhar nilam');
    expect(entries.first.kind, EntryKind.debt);
    expect(entries.first.direction, DebtDirection.iOwe);
    expect(entries.first.person, 'Rahim');
  });

  test('bangla sentence title organizes to clean english', () {
    expect(cleanNote('মোবাইল কিনতে লাগছে আমার প্রায়'), 'Mobile');
  });

  test('long story splits into separate expenses', () {
    final entries = parseLocallyAll(
        'ajke ami 599 taka shirt kine pore clg e gechi 20 tk vara '
        'diye tarpor singara puri khaisi 40 tk');
    expect(entries.length, 3);
    expect(entries[0].amount, 599);
    expect(entries[0].note, 'Shirt');
    expect(entries[0].categoryId, 'shopping');
    expect(entries[1].amount, 20);
    expect(entries[1].categoryId, 'transport');
    expect(entries[2].amount, 40);
    expect(entries[2].note, 'Singara Puri');
    expect(entries[2].categoryId, 'food');
  });

  test('amounts without connectors still split', () {
    final entries =
        parseLocallyAll('shirt 599 vara 20 singara 40');
    expect(entries.length, 3);
    expect(entries.map((e) => e.amount), [599, 20, 40]);
  });

  test('one amount with two items stays one entry', () {
    final entries = parseLocallyAll('cha ar singara 80 taka');
    expect(entries.length, 1);
    expect(entries.first.amount, 80);
  });

  test('no amount means no entries', () {
    expect(parseLocallyAll('rickshaw diye gelam'), isEmpty);
  });
}
