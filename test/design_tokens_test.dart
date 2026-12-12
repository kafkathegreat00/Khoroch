// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/theme/tokens.dart';

/// v7.2 design-token system: semantic tokens are the source of
/// truth; InkTone/K are compatibility views over them.
void main() {
  test('light tokens are warm mist + indigo + moon gold', () {
    const c = DTColorTokens.light;
    expect(c.bg, const Color(0xFFE9EAF3));
    expect(c.surface, const Color(0xFFF7F7FC));
    expect(c.ink, const Color(0xFF1B2340));
    expect(c.accent, const Color(0xFFC9932F)); // clay
    expect(c.hero, const Color(0xFF141B36)); // indigo night
    expect(c.onHero, const Color(0xFFF3EAD3));
  });

  test('dark tokens are indigo night with moon gold', () {
    const c = DTColorTokens.dark;
    expect(c.bg, const Color(0xFF0E1326));
    expect(c.accent, const Color(0xFFE8C476));
    expect(c.ink, const Color(0xFFEDEAF6));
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

  test('moon-gold accent, indigo hero (Sahu style)', () {
    expect(InkTone.light.lime, const Color(0xFFC9932F));
    expect(InkTone.dark.lime, const Color(0xFFE8C476));
  });
}
