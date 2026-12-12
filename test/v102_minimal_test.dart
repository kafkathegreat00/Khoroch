// ignore_for_file: type=lint
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/theme/tokens.dart';

/// v10.2: NO blue/navy anywhere, espresso + orange + cream +
/// white, generous 28 side margin, smooth spring tokens.
void main() {
  test('palette has no blue hue', () {
    for (final c in [DTColorTokens.light, DTColorTokens.dark]) {
      for (final color in [
        c.bg,
        c.surface,
        c.surfaceMuted,
        c.ink,
        c.inkMuted,
        c.inkFaint,
        c.accent,
        c.hero,
        c.onHero,
        c.onHeroMuted,
        c.success,
        c.danger,
        c.warning,
        c.border,
      ]) {
        // Warm family: blue channel never dominates.
        expect(color.b, lessThanOrEqualTo(color.r + 0.02),
            reason: '$color looks blue');
      }
    }
    expect(DTColorTokens.light.hero, const Color(0xFF2A1D16)); // espresso
    expect(DTBrand.espresso, const Color(0xFF2A1D16));
    expect(DTSpacing.margin, 28);
  });

  test('no navy/blue hex left in lib or widget xml', () {
    const banned = ['0E2242', '16345E', '4A7396', '5B6B82', '2F5D7A', 'navy'];
    for (final root in ['lib', 'widget']) {
      for (final f in Directory(root).listSync(recursive: true)) {
        if (f is File &&
            (f.path.endsWith('.dart') || f.path.endsWith('.xml'))) {
          final src = f.readAsStringSync().toLowerCase();
          for (final b in banned) {
            expect(src.contains(b.toLowerCase()), isFalse,
                reason: '${f.path} contains $b');
          }
        }
      }
    }
  });
}
