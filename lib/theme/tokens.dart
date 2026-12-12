// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Khoroch v7.1 — palette replaced after Salman's screenshot
/// feedback ("The color palette looks trash. You pick something
/// good."). Forest+lime was the near-black/acid-green slop cluster
/// the research warned about. New palette: warm ivory paper,
/// deep plum ink/hero, coral-apricot accent used sparingly
/// (5-10%, dark text on it, never on amounts), sage for income/
/// success. No blue accent, no iOS look. Field names forest/lime
/// are kept as role names (hero canvas / accent) to avoid churn.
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

  /// Spatial spring approximation (mild overshoot, fast settle)
  /// for implicit animations. Entrances use real SpringSimulation
  /// physics in motion.dart. Never drive opacity with it.
  static const Curve spring = Cubic(0.22, 1.32, 0.36, 1);

  /// Tabular figures for every money number.
  static const List<FontFeature> tnum = [FontFeature.tabularFigures()];
}

class InkTone {
  final Color bg, surface, surface2, text, textMuted, line;
  final Color primary, onPrimary, danger, success, warning;

  /// Deep plum — hero canvas, AI bar, filled dark shapes.
  final Color forest, onForest;

  /// Coral-apricot — the one accent. CTA, active state, progress.
  /// Dark plum text on it, never white, never on an amount.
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

  // Light: warm ivory paper, soft-white cards, plum ink,
  // coral accent used sparingly.
  static const light = InkTone(
    bg: Color(0xFFF7F1E8),
    surface: Color(0xFFFFFDF9),
    surface2: Color(0xFFEDE3D6),
    text: Color(0xFF2A2135),
    textMuted: Color(0xFF71667A),
    line: Color(0x1F2A2135),
    primary: Color(0xFF3D2A52),
    onPrimary: Color(0xFFFFF8EE),
    danger: Color(0xFFB3261E),
    success: Color(0xFF2E7D5B),
    warning: Color(0xFF9A6500),
    forest: Color(0xFF2E1F42),
    onForest: Color(0xFFFFF6E9),
    lime: Color(0xFFFF7A59),
    onLime: Color(0xFF2E1F42),
    limeSoft: Color(0xFFFFE3D6),
    mint: Color(0xFF5FA88A),
  );

  // Dark: plum-black canvas, lifted plum surfaces, coral primary.
  static const dark = InkTone(
    bg: Color(0xFF17121F),
    surface: Color(0xFF241B31),
    surface2: Color(0xFF322645),
    text: Color(0xFFF6EFE6),
    textMuted: Color(0xFFB8A9C4),
    line: Color(0x1AF6EFE6),
    primary: Color(0xFFFF8A6B),
    onPrimary: Color(0xFF2E1F42),
    danger: Color(0xFFF0AFA4),
    success: Color(0xFF7FC8A9),
    warning: Color(0xFFEFC25E),
    forest: Color(0xFF2E1F42),
    onForest: Color(0xFFFFF6E9),
    lime: Color(0xFFFF8A6B),
    onLime: Color(0xFF2E1F42),
    limeSoft: Color(0xFF4A2E3A),
    mint: Color(0xFF7FC8A9),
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
    scaffoldBackgroundColor: Colors.transparent,
    useMaterial3: true,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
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
