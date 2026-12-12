// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/theme/tokens.dart';

/// v9.0 Kantha Ledger — Sahu's own design language.
void main() {
  test('palette is paper ivory + ledger indigo + terracotta + pond teal', () {
    expect(DTColorTokens.light.hero, const Color(0xFF1B2A4A));
    expect(DTColorTokens.light.accent, const Color(0xFFD9552C));
    expect(DTColorTokens.light.success, const Color(0xFF147A6E));
    expect(DTColorTokens.dark.bg, const Color(0xFF121A2E));
  });
  test('opening is cinematic, radius is ledger', () {
    expect(DTMotion.splashHold.inMilliseconds, greaterThanOrEqualTo(1500));
    expect(DTRadius.xl, 24);
  });
}
