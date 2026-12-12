// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/app_icons.dart';
import 'package:khoroch/widgets/kit.dart';

/// Khoroch v7.1 palette: warm ivory, deep plum, coral accent
/// (forest+lime replaced after Salman's screenshot feedback).
void main() {
  test('light palette is ivory + plum + coral', () {
    const ink = InkTone.light;
    expect(ink.bg, const Color(0xFFF7F1E8));
    expect(ink.surface, const Color(0xFFFFFDF9));
    expect(ink.text, const Color(0xFF2A2135));
    expect(ink.forest, const Color(0xFF2E1F42)); // deep plum hero
    expect(ink.lime, const Color(0xFFFF7A59)); // coral accent
    expect(ink.onLime, const Color(0xFF2E1F42)); // dark on coral
  });

  test('dark palette is plum-black with coral primary', () {
    const ink = InkTone.dark;
    expect(ink.bg, const Color(0xFF17121F));
    expect(ink.primary, ink.lime);
    expect(ink.onPrimary, const Color(0xFF2E1F42));
  });

  test('no blue accent anywhere in either tone or categories', () {
    for (final ink in [InkTone.light, InkTone.dark]) {
      for (final c in [
        ink.bg,
        ink.surface,
        ink.surface2,
        ink.text,
        ink.textMuted,
        ink.primary,
        ink.forest,
        ink.lime,
        ink.limeSoft,
        ink.mint,
        ink.success,
        ink.warning,
        ink.danger,
      ]) {
        // Blue-dominant colours are banned as accents.
        expect(c.b, lessThanOrEqualTo(c.r + 0.22),
            reason: '$c is blue-dominant');
      }
    }
    for (final c in builtinCategories) {
      expect(c.ink.b, lessThanOrEqualTo(c.ink.g + 0.25),
          reason: '${c.label} ink is blue-dominant');
    }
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
