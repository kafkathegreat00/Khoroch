// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/theme/tokens.dart';

/// Khoroch v6 palette (2026-12-12, Salman's iOS style): iOS system
/// grey background, white cards, near-black ink, one emerald
/// accent, soft pink tint only. These tests pin the tokens so a
/// later tweak cannot silently bring the old cream canvas or a
/// blue accent back.
void main() {
  test('light palette is iOS grey + white + emerald', () {
    const ink = InkTone.light;
    expect(ink.bg, const Color(0xFFF2F2F7)); // iOS system grey
    expect(ink.surface, const Color(0xFFFFFFFF)); // white card
    expect(ink.surface2, const Color(0xFFE5E5EA));
    expect(ink.text, const Color(0xFF1C1C1E)); // near-black ink
    expect(ink.primary, const Color(0xFF0F5C46)); // emerald deep
    expect(ink.accent, const Color(0xFF0E7A5B)); // emerald
    expect(ink.primarySoft, const Color(0xFFFDEDEC)); // soft pink tint
    expect(ink.onPrimary, const Color(0xFFFFFFFF));
  });

  test('dark palette keeps cream text and lifted emerald', () {
    const ink = InkTone.dark;
    expect(ink.bg, const Color(0xFF000000));
    expect(ink.surface, const Color(0xFF1C1C1E));
    expect(ink.text, const Color(0xFFF8EFE2));
    expect(ink.primary, const Color(0xFF7ED3AC));
    expect(ink.accent, const Color(0xFF4CC39A));
    expect(ink.onAccent, const Color(0xFF08231A));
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
