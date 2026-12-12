// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/app_icons.dart';
import 'package:khoroch/widgets/kit.dart';

/// Khoroch v7.2 design tokens: mist lilac, indigo night, moon gold
/// accent (Claude-AI-inspired, via design_tokens.dart).
void main() {
  test('light palette is mist + indigo + moon gold', () {
    const ink = InkTone.light;
    expect(ink.bg, const Color(0xFFFBF3E4));
    expect(ink.surface, const Color(0xFFFFFBF0));
    expect(ink.text, const Color(0xFF1B2A4A));
    expect(ink.forest, const Color(0xFF1B2A4A)); // indigo night hero
    expect(ink.lime, const Color(0xFFD9552C)); // moon-gold accent
    expect(ink.onLime, const Color(0xFFFFFFFF)); // dark ink on moon gold
  });

  test('dark palette is indigo night with moon-gold primary', () {
    const ink = InkTone.dark;
    expect(ink.bg, const Color(0xFF121A2E));
    expect(ink.primary, ink.lime);
    expect(ink.onPrimary, const Color(0xFF2A1D00));
  });

  test('moon-gold accent, indigo hero (Sahu style)', () {
    expect(InkTone.light.lime, const Color(0xFFD9552C));
    expect(InkTone.dark.lime, const Color(0xFFE9A426));
  });

  test('category icons are Material, distinct for main categories', () {
    final icons = builtinCategories.map((c) => c.icon).toSet();
    expect(icons.length, greaterThanOrEqualTo(9));
    expect(iconForCategory('unknown-thing'), Icons.receipt_long_outlined);
    expect(iconForCategory('food'), Icons.restaurant_outlined);
  });

  test('budgetPercent clamps', () {
    expect(budgetPercent(50, 100), 0.5);
    expect(budgetPercent(150, 100), 1.0);
    expect(budgetPercent(50, 0), 0);
  });

  test('monthGrid is Monday-first', () {
    // 2026-12-01 is a Tuesday -> one blank, then the 1st.
    final dec = monthGrid(DateTime(2026, 12));
    expect(dec.first, isNull);
    expect(dec[1]!.day, 1);
    expect(dec.whereType<DateTime>().length, 31);
    // 2026-06-01 is a Monday -> no blanks.
    expect(monthGrid(DateTime(2026, 6)).first!.day, 1);
    // 2026-02-01 is a Sunday -> six blanks, 28 days.
    final feb = monthGrid(DateTime(2026, 2));
    expect(feb.where((c) => c == null).length, 6);
    expect(feb.whereType<DateTime>().length, 28);
  });

  test('expense wallet defaults to Cash and round-trips', () {
    final e = Expense(
      id: 'e1',
      amount: 50,
      categoryId: 'food',
      note: 'Cha',
      date: DateTime(2026, 12, 12),
      createdAt: DateTime(2026, 12, 12),
    );
    expect(e.wallet, 'Cash');
    final back = Expense.fromJson(e.copyWith(wallet: 'bKash').toJson());
    expect(back.wallet, 'bKash');
    // Old saved data without a wallet still loads.
    final old = e.toJson()..remove('wallet');
    expect(Expense.fromJson(old).wallet, 'Cash');
  });
}
