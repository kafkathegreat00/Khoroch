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

  test('bangla lakh multiplier', () {
    final entries = parseLocallyAll('বাইক ১ লক্ষ');
    expect(entries.length, 1);
    expect(entries.first.amount, 100000);
    expect(entries.first.note, 'Bike');
  });

  test('bangla hajar and crore multipliers', () {
    expect(parseLocallyAll('২ হাজার টাকা বাজার').first.amount, 2000);
    expect(parseLocallyAll('এক লক্ষ টাকা').first.amount, 100000);
    expect(parseLocallyAll('১.৫ লক্ষ').first.amount, 150000);
    expect(parseLocallyAll('২ কোটি').first.amount, 20000000);
    expect(parseLocallyAll('dui lakh taka').first.amount, 200000);
  });

  test('bangla number word combinations', () {
    expect(parseLocallyAll('এক হাজার একশো এগারো টাকা').first.amount, 1111);
    expect(parseLocallyAll('ek hajar eksho egaro taka').first.amount, 1111);
    expect(parseLocallyAll('আড়াই হাজার').first.amount, 2500);
    expect(parseLocallyAll('দেড় লক্ষ').first.amount, 150000);
    expect(parseLocallyAll('সাড়ে তিন হাজার').first.amount, 3500);
    expect(parseLocallyAll('পাঁচশো টাকা বাজার').first.amount, 500);
    expect(parseLocallyAll('দুই হাজার পাঁচশো').first.amount, 2500);
    expect(parseLocallyAll('বারো শো').first.amount, 1200);
  });

  test('no amount means no entries', () {
    expect(parseLocallyAll('rickshaw diye gelam'), isEmpty);
  });

  group('date parsing', () {
    final fixedNow = DateTime(2026, 12, 10);
    DateTime on(String text) => extractDate(text, now: fixedNow);

    test('relative day words', () {
      expect(on('ajke cha 50'), DateTime(2026, 12, 10));
      expect(on('today cha 50'), DateTime(2026, 12, 10));
      expect(on('gotokal cha 50'), DateTime(2026, 12, 9));
      expect(on('গতকাল চা ৫০'), DateTime(2026, 12, 9));
      expect(on('yesterday cha 50'), DateTime(2026, 12, 9));
      expect(on('kalke cha 50'), DateTime(2026, 12, 11));
      expect(on('agamikal cha 50'), DateTime(2026, 12, 11));
      expect(on('আগামীকাল চা ৫০'), DateTime(2026, 12, 11));
      expect(on('tomorrow cha 50'), DateTime(2026, 12, 11));
      expect(on('cha 50'), DateTime(2026, 12, 10));
    });

    test('porshu is day after tomorrow, goto porshu is past', () {
      expect(on('porshu cha 50'), DateTime(2026, 12, 12));
      expect(on('পরশু চা ৫০'), DateTime(2026, 12, 12));
      expect(on('goto porshu cha 50'), DateTime(2026, 12, 8));
      expect(on('গত পরশু চা ৫০'), DateTime(2026, 12, 8));
    });

    test('tarikh means that day this month', () {
      expect(on('3 tarikh e cha 200'), DateTime(2026, 12, 3));
      expect(on('৩ তারিখে চা ২০০'), DateTime(2026, 12, 3));
      expect(on('3rd cha 200'), DateTime(2026, 12, 3));
      expect(on('tarikh 3 cha 200'), DateTime(2026, 12, 3));
      expect(on('tin tarikh cha 200'), DateTime(2026, 12, 3));
      // Future day still stays in this month.
      expect(on('15 tarikh cha 200'), DateTime(2026, 12, 15));
      // Clamped to the end of a short month, never rolling over.
      expect(extractDate('31 tarikh', now: DateTime(2026, 2, 10)),
          DateTime(2026, 2, 28));
    });

    test('month names, english and bangla', () {
      expect(on('5 December cha 200'), DateTime(2026, 12, 5));
      expect(on('December 5 cha 200'), DateTime(2026, 12, 5));
      expect(on('5 dec cha 200'), DateTime(2026, 12, 5));
      expect(on('৫ ডিসেম্বর চা ২০০'), DateTime(2026, 12, 5));
      expect(on('ডিসেম্বরের ৫ তারিখ চা ২০০'), DateTime(2026, 12, 5));
      expect(on('December 5, 2025 cha 200'), DateTime(2025, 12, 5));
      // Bangla calendar month: 5 Boishakh is about 18 April.
      final boishakh = on('5 boishakh cha 200');
      expect(boishakh.month, 4);
      expect(boishakh.day, 18);
    });

    test('din age, last week, iso', () {
      expect(on('2 din age cha 200'), DateTime(2026, 12, 8));
      expect(on('২ দিন আগে চা ২০০'), DateTime(2026, 12, 8));
      expect(on('dui din age cha 200'), DateTime(2026, 12, 8));
      expect(on('3 days ago cha 200'), DateTime(2026, 12, 7));
      expect(on('2 din pore cha 200'), DateTime(2026, 12, 12));
      expect(on('last week cha 200'), DateTime(2026, 12, 3));
      expect(on('goto soptaho cha 200'), DateTime(2026, 12, 3));
      expect(on('গত সপ্তাহ চা ২০০'), DateTime(2026, 12, 3));
      expect(on('2026-11-25 cha 200'), DateTime(2026, 11, 25));
    });

    test('gotokal 200 taka', () {
      final entries = parseLocallyAll('gotokal 200 taka');
      final now = DateTime.now();
      final yesterday =
          DateTime(now.year, now.month, now.day)
              .subtract(const Duration(days: 1));
      expect(entries.length, 1);
      expect(entries.first.amount, 200);
      expect(entries.first.date, yesterday);
    });

    test('tarikh number is a date, not the amount', () {
      final entries = parseLocallyAll('3 tarikh e 200 taka cha');
      final now = DateTime.now();
      expect(entries.length, 1);
      expect(entries.first.amount, 200);
      expect(entries.first.note, 'Tea');
      expect(entries.first.categoryId, 'food');
      expect(entries.first.date, DateTime(now.year, now.month, 3));

      final bangla = parseLocallyAll('৩ তারিখে ২০০ টাকা চা');
      expect(bangla.length, 1);
      expect(bangla.first.amount, 200);
      expect(bangla.first.note, 'Tea');
      expect(bangla.first.date, DateTime(now.year, now.month, 3));

      expect(parseLocallyAll('5 december 200 taka cha').first.amount,
          200);
      expect(
          parseLocallyAll('december 5 e 200 taka cha').first.amount, 200);
      expect(parseLocallyAll('2026-12-01 200 taka cha').first.amount,
          200);
      expect(parseLocallyAll('2026-12-01 200 taka cha').first.date,
          DateTime(2026, 12, 1));
      expect(parseLocallyAll('2 din age 300 taka bazar').first.amount,
          300);
      // A year-shaped amount followed by taka stays money.
      expect(parseLocallyAll('5 december 2025 taka cha').first.amount,
          2025);
    });

    test('date words are stripped from the title', () {
      expect(cleanNote('gotokal 200 taka cha'), 'Tea');
      expect(cleanNote('porshu cha 50 taka'), 'Tea');
      expect(cleanNote('3 tarikh december cha 200 taka'), 'Tea');
      expect(cleanNote('last week bazar 500 taka'), 'Groceries');
      expect(parseLocallyAll('gotokal 200 taka cha').first.note, 'Tea');
    });

    test('quantity and duration numbers are not amounts', () {
      expect(parseLocallyAll('2 ta cigarette 40 taka').first.amount, 40);
      expect(parseLocallyAll('dui ta cigarette pachsho taka').first.amount,
          500);
      expect(parseLocallyAll('hotel 2 din 3000 taka').first.amount, 3000);
      // A number too big to be a day stays money.
      expect(parseLocallyAll('cha 50 december e').first.amount, 50);
    });

    test('month day year with comma is one entry', () {
      final entries = parseLocallyAll('december 5, 2025 cha 200');
      expect(entries.length, 1);
      expect(entries.first.amount, 200);
      expect(entries.first.date, DateTime(2025, 12, 5));
    });

    test('dated long story still splits shirt fare singara', () {
      final entries = parseLocallyAll(
          'gotokal 599 taka shirt kine pore clg e gechi 20 tk vara '
          'diye tarpor singara puri khaisi 40 tk');
      final now = DateTime.now();
      final yesterday =
          DateTime(now.year, now.month, now.day)
              .subtract(const Duration(days: 1));
      expect(entries.length, 3);
      expect(entries.map((e) => e.amount), [599, 20, 40]);
      expect(entries.every((e) => e.date == yesterday), isTrue);
    });
  });

  test('exact regressions: 1111 and bike 1 lakh', () {
    expect(parseLocallyAll('ek hajar eksho egaro').first.amount, 1111);
    final bike = parseLocallyAll('bike 1 lakh');
    expect(bike.length, 1);
    expect(bike.first.amount, 100000);
    expect(bike.first.note, 'Bike');
  });
}
