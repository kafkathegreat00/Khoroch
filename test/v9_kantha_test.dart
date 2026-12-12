// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/theme/tokens.dart';

/// v10 MAIN palette (supersedes Kantha/v9.1).
void main() {
  test('palette is charcoal + mint + coral (v10)', () {
    expect(DTColorTokens.light.hero, const Color(0xFF111827));
    expect(DTColorTokens.light.accent, const Color(0xFFFB7185));
    expect(DTColorTokens.light.success, const Color(0xFF14B8A6));
    expect(DTColorTokens.dark.bg, const Color(0xFF0B1220));
  });
  test('opening is cinematic, radius is ledger', () {
    expect(DTMotion.splashHold.inMilliseconds, greaterThanOrEqualTo(1500));
    expect(DTRadius.xl, 24);
  });
}
