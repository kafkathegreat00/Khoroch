// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/theme/tokens.dart';

/// v9.0 Kantha Ledger — Sahu's own design language.
void main() {
  test('palette is off-white + soft black + muted orange (v9.1)', () {
    expect(DTColorTokens.light.hero, const Color(0xFF161412));
    expect(DTColorTokens.light.accent, const Color(0xFFC75B2B));
    expect(DTColorTokens.light.success, const Color(0xFF161412));
    expect(DTColorTokens.dark.bg, const Color(0xFF161412));
  });
  test('opening is cinematic, radius is ledger', () {
    expect(DTMotion.splashHold.inMilliseconds, greaterThanOrEqualTo(1500));
    expect(DTRadius.xl, 24);
  });
}
