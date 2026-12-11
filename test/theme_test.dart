// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/theme/tokens.dart';

/// First palette from Salman's reel (2026-12-11): pink and vanilla
/// cream, one touch of emerald green. These tests pin the tokens
/// so a later tweak cannot silently bring the old clay palette
/// or a blue accent back.
void main() {
  test('light palette is vanilla cream + soft pink + emerald', () {
    const ink = InkTone.light;
    expect(ink.bg, const Color(0xFFFBF3E0)); // vanilla cream
    expect(ink.surface, const Color(0xFFFDEDEC)); // soft pink
    expect(ink.surface2, const Color(0xFFF6D3CE)); // soft pink
    expect(ink.primary, const Color(0xFF0F5C46)); // emerald deep
    expect(ink.accent, const Color(0xFF0E7A5B)); // emerald
    expect(ink.primarySoft, const Color(0xFFD9EDE4)); // emerald tint
    expect(ink.onPrimary, const Color(0xFFFBF3E0));
  });

  test('dark palette keeps cream text and lifted emerald', () {
    const ink = InkTone.dark;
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
      ]) {
        expect(hasBlue(c), isFalse, reason: 'blue leaked into $c');
      }
    }
  });
}
