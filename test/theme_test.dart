// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/app_icons.dart';
import 'package:khoroch/widgets/kit.dart';

/// Khoroch v10.1 palette via design_tokens.dart.
void main() {
  test('light palette is Salman v10.1 palette', () {
    const ink = InkTone.light;
    expect(ink.bg, const Color(0xFFFAF3E7));
    expect(ink.surface, const Color(0xFFFFFFFF)); // white card on cream
    expect(ink.text, const Color(0xFF2A1D16));
    expect(ink.forest, const Color(0xFF2A1D16)); // deep espresso hero
    expect(ink.lime, const Color(0xFFD96C27)); // orange expense
    expect(ink.onLime, const Color(0xFFFFF7EA)); // cream on orange
  });

  test('dark palette derived from v10.1 palette', () {
    const ink = InkTone.dark;
    expect(ink.bg, const Color(0xFF1E150F));
    expect(ink.primary, ink.lime);
    expect(ink.onPrimary, const Color(0xFF2A1D16)); // espresso on light orange
  });

  test('orange accent, deep espresso hero (v10.1)', () {
    expect(InkTone.light.lime, const Color(0xFFD96C27));
    expect(InkTone.dark.lime, const Color(0xFFF08A3C));
    expect(InkTone.light.success, const Color(0xFF66713B));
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
