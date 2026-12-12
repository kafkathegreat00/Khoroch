// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Khoroch design tokens — v10.0 MAIN version palette (2026-12-12).
///
/// Salman asked for a real token system BEFORE building screens:
/// "design token add kore ... Muse AI er design token niye
/// banaye dao app ta abar". So this file is the single source of
/// truth. Screens/widgets must consume tokens from here (directly,
/// or via the compatibility layer in tokens.dart) — no hard-coded
/// colours, font sizes, radii or spacing scattered in pages.
///
/// Salman's palette, exactly as given: Charcoal #111827 (header /
/// main button), Mint Teal #14B8A6 (income/savings), Coral Rose
/// #FB7185 (expense), Background #F9FAFB, Card #FFFFFF, Border
/// #E5E7EB, Text main #111827, Text light #6B7280, Amber #F59E0B
/// (budget near limit), Blue #3B82F6 (links/info), Crimson
/// #E11D48 (errors/over budget), chart Indigo/Amber/Teal/Coral/
/// Violet/Slate. Dark mode is derived from the same hues.
/// Display/verdict/headlines use Anton (tall, skinny, bold
/// condensed — the Forever Freedom type Salman picked); body and
/// amounts use Inter with tabular figures. No geometric
/// background in v10 — clean plain canvas (also faster).
///
/// Token layers:
///  1. Primitive values live only in this file.
///  2. Semantic tokens (bg/surface/ink/accent/...) name the ROLE,
///     so a palette change is one edit here, not a hunt in pages.
///  3. Component code reads semantic tokens only.

/// Semantic colour tokens. One instance per brightness.
class DTColorTokens {
  /// App canvas behind everything.
  final Color bg;

  /// Default card / sheet surface.
  final Color surface;

  /// Lifted surface (review card, menus, raised tiles).
  final Color surfaceRaised;

  /// Quiet fill (chips, tracks, grouped rows).
  final Color surfaceMuted;

  /// Primary text/icon ink — warm charcoal, never pure black.
  final Color ink;

  /// Secondary text.
  final Color inkMuted;

  /// Faint text / placeholders / disabled.
  final Color inkFaint;

  /// The one accent: clay/terracotta. CTA, active state, progress.
  /// Sparing (5-10% of screen), never on an amount itself.
  final Color accent;

  /// Text/icon colour that sits ON [accent].
  final Color onAccent;

  /// Soft clay tint for selected chips, badges, highlights.
  final Color accentSoft;

  /// Dark hero canvas (verdict card, AI bar, filled shapes).
  final Color hero;

  /// Text/icon colour that sits ON [hero].
  final Color onHero;

  /// Muted text on [hero].
  final Color onHeroMuted;

  final Color success;
  final Color successSoft;
  final Color danger;
  final Color dangerSoft;
  final Color warning;
  final Color warningSoft;

  /// Hairline border/divider.
  final Color border;

  /// Stronger border for focused/selected outlines.
  final Color borderStrong;

  /// Modal scrim.
  final Color scrim;

  const DTColorTokens({
    required this.bg,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceMuted,
    required this.ink,
    required this.inkMuted,
    required this.inkFaint,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.hero,
    required this.onHero,
    required this.onHeroMuted,
    required this.success,
    required this.successSoft,
    required this.danger,
    required this.dangerSoft,
    required this.warning,
    required this.warningSoft,
    required this.border,
    required this.borderStrong,
    required this.scrim,
  });

  static const transparent = Color(0x00000000);

  /// Light — Salman's exact v10 palette.
  static const light = DTColorTokens(
    bg: Color(0xFFF9FAFB),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF3F4F6),
    ink: Color(0xFF111827),
    inkMuted: Color(0xFF6B7280),
    inkFaint: Color(0xFF9CA3AF),
    accent: Color(0xFFFB7185),
    onAccent: Color(0xFF111827),
    accentSoft: Color(0xFFFFE4E6),
    hero: Color(0xFF111827),
    onHero: Color(0xFFFFFFFF),
    onHeroMuted: Color(0xFFD1D5DB),
    success: Color(0xFF14B8A6),
    successSoft: Color(0xFFCCFBF1),
    danger: Color(0xFFE11D48),
    dangerSoft: Color(0xFFFFF1F2),
    warning: Color(0xFFF59E0B),
    warningSoft: Color(0xFFFEF3C7),
    border: Color(0xFFE5E7EB),
    borderStrong: Color(0xFFD1D5DB),
    scrim: Color(0x66111827),
  );

  /// Dark — derived from the same palette: charcoal surfaces,
  /// #F9FAFB ink, mint/coral/amber keep their roles.
  static const dark = DTColorTokens(
    bg: Color(0xFF0B1220),
    surface: Color(0xFF111827),
    surfaceRaised: Color(0xFF1F2937),
    surfaceMuted: Color(0xFF1F2937),
    ink: Color(0xFFF9FAFB),
    inkMuted: Color(0xFF9CA3AF),
    inkFaint: Color(0xFF6B7280),
    accent: Color(0xFFFB7185),
    onAccent: Color(0xFF111827),
    accentSoft: Color(0xFF4C1D2A),
    hero: Color(0xFF111827),
    onHero: Color(0xFFF9FAFB),
    onHeroMuted: Color(0xFF9CA3AF),
    success: Color(0xFF14B8A6),
    successSoft: Color(0xFF134E4A),
    danger: Color(0xFFF43F5E),
    dangerSoft: Color(0xFF4C0519),
    warning: Color(0xFFF59E0B),
    warningSoft: Color(0xFF451A03),
    border: Color(0xFF374151),
    borderStrong: Color(0xFF4B5563),
    scrim: Color(0x990B1220),
  );
}

