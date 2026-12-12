// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/theme/tokens.dart';

/// v7.2 design-token system: semantic tokens are the source of
/// truth; InkTone/K are compatibility views over them.
void main() {
  test('light tokens are off-white + soft black + muted orange', () {
    const c = DTColorTokens.light;
    expect(c.bg, const Color(0xFFF6F3EE));
    expect(c.surface, const Color(0xFFFCFAF6));
    expect(c.ink, const Color(0xFF161412));
    expect(c.accent, const Color(0xFFC75B2B)); // clay
    expect(c.hero, const Color(0xFF161412)); // indigo night
    expect(c.onHero, const Color(0xFFF6F3EE));
  });

  test('dark tokens are soft black with muted orange', () {
    const c = DTColorTokens.dark;
    expect(c.bg, const Color(0xFF161412));
    expect(c.accent, const Color(0xFFD97A4A));
    expect(c.ink, const Color(0xFFF6F3EE));
  });

  test('InkTone resolves to tokens, no second palette', () {
    expect(InkTone.light.bg, DTColorTokens.light.bg);
    expect(InkTone.light.forest, DTColorTokens.light.hero);
    expect(InkTone.light.lime, DTColorTokens.light.accent);
    expect(InkTone.light.onLime, DTColorTokens.light.onAccent);
    expect(InkTone.dark.primary, DTColorTokens.dark.accent);
    expect(InkTone.light.primary, DTColorTokens.light.ink);
  });

  test('scale tokens: spacing, radius, icon, motion, type', () {
    expect(DTSpacing.formLabelGap, 8);
    expect(DTSpacing.formInputGap, 20);
    expect(DTSpacing.formGroupGap, 24);
    expect(DTSpacing.formHelperGap, 4);
    expect(DTRadius.sm, 10);
    expect(DTRadius.pill, 999);
    expect(DTIcon.touch, 44);
    expect(DTMotion.pressScale, 0.97);
    expect(DTMotion.springStiffness, 190);
    expect(DTFontSize.displayLg, 56);
    expect(K.s16, DTSpacing.lg);
    expect(K.r24, DTRadius.lg);
    expect(K.spring, DTMotion.springCurve);
  });

  test('category inks come from tokens', () {
    expect(builtinCategories.first.inkValue, DTCategoryInk.transport);
    expect(categoryInkPalette, DTCategoryInk.palette);
  });

  test('muted orange accent, soft black hero (v9.1)', () {
    expect(InkTone.light.lime, const Color(0xFFC75B2B));
    expect(InkTone.dark.lime, const Color(0xFFD97A4A));
  });
}
