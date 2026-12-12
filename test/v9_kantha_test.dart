// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/theme/tokens.dart';

/// v10.1 palette (supersedes Kantha/v9.1).
void main() {
  test('palette is cream + dark navy + orange (v10.1)', () {
    expect(DTColorTokens.light.hero, const Color(0xFF0E2242));
    expect(DTColorTokens.light.accent, const Color(0xFFD96C27));
    expect(DTColorTokens.light.success, const Color(0xFF2F5D7A));
    expect(DTColorTokens.dark.bg, const Color(0xFF0A1930));
  });
  test('opening is cinematic, radius is ledger', () {
    expect(DTMotion.splashHold.inMilliseconds, greaterThanOrEqualTo(1500));
    expect(DTRadius.xl, 24);
  });
}
