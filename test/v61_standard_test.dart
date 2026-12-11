// ignore_for_file: type=lint
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/services/parser.dart';
import 'package:khoroch/widgets/app_icons.dart';
import 'package:khoroch/widgets/motion.dart';

/// Khoroch v6.1 — the standard rebuild. Pins the standard
/// behaviour: the greeting, the taka formatting, the minimal
/// one-colour standard icons, and the typed-AI parser the
/// composer leans on (the proven v5 engine, unchanged).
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

  group('standard icons — minimal, one colour, SF-Symbol style', () {
    test('every built-in category maps to a standard Cupertino icon', () {
      for (final c in builtinCategories) {
        final icon = iconForCategory(c.iconName);
        expect(icon, isA<IconData>());
        // CupertinoIcons live in the CupertinoIcons font family.
        expect(icon.fontFamily, 'CupertinoIcons');
      }
    });

    test('main categories are visually distinct', () {
      expect(iconForCategory('transport'), isNot(iconForCategory('food')));
      expect(iconForCategory('food'), isNot(iconForCategory('groceries')));
      expect(iconForCategory('home'), isNot(iconForCategory('study')));
      expect(iconForCategory('health'), isNot(iconForCategory('gaming')));
    });

    test('unknown names fall back to the standard receipt icon', () {
      expect(iconForCategory('something-made-up'), CupertinoIcons.doc_text);
    });

    test('CategoryDef.icon is the same standard icon', () {
      final food = builtinCategories.firstWhere((c) => c.id == 'food');
      expect(food.icon, CupertinoIcons.bag);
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
      expect(entries.map((e) => e.amount).toList(), [599, 20, 40]);
    });

    test('self-correction keeps only the final intent', () {
      final entries = parseLocallyAll('cha 80 na na coffee 120 taka');
      expect(entries.length, 1);
      expect(entries.first.amount, 120);
    });

    test('ancholik words are understood', () {
      final entries = parseLocallyAll('ajke 120 teka rickshaw bara disi');
      expect(entries.length, 1);
      expect(entries.first.amount, 120);
      expect(entries.first.categoryId, 'transport');
    });

    test('typed debt is parsed', () {
      final entries = parseLocallyAll('Rahim ke 500 teka dhar disi');
      expect(entries.length, 1);
      expect(entries.first.kind, EntryKind.debt);
      expect(entries.first.person, 'Rahim');
    });

    test('no amount, no money intent -> nothing saved', () {
      expect(parseLocallyAll('ajke kemon acho'), isEmpty);
      expect(parseLocallyAll(''), isEmpty);
    });
  });
}
