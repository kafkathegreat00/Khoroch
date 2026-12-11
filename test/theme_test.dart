// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/theme/tokens.dart';

/// Khoroch v6 palette (2026-12-12, Spendrova rebuild): iOS system
/// grey background, white cards, charcoal ink, vivid lime accent,
/// mint, charcoal primary (black pills). These tests pin the tokens
/// so a later tweak cannot silently bring the old emerald canvas
/// or a blue accent back.
void main() {
  test('light palette is iOS grey + white + charcoal + lime', () {
    const ink = InkTone.light;
    expect(ink.bg, const Color(0xFFF2F2F7)); // iOS system grey
    expect(ink.surface, const Color(0xFFFFFFFF)); // white card
    expect(ink.surface2, const Color(0xFFE5E5EA));
    expect(ink.text, const Color(0xFF201F1F)); // charcoal
    expect(ink.primary, const Color(0xFF201F1F)); // charcoal pills
    expect(ink.accent, const Color(0xFF201F1F)); // charcoal, one dark
    expect(ink.lime, const Color(0xFFCEF62E)); // vivid lime
    expect(ink.mint, const Color(0xFF30E48D)); // mint
    expect(ink.primarySoft, const Color(0xFFEFF7C9)); // soft lime tint
    expect(ink.onPrimary, const Color(0xFFFFFFFF));
    expect(ink.onLime, const Color(0xFF201F1F));
  });

  test('dark palette is charcoal with a lime primary', () {
    const ink = InkTone.dark;
    expect(ink.bg, const Color(0xFF201F1F));
    expect(ink.surface, const Color(0xFF2C2B2B));
    expect(ink.text, const Color(0xFFFFFFFF));
    expect(ink.primary, const Color(0xFFCEF62E));
    expect(ink.accent, const Color(0xFF201F1F));
    expect(ink.onAccent, const Color(0xFFFFFFFF));
  });

  test('no blue accent anywhere in either tone', () {
    bool hasBlue(Color c) => c.b > c.r && c.b > c.g + 20;
    for (final ink in [InkTone.light, InkTone.dark]) {
      for (final c in [
        ink.bg,
        ink.surface,
        ink.surface2,
        ink.primary,
        ink.accent,
        ink.lime,
        ink.mint,
        ink.primarySoft,
        ink.success,
        ink.text,
      ]) {
        expect(hasBlue(c), isFalse, reason: 'blue in $c');
      }
    }
  });

  test('light text on light bg has strong contrast', () {
    const ink = InkTone.light;
    // Luminance gap: near-black text on system grey is ~15:1.
    expect(
        ink.text.computeLuminance(), lessThan(ink.bg.computeLuminance() - 0.5));
    expect(ink.textMuted.computeLuminance(),
        lessThan(ink.bg.computeLuminance() - 0.2));
  });
}
