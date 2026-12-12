// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/theme/tokens.dart';

/// v8.0 Nodi Raat — Sahu's own design language.
void main() {
  test('palette is indigo night + moon gold + river teal', () {
    expect(DTColorTokens.light.hero, const Color(0xFF141B36));
    expect(DTColorTokens.light.accent, const Color(0xFFC9932F));
    expect(DTColorTokens.light.success, const Color(0xFF2E7D74));
    expect(DTColorTokens.dark.bg, const Color(0xFF0E1326));
  });
  test('opening is cinematic, radius is arch-soft', () {
    expect(DTMotion.splashHold.inMilliseconds, greaterThanOrEqualTo(1500));
    expect(DTRadius.xl, 40);
  });
}
