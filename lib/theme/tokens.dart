// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Khoroch v6.2 — the minimal, typographical rebuild.
///
/// UX first, Apple HIG standard: one typeface (Inter, SF-like),
/// standard sizes (large title 34, title 28, headline 17, body 17,
/// footnote 13, caption 12), standard grouped lists, standard tab
/// bar, standard buttons. Home is clean typography only — greeting,
/// big month total, a few summary lines, a simple recent list — and
/// the AI lives behind one small icon button that springs open.
/// Motion is real iOS-style spring throughout: weighty, settling,
/// interruptible, never linear, never generic ease-in-out.
/// No poster type, no stretched names, no masonry, no art banners.
/// Palette unchanged: iOS system grey bg #F2F2F7, white cards, ink
/// #1C1C1E, ONE emerald accent #0F5C46, soft pink tint #FDEDEC
/// sparingly. No blue, no gradients, no glass.
class K {
  static const double s4 = 4, s8 = 8, s12 = 12, s16 = 16;
  static const double s20 = 20, s24 = 24, s32 = 32, s48 = 48;
  static const double r12 = 12, r16 = 16, r20 = 20, r28 = 28;
  static const Duration micro = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration med = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);

  /// Long, calm deceleration (easeOutQuint family). Things arrive
  /// quickly, then settle — the Apple HIG feel, no bounce.
  static const Curve ease = Cubic(0.22, 1, 0.36, 1);

  /// Apple-style spring: underdamped, launches with weight and
  /// settles with a whisper of overshoot (~2%). This is the one
  /// motion curve for scale and position across the app — the
  /// expand/collapse, the list entry, the press, the page
  /// transition. It is interruptible: implicit animations driven
  /// by it retarget mid-flight instead of snapping back, so a
  /// second tap curves the motion around instead of restarting
  /// it. Never drive opacity with it (the value briefly exceeds
  /// 1); opacity always rides K.ease.
  static const Curve spring = Cubic(0.22, 1.18, 0.36, 1);
}

class InkTone {
  final Color bg, surface, surface2, text, textMuted, line;
  final Color primary, onPrimary, danger, success, warning;

  /// Emerald — the one accent. Filled shapes only.
  final Color accent, onAccent;

  /// Soft pink tint — quiet fills and selected states only.
  final Color primarySoft;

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
    required this.accent,
    required this.onAccent,
    required this.primarySoft,
  });

  // iOS system grey bg (#F2F2F7), white cards, ink text (#1C1C1E),
  // emerald primary/accent (#0F5C46 / #0E7A5B), pink tint (#FDEDEC).
  // Contrast on bg: text ~15:1, textMuted ~5.5:1, primary ~6:1.
  static const light = InkTone(
    bg: Color(0xFFF2F2F7), // iOS system grey
    surface: Color(0xFFFFFFFF), // white card
    surface2: Color(0xFFE5E5EA), // iOS separator grey
    text: Color(0xFF1C1C1E), // near-black ink
    textMuted: Color(0xFF6B6B70),
    line: Color(0x1E1C1C1E),
    primary: Color(0xFF0F5C46), // emerald, deep
    onPrimary: Color(0xFFFFFFFF),
    danger: Color(0xFFB3261E),
    success: Color(0xFF0E7A5B), // emerald
    warning: Color(0xFF8A5A00),
    accent: Color(0xFF0E7A5B), // emerald, the one touch
    onAccent: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFFDEDEC), // soft pink tint
  );

  // Dark: true black bg, dark cards, cream text, emerald lifted.
  static const dark = InkTone(
    bg: Color(0xFF000000),
    surface: Color(0xFF1C1C1E),
    surface2: Color(0xFF2C2C2E),
    text: Color(0xFFF8EFE2), // vanilla cream
    textMuted: Color(0xFFA9A9B0),
    line: Color(0x1AF8EFE2),
    primary: Color(0xFF7ED3AC), // emerald, lifted
    onPrimary: Color(0xFF0B2E22),
    danger: Color(0xFFF0AFA4),
    success: Color(0xFF7ED3AC),
    warning: Color(0xFFEFC25E),
    accent: Color(0xFF4CC39A), // emerald, lifted
    onAccent: Color(0xFF08231A),
    primarySoft: Color(0xFF3A2A28), // pink-brown tint
  );

  static InkTone of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Inter throughout — the SF-like workhorse. Standard iOS sizes:
/// large title 34, title 28, headline 17, body 17, footnote 13,
/// caption 12. Hierarchy from size/weight only, never from
/// decoration.
TextTheme _khorochText(ThemeData base, Color text, Color muted) {
  final body = GoogleFonts.interTextTheme(base.textTheme);
  return base.textTheme.copyWith(
    displayLarge: body.displayLarge?.copyWith(
      color: text,
      fontSize: 34,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.01,
    ),
    displayMedium: body.displayMedium?.copyWith(
      color: text,
      fontSize: 28,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.01,
    ),
    displaySmall: body.displaySmall?.copyWith(
      color: text,
      fontSize: 22,
      fontWeight: FontWeight.w700,
    ),
    headlineLarge: body.headlineLarge?.copyWith(
      color: text,
      fontSize: 28,
      fontWeight: FontWeight.w700,
    ),
    headlineMedium: body.headlineMedium?.copyWith(
      color: text,
      fontSize: 22,
      fontWeight: FontWeight.w600,
    ),
    headlineSmall: body.headlineSmall?.copyWith(
      color: text,
      fontSize: 17,
      fontWeight: FontWeight.w600,
    ),
    titleLarge:
        body.titleLarge?.copyWith(color: text, fontWeight: FontWeight.w600),
    titleMedium:
        body.titleMedium?.copyWith(color: text, fontWeight: FontWeight.w600),
    titleSmall:
        body.titleSmall?.copyWith(color: text, fontWeight: FontWeight.w600),
    bodyLarge: body.bodyLarge?.copyWith(color: text, fontSize: 17),
    bodyMedium: body.bodyMedium?.copyWith(color: text, fontSize: 17),
    bodySmall: body.bodySmall?.copyWith(color: muted, fontSize: 15),
    labelLarge:
        body.labelLarge?.copyWith(color: text, fontWeight: FontWeight.w600),
    labelMedium:
        body.labelMedium?.copyWith(color: muted, fontWeight: FontWeight.w600),
    labelSmall:
        body.labelSmall?.copyWith(color: muted, fontWeight: FontWeight.w600),
  );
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
    secondary: ink.accent,
    onSecondary: ink.onAccent,
    primaryContainer: ink.primarySoft,
    onPrimaryContainer: ink.text,
    error: ink.danger,
    onError: ink.onPrimary,
    surfaceContainerHighest: ink.surface2,
    outline: ink.line,
  );
  final base = ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: ink.bg,
    useMaterial3: true,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: ink.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: ink.text,
      titleTextStyle: GoogleFonts.inter(
        color: ink.text,
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ink.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(K.r12),
        borderSide: BorderSide(color: ink.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(K.r12),
        borderSide: BorderSide(color: ink.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(K.r12),
        borderSide: BorderSide(color: ink.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ink.text,
      contentTextStyle: GoogleFonts.inter(color: ink.bg, fontSize: 15),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: ink.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.r16)),
    ),
    dividerTheme: DividerThemeData(color: ink.line, thickness: 1, space: 1),
  );
  return base.copyWith(textTheme: _khorochText(base, ink.text, ink.textMuted));
}
