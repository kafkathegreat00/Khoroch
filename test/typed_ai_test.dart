// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/services/parser.dart';

/// Typed AI mode (v5.0, voice removed): everything the user types
/// in natural Bangla/Banglish/English must be understood and
/// organised by the offline parser (Groq chat does the same
/// remotely when a key is saved).
void main() {
  test('Bangla number words: ek hajar eksho egaro = 1111', () {
    final entries = parseLocallyAll('এক হাজার একশো এগারো টাকা চা');
    expect(entries.length, 1);
    expect(entries.first.amount, 1111);
    expect(entries.first.note, 'Tea');
  });

  test('lakh scale: bike 1 lakh = 100000', () {
    final entries = parseLocallyAll('বাইক ১ লক্ষ');
    expect(entries.length, 1);
    expect(entries.first.amount, 100000);
    expect(entries.first.note, 'Bike');
  });

  test('long typed story splits into three entries', () {
    final entries = parseLocallyAll(
        'ajke ami 599 taka shirt kine pore clg e gechi 20 tk vara '
        'diye tarpor singara puri khaisi 40 tk');
    expect(entries.length, 3);
    expect(entries.map((e) => e.amount).toList(), [599, 20, 40]);
    expect(entries[1].note, 'College fare');
    expect(entries[2].note, 'Singara Puri');
  });

  test('self-correction in typed text keeps only the final intent', () {
    final entries = parseLocallyAll('cha 80 na na coffee 120 taka');
    expect(entries.length, 1);
    expect(entries.first.amount, 120);
    expect(entries.first.note, 'Coffee');
  });

  test('date in typed text: gotokal keeps amount, sets yesterday', () {
    final now = DateTime(2026, 12, 12);
    final entries = parseLocallyAll('gotokal 200 taka cha');
    expect(entries.length, 1);
    expect(entries.first.amount, 200);
    expect(
        extractDate('gotokal 200 taka cha', now: now), DateTime(2026, 12, 11));
  });

  test('tarikh is a date, never the amount', () {
    final now = DateTime(2026, 12, 12);
    final entries = parseLocallyAll('3 tarikh e 200 taka cha');
    expect(entries.length, 1);
    expect(entries.first.amount, 200);
    expect(entries.first.note, 'Tea');
    expect(extractDate('3 tarikh e 200 taka cha', now: now),
        DateTime(2026, 12, 3));
  });

  test('ancholik typed words are understood', () {
    final entries = parseLocallyAll('ajke 120 teka rickshaw bara disi');
    expect(entries.length, 1);
    expect(entries.first.amount, 120);
    expect(entries.first.categoryId, 'transport');
  });

  test('typed debt with dialect spelling', () {
    final entries = parseLocallyAll('Rahim ke 500 teka dhar disi');
    expect(entries.length, 1);
    expect(entries.first.kind, EntryKind.debt);
    expect(entries.first.direction, DebtDirection.owedToMe);
    expect(entries.first.person, 'Rahim');
  });

  test('no amount, no money intent -> nothing saved', () {
    expect(parseLocallyAll('ajke kemon acho'), isEmpty);
    expect(parseLocallyAll(''), isEmpty);
  });

  test('mixed Banglish command words still parse the expense', () {
    final entries = parseLocallyAll('ami ajke 250 taka bazar korlam');
    expect(entries.length, 1);
    expect(entries.first.amount, 250);
    expect(entries.first.categoryId, 'groceries');
  });
}
