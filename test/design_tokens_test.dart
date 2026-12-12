// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/theme/tokens.dart';

/// v7.2 design-token system: semantic tokens are the source of
/// truth; InkTone/K are compatibility views over them.
void main() {
  test('light tokens are warm ivory + charcoal + clay', () {
    const c = DTColorTokens.light;
    expect(c.bg, const Color(0xFFF2EDE3));
    expect(c.surface, const Color(0xFFFAF7F0));
    expect(c.ink, const Color(0xFF2B2620));
    expect(c.accent, const Color(0xFFC05F3C)); // clay
    expect(c.hero, const Color(0xFF2E2A24)); // warm charcoal
    expect(c.onHero, const Color(0xFFF5EFE3));
  });

  test('dark tokens are warm charcoal with lighter clay', () {
    const c = DTColorTokens.dark;
    expect(c.bg, const Color(0xFF211F1C));
    expect(c.accent, const Color(0xFFD9825F));
    expect(c.ink, const Color(0xFFF0EADD));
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
    expect(DTRadius.sm, 12);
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

  test('no blue-dominant token colours', () {
    for (final c in [DTColorTokens.light, DTColorTokens.dark]) {
      for (final col in [
        c.bg,
        c.surface,
        c.surfaceRaised,
        c.surfaceMuted,
        c.ink,
        c.inkMuted,
        c.accent,
        c.accentSoft,
        c.hero,
        c.success,
        c.danger,
        c.warning,
      ]) {
        expect(col.b, lessThanOrEqualTo(col.r + 0.22),
            reason: '$col is blue-dominant');
      }
    }
  });
}
