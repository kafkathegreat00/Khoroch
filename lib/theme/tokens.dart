// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Salman design system tokens — Khoroch v3.
///
/// V5 (2026-12-11, first palette from Salman's reel): pink and
/// vanilla cream, one touch of emerald green. Vanilla cream
/// background, soft pink surfaces, emerald as the single accent /
/// primary. No blue anywhere.
/// Category inks stay the only other colour on screen, so colour
/// still means "which category", not decoration.
class K {
  static const double s4 = 4, s8 = 8, s12 = 12, s16 = 16;
  static const double s24 = 24, s32 = 32, s48 = 48;
  static const double r12 = 12, r16 = 16, r28 = 28;
  static const Duration micro = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration med = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);
  static const Duration slower = Duration(milliseconds: 800);

  /// Long, calm deceleration (easeOutQuint family). Things arrive
  /// quickly, then settle — the Apple HIG feel, no bounce.
  static const Curve ease = Cubic(0.22, 1, 0.36, 1);

  /// Spring-like settle with a whisper of overshoot (~2%). Use for
  /// scale/position only — never drive opacity with it, the value
  /// briefly exceeds 1.
  static const Curve spring = Cubic(0.22, 1.18, 0.36, 1);
}

class InkTone {
  final Color bg, surface, surface2, text, textMuted, line;
  final Color primary, onPrimary, danger, success, warning;

  /// Emerald punctuation — the one touch of green. Filled shapes
  /// only, paired with [onAccent].
  final Color accent, onAccent;

  /// Soft pink tint — selected/quiet fills (secondary surface).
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

