// ignore_for_file: type=lint
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/services/parser.dart';
import 'package:khoroch/widgets/poster.dart';

/// Khoroch v6: the poster hero greeting, the taka formatting the
/// hero prints, and the typed-AI parser the composer leans on.
/// The parser itself is the proven v5 engine; these tests pin the
/// v6-facing behaviour so the rewrite cannot silently lose it.
void main() {
  group('greetingFor', () {
    test('morning / afternoon / evening / night', () {
      expect(greetingFor(DateTime(2026, 12, 12, 8)), 'Good morning');
      expect(greetingFor(DateTime(2026, 12, 12, 14)), 'Good afternoon');
      expect(greetingFor(DateTime(2026, 12, 12, 19)), 'Good evening');
      expect(greetingFor(DateTime(2026, 12, 12, 23)), 'Good night');
      expect(greetingFor(DateTime(2026, 12, 12, 3)), 'Good night');
    });
  });

  group('taka', () {
    test('formats with commas and the ৳ mark', () {
      expect(taka(1111), '৳1,111');
      expect(taka(100000), '৳100,000');
      expect(taka(50), '৳50');
    });
  });

  group('typed AI — Bangla numbers', () {
    test('এক হাজার একশো এগারো = 1111', () {
      final entries = parseLocallyAll('cha এক হাজার একশো এগারো');
      expect(entries, isNotEmpty);
      expect(entries.first.amount, 1111);
    });

    test('১ লক্ষ = 100,000', () {
      final entries = parseLocallyAll('bike ১ লক্ষ');
      expect(entries, isNotEmpty);
      expect(entries.first.amount, 100000);
    });
  });

  group('typed AI — stories and corrections', () {
    test('one long story splits into three entries', () {
      final entries = parseLocallyAll(
        'ajke ami 599 taka shirt kine pore clg e gechi 20 tk vara diye '
        'tarpor singara puri khaisi 40 tk',
      );
      expect(entries.length, 3);
      expect(
        entries.map((e) => e.amount).toList(),
        [599, 20, 40],
      );
    });

    test('self-correction keeps only the final intent', () {
      final entries = parseLocallyAll('gari bhara na na cigarette 60 taka');
      expect(entries.length, 1);
      expect(entries.first.amount, 60);
      expect(entries.first.note.toLowerCase(), contains('cigarette'));
    });

    test('ancholik teka / bara are understood', () {
      final entries = parseLocallyAll('rickshaw bara 120 teka');
      expect(entries, isNotEmpty);
      expect(entries.first.amount, 120);
    });
  });

  group('typed AI — dates', () {
    test('gotokal parses to yesterday', () {
      final entries = parseLocallyAll('gotokal cha 50');
      expect(entries, isNotEmpty);
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      expect(entries.first.date.day, yesterday.day);
    });

    test('3 tarikh parses to day 3 of this month', () {
      final entries = parseLocallyAll('3 tarikh e cha 200 taka');
      expect(entries, isNotEmpty);
      expect(entries.first.date.day, 3);
      expect(entries.first.amount, 200);
    });
  });

  group('typed AI — debts', () {
    test('lending parses as a debt', () {
      final entries = parseLocallyAll('Rahim ke 500 dhar dilam');
      expect(entries, isNotEmpty);
      expect(entries.first.kind, EntryKind.debt);
      expect(entries.first.amount, 500);
      expect(entries.first.direction, DebtDirection.owedToMe);
    });
  });

  test('no amount means no entry is saved', () {
    expect(parseLocallyAll('hello kemon acho'), isEmpty);
  });
}
