// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';

import 'design_tokens.dart';

export 'design_tokens.dart';

/// Khoroch v9.0 Kantha Ledger — warm paper ledger + nakshi-kantha stitch (2026-12-12).
///
/// The single source of truth is design_tokens.dart, created
/// BEFORE the screens were touched: semantic colour, typography,
/// spacing, radius, elevation, icon and motion tokens in a
/// Claude-AI-inspired warm language (ivory canvas, warm charcoal
/// ink, clay accent, serif display + sans body).
///
/// This file is only a compatibility layer: older page code reads
/// `K.*` scale constants and `InkTone` role colours, and every one
/// of those now resolves to a design token. New code should read
/// `DesignTokens.of(context)` / `DTSpacing` / `DTTypography`
/// directly.
class K {
  static const double s4 = DTSpacing.xs;
  static const double s8 = DTSpacing.sm;
  static const double s12 = DTSpacing.md;
  static const double s16 = DTSpacing.lg;
  static const double s20 = DTSpacing.xl;
  static const double s24 = DTSpacing.xxl;
  static const double s32 = DTSpacing.xxxl;
  static const double s48 = DTSpacing.huge;
  static const double margin = DTSpacing.margin;

  static const double r12 = DTRadius.sm;
  static const double r16 = DTRadius.md;
  static const double r24 = DTRadius.lg;
  static const double r32 = DTRadius.xl;

  static const Duration micro = DTMotion.micro;
  static const Duration fast = DTMotion.fast;
  static const Duration med = DTMotion.medium;
  static const Duration slow = DTMotion.slow;

  static const Curve ease = DTMotion.ease;
  static const Curve exit = DTMotion.exit;
  static const Curve spring = DTMotion.springCurve;

  static const List<FontFeature> tnum = DTTypography.tabular;
}

/// Role colours, backed 1:1 by [DTColorTokens].
/// Legacy role names: forest = hero canvas, lime = clay accent.
class InkTone {
  final DTColorTokens c;
  final bool isDark;
  const InkTone(this.c, {this.isDark = false});

  Color get bg => c.bg;
  Color get surface => c.surface;
  Color get surface2 => c.surfaceMuted;
  Color get surfaceRaised => c.surfaceRaised;
  Color get text => c.ink;
  Color get textMuted => c.inkMuted;
  Color get textFaint => c.inkFaint;
  Color get line => c.border;
  Color get borderStrong => c.borderStrong;

  /// Primary action = warm charcoal in light, clay in dark.
  Color get primary => isDark ? c.accent : c.ink;
  Color get onPrimary => isDark ? c.onAccent : c.onHero;

  Color get danger => c.danger;
  Color get dangerSoft => c.dangerSoft;
  Color get success => c.success;
  Color get successSoft => c.successSoft;
  Color get warning => c.warning;
  Color get warningSoft => c.warningSoft;

  /// Hero canvas (verdict card, AI bar).
  Color get forest => c.hero;
  Color get onForest => c.onHero;
  Color get onHero => c.onHero;
  Color get onForestMuted => c.onHeroMuted;

  /// Clay accent. Dark/cream text on it per token, never on amounts.
  Color get lime => c.accent;
  Color get onLime => c.onAccent;
  Color get limeSoft => c.accentSoft;
  Color get mint => c.success;

  static const light = InkTone(DTColorTokens.light);
  static const dark = InkTone(DTColorTokens.dark, isDark: true);

  static InkTone of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Text theme built entirely from [DTTypography] tokens:
/// Fraunces serif display/headline, Inter body/label/amount.
TextTheme _text(Color ink, Color muted) {
  return TextTheme(
    displayLarge: DTTypography.amountLarge(ink),
    displayMedium: DTTypography.amountLarge(ink, size: DTFontSize.display),
    displaySmall: DTTypography.display(ink, size: DTFontSize.displaySm),
    headlineLarge: DTTypography.headline(ink),
    headlineMedium: DTTypography.title(ink, size: DTFontSize.titleLg),
    headlineSmall: DTTypography.title(ink, size: DTFontSize.titleSm),
    titleLarge: DTTypography.title(ink),
    titleMedium: DTTypography.bodyStrong(ink, size: DTFontSize.bodyLg),
    titleSmall: DTTypography.bodyStrong(ink, size: DTFontSize.bodySm + 1),
    bodyLarge: DTTypography.body(ink, size: DTFontSize.bodyLg),
    bodyMedium: DTTypography.body(ink),
    bodySmall: DTTypography.body(muted, size: DTFontSize.bodySm),
    labelLarge: DTTypography.label(ink, size: DTFontSize.bodySm + 1),
    labelMedium: DTTypography.label(muted),
    labelSmall: DTTypography.label(muted, size: DTFontSize.caption),
  );
}

ThemeData khorochTheme(Brightness brightness) {
  final tokens =
      brightness == Brightness.dark ? DesignTokens.dark : DesignTokens.light;
  final c = tokens.color;
  final ink = brightness == Brightness.dark ? InkTone.dark : InkTone.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: c.accent,
    brightness: brightness,
  ).copyWith(
    surface: c.bg,
    onSurface: c.ink,
    primary: ink.primary,
    onPrimary: ink.onPrimary,
    secondary: c.accent,
    onSecondary: c.onAccent,
    primaryContainer: c.accentSoft,
    onPrimaryContainer: c.ink,
    error: c.danger,
    onError: c.onAccent,
    surfaceContainerHighest: c.surfaceMuted,
    outline: c.border,
  );
  final base = ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: DTColorTokens.transparent,
    useMaterial3: true,
    appBarTheme: AppBarTheme(
      backgroundColor: DTColorTokens.transparent,
      surfaceTintColor: DTColorTokens.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: c.ink,
      titleTextStyle: DTTypography.headline(c.ink, size: DTFontSize.headlineSm),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      hintStyle: DTTypography.body(c.inkFaint),
      labelStyle: DTTypography.label(c.inkMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DTRadius.sm),
        borderSide: BorderSide(color: c.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DTRadius.sm),
        borderSide: BorderSide(color: c.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DTRadius.sm),
        borderSide: BorderSide(color: c.accent, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: DTSpacing.lg,
        vertical: DTSpacing.md + DTSpacing.xxs,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.hero,
      contentTextStyle:
          DTTypography.body(c.onHero, size: DTFontSize.bodySm + 1),
      actionTextColor: c.accent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DTRadius.md)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DTRadius.lg)),
    ),
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DTRadius.lg)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.surfaceMuted,
      selectedColor: c.accentSoft,
      labelStyle: DTTypography.label(c.ink),
      side: BorderSide(color: c.border),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DTRadius.pill)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ink.primary,
        foregroundColor: ink.onPrimary,
        textStyle:
            DTTypography.label(ink.onPrimary, size: DTFontSize.bodySm + 1),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DTRadius.pill)),
        minimumSize: const Size(0, DTIcon.touch + DTSpacing.xs),
      ),
    ),
    iconTheme: IconThemeData(color: c.ink, size: DTIcon.lg),
  );
  return base.copyWith(textTheme: _text(c.ink, c.inkMuted));
}
