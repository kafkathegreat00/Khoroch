// ignore_for_file: type=lint
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Salman design system tokens — Khoroch v2.
/// Quiet canvas, one loud thing. Accent functional only.
/// Signature: every category carries its own ink colour.
class K {
  static const double s4 = 4, s8 = 8, s12 = 12, s16 = 16;
  static const double s24 = 24, s32 = 32, s48 = 48;
  static const double r12 = 12, r16 = 16, r28 = 28;
  static const Duration micro = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration med = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);
  static const Duration slower = Duration(milliseconds: 800);
  static const Curve ease = Curves.easeOutCubic;
  static const Curve spring = Curves.easeOutBack;
}

class InkTone {
  final Color bg, surface, surface2, text, textMuted, line;
  final Color primary, onPrimary, danger, success, warning;
  const InkTone({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.text,
    required this.textMuted,
    required this.line,
    required this.primary,
    required this.onPrimary,
    required this.danger,
    required this.success,
    required this.warning,
  });

  static const light = InkTone(
    bg: Color(0xFFFAF8F4),
    surface: Color(0xFFF1EDE4),
    surface2: Color(0xFFE7E0D2),
    text: Color(0xFF1C1A16),
    textMuted: Color(0xFF6E675C),
    line: Color(0x141C1A16),
    primary: Color(0xFF1E5B3F),
    onPrimary: Color(0xFFF4F7F2),
    danger: Color(0xFFB3261E),
    success: Color(0xFF1E5B3F),
    warning: Color(0xFF9A6A12),
  );

  static const dark = InkTone(
    bg: Color(0xFF141311),
    surface: Color(0xFF1E1C19),
    surface2: Color(0xFF2A2723),
    text: Color(0xFFF0EBE1),
    textMuted: Color(0xFFA39A8C),
    line: Color(0x1AF0EBE1),
    primary: Color(0xFF7FC8A4),
    onPrimary: Color(0xFF0E2418),
    danger: Color(0xFFF2B8B5),
    success: Color(0xFF7FC8A4),
    warning: Color(0xFFE3B341),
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
        height: 1.4,
        color: ink.textMuted,
      ),
      labelSmall: sans.labelSmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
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
