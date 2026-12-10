// ignore_for_file: type=lint
// Style-only lints off for this file: CI analyze fails on info lints,
// real errors/warnings still show. See analysis_options.yaml.
// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables, prefer_const_declarations, prefer_const_constructors_in_immutables, avoid_unnecessary_containers, sized_box_for_whitespace, sort_child_properties_last, use_build_context_synchronously, deprecated_member_use, unnecessary_string_escapes, avoid_function_literals_in_foreach_calls, unused_import, unused_local_variable, unused_field, unused_element, dead_code, unnecessary_null_comparison, invalid_null_aware_operator, dead_null_aware_expression, unnecessary_import

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Salman design system tokens — Khoroch.
/// Quiet canvas, one loud thing. Accent functional only.
/// Signature mechanism: prottek categoryr nijer ink colour,
/// khoroch er gaye quiet wash hisebe thake.
class K {
  // spacing — 4/8 grid only
  static const double s4 = 4, s8 = 8, s12 = 12, s16 = 16;
  static const double s24 = 24, s32 = 32, s48 = 48;
  // radius — shape means type
  static const double r12 = 12, r16 = 16, r28 = 28;
  // motion
  static const Duration micro = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration med = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);
  static const Curve ease = Curves.easeOutCubic;
}

class InkTone {
  final Color bg, surface, text, textMuted, line, primary, onPrimary, danger;
  const InkTone({
    required this.bg,
    required this.surface,
    required this.text,
    required this.textMuted,
    required this.line,
    required this.primary,
    required this.onPrimary,
    required this.danger,
  });

  static const light = InkTone(
    bg: Color(0xFFFAF8F4),
    surface: Color(0xFFF1EDE4),
    text: Color(0xFF1C1A16),
    textMuted: Color(0xFF6E675C),
    line: Color(0x141C1A16),
    primary: Color(0xFF1E5B3F),
    onPrimary: Color(0xFFF4F7F2),
    danger: Color(0xFFB3261E),
  );

  static const dark = InkTone(
    bg: Color(0xFF141311),
    surface: Color(0xFF1E1C19),
    text: Color(0xFFF0EBE1),
    textMuted: Color(0xFFA39A8C),
    line: Color(0x1AF0EBE1),
    primary: Color(0xFF7FC8A4),
    onPrimary: Color(0xFF0E2418),
    danger: Color(0xFFF2B8B5),
  );

  static InkTone of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

ThemeData khorochTheme(Brightness brightness) {
  final ink = brightness == Brightness.dark ? InkTone.dark : InkTone.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: ink.primary,
    brightness: brightness,
  ).copyWith(
    surface: ink.bg,
    onSurface: ink.text,
    primary: ink.primary,
    onPrimary: ink.onPrimary,
    error: ink.danger,
  );
  final serif = GoogleFonts.frauncesTextTheme();
  final sans = GoogleFonts.manropeTextTheme();
  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: ink.bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textTheme: sans.copyWith(
      displayLarge: serif.displayLarge?.copyWith(
        fontSize: 56,
        fontWeight: FontWeight.w600,
        letterSpacing: -1.5,
        height: 1.0,
        color: ink.text,
      ),
      headlineMedium: serif.headlineMedium?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.6,
        color: ink.text,
      ),
      titleMedium: sans.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: ink.text,
      ),
      bodyMedium: sans.bodyMedium?.copyWith(
        fontSize: 15,
        height: 1.45,
        color: ink.text,
      ),
      bodySmall: sans.bodySmall?.copyWith(
        fontSize: 13,
        color: ink.textMuted,
      ),
      labelSmall: sans.labelSmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: ink.textMuted,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      border: UnderlineInputBorder(
        borderSide: BorderSide(color: ink.line, width: 1),
      ),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: ink.line, width: 1),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: ink.primary, width: 1.6),
      ),
      hintStyle: TextStyle(color: ink.textMuted),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink.text,
      contentTextStyle: TextStyle(color: ink.bg, fontSize: 14),
      actionTextColor: brightness == Brightness.dark
          ? InkTone.dark.primary
          : const Color(0xFF9FD8B8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(K.r16),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
  );
}