  // Vanilla cream bg (#FBF3E0), soft pink surfaces (#FDEDEC /
  // #F6D3CE), emerald primary/accent. Contrast on bg: text
  // ~15:1, textMuted ~5.5:1, primary ~6.5:1, onPrimary on
  // primary ~6.5:1, onAccent on accent ~4.6:1.
  static const light = InkTone(
    bg: Color(0xFFFBF3E0), // vanilla cream
    surface: Color(0xFFFDEDEC), // soft pink card
    surface2: Color(0xFFF6D3CE), // soft pink, deeper
    text: Color(0xFF221A14), // espresso ink
    textMuted: Color(0xFF6E5A4E),
    line: Color(0x14221A14),
    primary: Color(0xFF0F5C46), // emerald, deep
    onPrimary: Color(0xFFFBF3E0),
    danger: Color(0xFFA8321F),
    success: Color(0xFF0E7A5B), // emerald
    warning: Color(0xFF8A5A00),
    accent: Color(0xFF0E7A5B), // emerald, the one touch
    onAccent: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFD9EDE4), // emerald tint
  );

  // Dark: cream text on warm near-black, pink-brown surfaces,
  // emerald lifted. Contrast on bg: text ~14:1, textMuted ~7:1,
  // primary ~7:1, onPrimary on primary ~7:1, accent ~6:1.
  static const dark = InkTone(
    bg: Color(0xFF171310),
    surface: Color(0xFF2A1F1E), // pink-brown
    surface2: Color(0xFF3A2A28),
    text: Color(0xFFF8EFE2), // vanilla cream
    textMuted: Color(0xFFC9B3A8),
    line: Color(0x1AF8EFE2),
    primary: Color(0xFF7ED3AC), // emerald, lifted
    onPrimary: Color(0xFF0B2E22),
    danger: Color(0xFFF0AFA4),
    success: Color(0xFF7ED3AC),
    warning: Color(0xFFEFC25E),
    accent: Color(0xFF4CC39A), // emerald, lifted
    onAccent: Color(0xFF08231A),
    primarySoft: Color(0xFF1E3A2E),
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
    secondary: ink.accent,
    onSecondary: ink.onAccent,
    primaryContainer: ink.primarySoft,
    onPrimaryContainer: ink.text,
    surfaceContainerLowest: ink.bg,
    surfaceContainerLow: ink.surface,
    surfaceContainer: ink.surface,
    surfaceContainerHigh: ink.surface2,
    surfaceContainerHighest: ink.surface2,
    outline: ink.textMuted,
    outlineVariant: ink.line,
    error: ink.danger,
    // Every generated role pinned warm — no blue can leak in
    // from the seed (selection handles, containers, tertiary).
    tertiary: ink.accent,
    onTertiary: ink.onAccent,
    tertiaryContainer: ink.primarySoft,
    onTertiaryContainer: ink.text,
    secondaryContainer: ink.primarySoft,
    onSecondaryContainer: ink.text,
    inversePrimary: ink.accent,
    surfaceTint: Colors.transparent,
  );
  final serif = GoogleFonts.frauncesTextTheme();
  final sans = GoogleFonts.manropeTextTheme();

  // Fraunces carries display/headlines (the editorial voice),
  // Manrope everything else. Tight tracking as size grows, calm
  // body, labels quiet — hierarchy from contrast, not bold-everything.
  TextStyle? display(TextStyle? base, double size, double tracking) =>
      base?.copyWith(
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: tracking,
        height: 1.02,
        color: ink.text,
      );
  TextStyle? body(TextStyle? base, double size, Color color,
          {FontWeight? weight, double height = 1.45}) =>
      base?.copyWith(
        fontSize: size,
        fontWeight: weight,
        height: height,
        color: color,
      );

  final inputRadius = BorderRadius.circular(K.r16);
  OutlineInputBorder inputBorder(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: ink.bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textTheme: sans.copyWith(
      displayLarge: display(serif.displayLarge, 56, -1.6),
      displayMedium: display(serif.displayMedium, 44, -1.2),
      displaySmall: display(serif.displaySmall, 36, -0.9),
      headlineLarge: display(serif.headlineLarge, 32, -0.7),
      headlineMedium: display(serif.headlineMedium, 28, -0.6),
      headlineSmall: display(serif.headlineSmall, 24, -0.4),
      titleLarge: body(sans.titleLarge, 20, ink.text,
          weight: FontWeight.w700, height: 1.25),
      titleMedium: body(sans.titleMedium, 16, ink.text,
          weight: FontWeight.w700, height: 1.3),
      titleSmall: body(sans.titleSmall, 14, ink.text,
          weight: FontWeight.w700, height: 1.3),
      bodyLarge: body(sans.bodyLarge, 16, ink.text),
      bodyMedium: body(sans.bodyMedium, 15, ink.text),
      bodySmall: body(sans.bodySmall, 13, ink.textMuted, height: 1.4),
      labelLarge: body(sans.labelLarge, 14, ink.text,
          weight: FontWeight.w700, height: 1.2),
      labelMedium: body(sans.labelMedium, 12, ink.textMuted,
          weight: FontWeight.w600, height: 1.2),
      labelSmall: sans.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        height: 1.2,
        color: ink.textMuted,
      ),
    ),
    // Typing feels premium: a soft filled field you can see and
    // aim at, focus drawn in ink — no hairline underline
    // hunting. Content radius (16), per shape-means-type.
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: ink.surface,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: K.s16, vertical: K.s16),
      border: inputBorder(Colors.transparent, 1),
      enabledBorder: inputBorder(Colors.transparent, 1),
      focusedBorder: inputBorder(ink.primary, 1.6),
      errorBorder: inputBorder(ink.danger, 1.2),
      focusedErrorBorder: inputBorder(ink.danger, 1.6),
      hintStyle: TextStyle(color: ink.textMuted, fontSize: 15),
      labelStyle: TextStyle(color: ink.textMuted, fontSize: 14),
      floatingLabelStyle: TextStyle(
        color: ink.primary,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
      errorStyle: TextStyle(color: ink.danger, fontSize: 12.5),
      prefixIconColor: ink.textMuted,
      suffixIconColor: ink.textMuted,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink.text,
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(K.s16, 0, K.s16, K.s16),
      contentTextStyle: TextStyle(
        color: ink.bg,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.35,
      ),
      // The one loud thing in the toast. The bar itself is ink in
      // light mode (emerald reads on it) and paper in dark mode
      // (emerald carries it).
      actionTextColor: ink.accent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(K.r16),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: ink.surface,
      selectedColor: ink.primarySoft,
      disabledColor: ink.surface,
      checkmarkColor: ink.primary,
      side: BorderSide.none,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
      labelStyle: TextStyle(
        color: ink.text,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: TextStyle(
        color: ink.text,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
      padding:
          const EdgeInsets.symmetric(horizontal: K.s12, vertical: K.s8),
      showCheckmark: false,
    ),
    dividerTheme: DividerThemeData(
      color: ink.line,
      thickness: 1,
      space: 1,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: ink.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      showDragHandle: true,
      dragHandleColor: ink.surface2,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(K.r28)),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: ink.accent,
      selectionColor: ink.accent.withValues(alpha: 0.28),
      selectionHandleColor: ink.accent,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: ink.bg,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: ink.primary,
      headerForegroundColor: ink.onPrimary,
      dayForegroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? ink.onAccent
            : ink.text,
      ),
      dayBackgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? ink.accent
            : Colors.transparent,
      ),
      todayForegroundColor: WidgetStateProperty.all(ink.accent),
      todayBorder: BorderSide(color: ink.accent, width: 1.4),
      yearForegroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? ink.onAccent
            : ink.text,
      ),
      yearBackgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? ink.accent
            : Colors.transparent,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(K.r28),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
  );
}
