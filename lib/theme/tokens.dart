// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Khoroch v7 — a totally new app (Salman, 2026-12-12: "notun app
/// bana totally", "everything", "ios bad").
///
/// Built fresh from the UI research round
/// (~/workspace/ui-research-2026-12-12.md): Material 3 Expressive
/// direction, bold fintech verdict home, typed Bangla AI as the
/// hero product, lime discipline (lime is 5–10% of the screen,
/// black text on lime, lime never colours an amount), money
/// typography (tabular figures, 56pt hero, tight tracking, small
/// ৳), premium motion (spatial spring with overshoot, effects
/// damped, stagger capped, press 0.97, odometer total, container
/// transform). No iOS/Cupertino look anywhere. No blue accent.
class K {
  static const double s4 = 4, s8 = 8, s12 = 12, s16 = 16;
  static const double s20 = 20, s24 = 24, s32 = 32, s48 = 48;
  static const double margin = 20;

  /// Radius ladder by role: field 12, container 16, card 24,
  /// sheet/hero 32, pill full.
  static const double r12 = 12, r16 = 16, r24 = 24, r32 = 32;

  static const Duration micro = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration med = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 480);

  /// M3 emphasized-decelerate — things entering.
  static const Curve ease = Cubic(0.05, 0.7, 0.1, 1);

  /// M3 emphasized-accelerate — things leaving, shorter/faster.
  static const Curve exit = Cubic(0.3, 0, 0.8, 0.15);

  /// Expressive spatial spring — position/size/shape overshoot a
  /// little and settle with weight. Never drive opacity with it.
  static const Curve spring = Cubic(0.2, 1.28, 0.3, 1);

  /// Tabular figures for every money number.
  static const List<FontFeature> tnum = [FontFeature.tabularFigures()];
}

class InkTone {
  final Color bg, surface, surface2, text, textMuted, line;
  final Color primary, onPrimary, danger, success, warning;

  /// Deep forest — hero canvas, AI bar, filled dark shapes.
  final Color forest, onForest;

  /// Vivid lime — the one accent. CTA, active state, progress.
  /// Black text on it, never white, never on an amount.
  final Color lime, onLime, limeSoft;
  final Color mint;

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
    required this.forest,
    required this.onForest,
    required this.lime,
    required this.onLime,
    required this.limeSoft,
    required this.mint,
  });

  // Light: warm-neutral canvas (not iOS grey), white cards,
  // forest-black ink, lime accent used sparingly.
  static const light = InkTone(
    bg: Color(0xFFF3F4EE),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFE7E9DE),
    text: Color(0xFF161A14),
    textMuted: Color(0xFF5E665A),
    line: Color(0x1C161A14),
    primary: Color(0xFF17251C),
    onPrimary: Color(0xFFF3F4EE),
    danger: Color(0xFFB3261E),
    success: Color(0xFF177A4C),
    warning: Color(0xFF9A6500),
    forest: Color(0xFF17251C),
    onForest: Color(0xFFF3F4EE),
    lime: Color(0xFFC8F542),
    onLime: Color(0xFF161A14),
    limeSoft: Color(0xFFEDF8C8),
    mint: Color(0xFF2FBF8F),
  );

  // Dark: near-black green canvas, lifted surfaces, lime primary.
  static const dark = InkTone(
    bg: Color(0xFF0F120E),
    surface: Color(0xFF1B1F19),
    surface2: Color(0xFF262B23),
    text: Color(0xFFF2F4EC),
    textMuted: Color(0xFFA8B09F),
    line: Color(0x1AF2F4EC),
    primary: Color(0xFFC8F542),
    onPrimary: Color(0xFF161A14),
    danger: Color(0xFFF0AFA4),
    success: Color(0xFF5FD6A4),
    warning: Color(0xFFEFC25E),
    forest: Color(0xFF1E2B21),
    onForest: Color(0xFFF2F4EC),
    lime: Color(0xFFC8F542),
    onLime: Color(0xFF161A14),
    limeSoft: Color(0xFF333D1E),
    mint: Color(0xFF2FBF8F),
  );

  static InkTone of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Space Grotesk display (the authored type decision — hero
/// numbers and headlines only) + Inter body with tabular figures.
/// Extreme scale contrast: 56 hero, then 28/20/16/14/12 ladder.
TextTheme _text(ThemeData base, Color text, Color muted) {
  final inter = GoogleFonts.interTextTheme(base.textTheme);
  TextStyle? disp(TextStyle? s, double size, FontWeight w, double ls) =>
      GoogleFonts.spaceGrotesk(
        textStyle: s,
        color: text,
        fontSize: size,
        fontWeight: w,
        letterSpacing: ls,
        height: 1.0,
        fontFeatures: K.tnum,
      );
  TextStyle? body(TextStyle? s, double size, FontWeight w, [Color? c]) =>
      s?.copyWith(
        color: c ?? text,
        fontSize: size,
        fontWeight: w,
        fontFeatures: K.tnum,
      );
  return base.textTheme.copyWith(
    displayLarge: disp(inter.displayLarge, 56, FontWeight.w700, -1.6),
    displayMedium: disp(inter.displayMedium, 40, FontWeight.w700, -1.0),
    displaySmall: disp(inter.displaySmall, 32, FontWeight.w700, -0.6),
    headlineLarge: disp(inter.headlineLarge, 28, FontWeight.w700, -0.5),
    headlineMedium: body(inter.headlineMedium, 20, FontWeight.w700),
    headlineSmall: body(inter.headlineSmall, 17, FontWeight.w700),
    titleLarge: body(inter.titleLarge, 18, FontWeight.w700),
    titleMedium: body(inter.titleMedium, 16, FontWeight.w600),
    titleSmall: body(inter.titleSmall, 14, FontWeight.w600),
    bodyLarge: body(inter.bodyLarge, 16, FontWeight.w400),
    bodyMedium: body(inter.bodyMedium, 15, FontWeight.w400),
    bodySmall: body(inter.bodySmall, 13, FontWeight.w400, muted),
    labelLarge: body(inter.labelLarge, 14, FontWeight.w700),
    labelMedium: body(inter.labelMedium, 12, FontWeight.w600, muted),
    labelSmall: body(inter.labelSmall, 11, FontWeight.w600, muted),
  );
}

ThemeData khorochTheme(Brightness brightness) {
  final ink = brightness == Brightness.dark ? InkTone.dark : InkTone.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: ink.forest,
    brightness: brightness,
  ).copyWith(
    surface: ink.bg,
    onSurface: ink.text,
    primary: ink.primary,
    onPrimary: ink.onPrimary,
    secondary: ink.lime,
    onSecondary: ink.onLime,
    primaryContainer: ink.limeSoft,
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
    appBarTheme: AppBarTheme(
      backgroundColor: ink.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: ink.text,
      titleTextStyle: GoogleFonts.spaceGrotesk(
        color: ink.text,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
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
        borderSide: BorderSide(color: ink.forest, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ink.forest,
      contentTextStyle: GoogleFonts.inter(color: ink.onForest, fontSize: 14),
      actionTextColor: ink.lime,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: ink.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.r24)),
    ),
    dividerTheme: DividerThemeData(color: ink.line, thickness: 1, space: 1),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: ink.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(K.r24)),
    ),
  );
  return base.copyWith(textTheme: _text(base, ink.text, ink.textMuted));
}