/// Category ink primitives (ARGB ints, persisted in saved data).
/// Salman's chart palette: Indigo, Amber, Teal, Coral, Violet,
/// Slate (+ Blue for links/info categories).
class DTCategoryInk {
  static const indigo = 0xFF6366F1;
  static const amber = 0xFFF59E0B;
  static const teal = 0xFF14B8A6;
  static const coral = 0xFFFB7185;
  static const violet = 0xFF8B5CF6;
  static const slate = 0xFF64748B;
  static const blue = 0xFF3B82F6;

  static const transport = indigo;
  static const food = coral;
  static const groceries = teal;
  static const home = amber;
  static const mobile = blue;
  static const study = violet;
  static const health = teal;
  static const gaming = violet;
  static const hangout = coral;
  static const salary = teal;
  static const gift = amber;
  static const other = slate;

  /// Handed out to AI/user-created categories, in order.
  static const palette = <int>[indigo, amber, teal, coral, violet, slate, blue];
}

/// Brand/status primitives exactly as Salman specified (v10).
class DTBrand {
  static const charcoal = Color(0xFF111827);
  static const mintTeal = Color(0xFF14B8A6);
  static const coralRose = Color(0xFFFB7185);
  static const amber = Color(0xFFF59E0B);
  static const blue = Color(0xFF3B82F6);
  static const crimson = Color(0xFFE11D48);
  static const chart = <Color>[
    Color(0xFF6366F1),
    Color(0xFFF59E0B),
    Color(0xFF14B8A6),
    Color(0xFFFB7185),
    Color(0xFF8B5CF6),
    Color(0xFF64748B),
  ];
}

/// Spacing scale. Form rules (Salman, all apps): label->input 8,
/// between inputs 20, content groups 24, helper text 4.
class DTSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 48;

  /// Screen side margin.
  static const double margin = 20;

  /// Gap between sibling cards/rows.
  static const double gutter = 12;

  // Form spacing system.
  static const double formLabelGap = 8;
  static const double formInputGap = 20;
  static const double formGroupGap = 24;
  static const double formHelperGap = 4;
}

/// Radius ladder by role.
class DTRadius {
  static const double xs = 6;
  static const double sm = 10; // fields, chips
  static const double md = 14; // containers, tiles
  static const double lg = 20; // cards, dialogs
  static const double xl = 24; // hero arch, sheets
  static const double panel = 24; // expanded AI composer
  static const double pill = 999;
}

/// Icon sizes + minimum touch target.
class DTIcon {
  static const double xs = 14;
  static const double sm = 16;
  static const double md = 20;
  static const double lg = 24;
  static const double xl = 28;
  static const double hero = 32;
  static const double touch = 44;
}

/// Light elevation (v10 performance pass): small blur, low alpha
/// charcoal — big soft shadows are expensive on Helio 150.
class DTElevation {
  static const List<BoxShadow> none = [];
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x14111827), blurRadius: 8, offset: Offset(0, 2)),
  ];
  static const List<BoxShadow> raised = [
    BoxShadow(color: Color(0x1A111827), blurRadius: 12, offset: Offset(0, 4)),
  ];
  static const List<BoxShadow> hero = [
    BoxShadow(color: Color(0x24111827), blurRadius: 16, offset: Offset(0, 6)),
  ];
}

