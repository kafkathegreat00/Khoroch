// ignore_for_file: type=lint
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/theme/tokens.dart';

/// v10.3.2: Baksho requests 90 Hz (Salman: 90 stable on his
/// Helio 150, 120 drops frames).
void main() {
  test('motion tokens target 90 Hz, vsync frame budget', () {
    expect(DTMotion.targetRefreshRateHz, 90);
    expect(DTMotion.frame.inMicroseconds, 11111);
  });

  test('MainActivity requests the ~90 Hz display mode', () {
    final kt = File(
            'widget/android/app/src/main/kotlin/com/salman/khoroch/MainActivity.kt')
        .readAsStringSync();
    expect(kt.contains('TARGET_HZ = 90f'), isTrue);
    expect(kt.contains('preferredDisplayModeId'), isTrue);
    expect(kt.contains('preferredRefreshRate'), isTrue);
    expect(kt.contains('supportedModes'), isTrue);
    // Never request 120 Hz.
    expect(kt.contains('120f'), isFalse);
    // Profile-pic channel kept.
    expect(kt.contains('khoroch/profile_pic'), isTrue);
    // Workflow rewrites FlutterActivity -> FlutterFragmentActivity
    // by string replace; keep both spellings it looks for.
    expect(
        kt.contains('import io.flutter.embedding.android.FlutterActivity'),
        isTrue);
    expect(kt.contains(': FlutterActivity()'), isTrue);
  });

  test('version 10.3.6+33 in pubspec, credit has no version', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: 10.3.6+33'));
    final s = File('lib/pages/settings_page.dart').readAsStringSync();
    expect(s.contains("Text('v10.3.2'"), isFalse);
  });
}
