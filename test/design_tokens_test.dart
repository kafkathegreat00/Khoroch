// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/theme/tokens.dart';

/// v10 design-token system: semantic tokens are the source of
/// truth; InkTone/K are compatibility views over them.
void main() {
  test('light tokens are Salman v10.1 palette', () {
    const c = DTColorTokens.light;
    expect(c.bg, const Color(0xFFFAF3E7));
    expect(c.surface, const Color(0xFFFFFFFF));
    expect(c.ink, const Color(0xFF2A1D16));
    expect(c.accent, const Color(0xFFD96C27)); // orange
    expect(c.hero, const Color(0xFF2A1D16)); // deep espresso
    expect(c.onHero, const Color(0xFFFAF3E7)); // cream
  });

  test('dark tokens derived from v10.1 palette', () {
    const c = DTColorTokens.dark;
    expect(c.bg, const Color(0xFF1E150F));
    expect(c.accent, const Color(0xFFF08A3C));
    expect(c.ink, const Color(0xFFFAF3E7));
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
    expect(DTMotion.pressScale, 0.96);
    expect(DTMotion.springStiffness, 215);
    expect(DTFontSize.displayLg, 56);
    expect(K.s16, DTSpacing.lg);
    expect(K.r24, DTRadius.lg);
    expect(K.spring, DTMotion.springCurve);
  });

  test('category inks come from tokens', () {
    expect(builtinCategories.first.inkValue, DTCategoryInk.transport);
    expect(categoryInkPalette, DTCategoryInk.palette);
  });

  test('orange accent, deep espresso hero (v10.1)', () {
    expect(InkTone.light.lime, const Color(0xFFD96C27));
    expect(InkTone.dark.lime, const Color(0xFFF08A3C));
  });
}