/// Motion tokens: durations, curves, spring physics, stagger.
/// Opening is cinematic/slow; daily micro-interactions stay snappy.
class DTMotion {
  static const Duration micro = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 480);
  static const Duration page = Duration(milliseconds: 360);
  static const Duration pageReverse = Duration(milliseconds: 240);
  static const Duration opening = Duration(milliseconds: 900);
  static const Duration splashHold = Duration(milliseconds: 1600);
  static const Duration entrance = Duration(milliseconds: 420);
  static const Duration scaleIn = Duration(milliseconds: 360);
  static const Duration pressRelease = Duration(milliseconds: 200);
  static const Duration tab = Duration(milliseconds: 280);
  static const Duration chart = Duration(milliseconds: 420);
  static const Duration bar = Duration(milliseconds: 450);
  static const Duration donut = Duration(milliseconds: 550);
  static const Duration ripple = Duration(milliseconds: 950);
  static const Duration thinking = Duration(milliseconds: 900);
  static const Duration pulse = Duration(milliseconds: 1600);
  static const Duration flash = Duration(milliseconds: 1800);
  static const int staggerFastMs = 40;
  static const int barStaggerMs = 30;

  /// Stagger step for entrances, capped so groups land ~500ms.
  static const Duration stagger = Duration(milliseconds: 45);
  static const int staggerCap = 5;

  /// Entering: emphasized decelerate.
  static const Curve ease = Cubic(0.05, 0.7, 0.1, 1);

  /// Leaving: emphasized accelerate, shorter/faster.
  static const Curve exit = Cubic(0.3, 0, 0.8, 0.15);

  /// Spatial spring approximation (mild overshoot) for implicit
  /// animations. Never drive opacity with it.
  static const Curve springCurve = Cubic(0.22, 1.32, 0.36, 1);
  static const Curve pageCurve = Cubic(0.22, 1.18, 0.36, 1);

  /// Real spring physics for entrances (motion.dart).
  static const double springStiffness = 190;
  static const double springDamping = 24;
  static const double springSoftStiffness = 150;
  static const double springSoftDamping = 22;

  /// Press feedback scale — small actions still move.
  static const double pressScale = 0.97;
}

/// Font-size scale. Pages reference these, never raw numbers.
class DTFontSize {
  static const double micro = 9;
  static const double caption = 11;
  static const double label = 12;
  static const double bodySm = 13;
  static const double body = 15;
  static const double bodyLg = 16;
  static const double titleSm = 17;
  static const double title = 18;
  static const double titleLg = 20;
  static const double headlineSm = 22;
  static const double headline = 28;
  static const double displayMd = 30;
  static const double displaySm = 32;
  static const double display = 40;
  static const double displayLg = 56;
}

/// Typography tokens: Anton (tall condensed bold, Forever
/// Freedom type) for display/verdict/headlines, Inter for body
/// and tabular amounts so columns align perfectly.
TextStyle _fb(TextStyle s) =>
    s.copyWith(fontFamilyFallback: DTTypography.banglaFallback);

class DTTypography {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];
  static const List<String> banglaFallback = [
    'Hind Siliguri',
    'Noto Sans Bengali'
  ];

  static TextStyle display(Color color, {double size = DTFontSize.displayLg}) =>
      _fb(GoogleFonts.anton(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.2,
        height: 1.05,
      ));

  static TextStyle headline(Color color, {double size = DTFontSize.headline}) =>
      _fb(GoogleFonts.anton(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.2,
        height: 1.08,
      ));

  static TextStyle title(Color color, {double size = DTFontSize.title}) =>
      _fb(GoogleFonts.inter(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        height: 1.2,
        fontFeatures: tabular,
      ));

  static TextStyle body(Color color, {double size = DTFontSize.body}) =>
      _fb(GoogleFonts.inter(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w400,
        height: 1.45,
        fontFeatures: tabular,
      ));

  static TextStyle bodyStrong(Color color, {double size = DTFontSize.body}) =>
      _fb(GoogleFonts.inter(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w600,
        height: 1.4,
        fontFeatures: tabular,
      ));

  static TextStyle label(Color color, {double size = DTFontSize.label}) =>
      _fb(GoogleFonts.inter(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        height: 1.3,
        fontFeatures: tabular,
      ));

  /// Small-caps style eyebrow/overline.
  static TextStyle overline(Color color) => _fb(GoogleFonts.inter(
        color: color,
        fontSize: DTFontSize.caption,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.4,
        height: 1.3,
      ));

  /// Money: sans, tabular, tight tracking — amounts align.
  static TextStyle amount(Color color, {double size = DTFontSize.titleSm}) =>
      _fb(GoogleFonts.inter(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.05,
        fontFeatures: tabular,
      ));

  /// Verdict number: Anton tall condensed bold.
  static TextStyle amountLarge(Color color,
          {double size = DTFontSize.displayLg}) =>
      _fb(GoogleFonts.anton(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.2,
        height: 1.02,
      ));
}

/// The token bundle for a brightness. `DesignTokens.of(context)`
/// in widgets; spacing/radius/motion/type are brightness-free.
class DesignTokens {
  final DTColorTokens color;
  const DesignTokens(this.color);

  static const light = DesignTokens(DTColorTokens.light);
  static const dark = DesignTokens(DTColorTokens.dark);

  static DesignTokens of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Short alias used across pages.
typedef DT = DesignTokens;
