// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Khoroch design tokens — v9.1 three-colour palette (2026-12-12).
///
/// Salman asked for a real token system BEFORE building screens:
/// "design token add kore ... Muse AI er design token niye
/// banaye dao app ta abar". So this file is the single source of
/// truth. Screens/widgets must consume tokens from here (directly,
/// or via the compatibility layer in tokens.dart) — no hard-coded
/// colours, font sizes, radii or spacing scattered in pages.
///
/// Visual language is Claude-AI-inspired, not copied: warm ivory
/// canvas, warm charcoal ink, clay/terracotta accent used
/// sparingly, soft warm surfaces, elegant serif display (Fraunces)
/// with a clean sans body (Inter), calm premium feel. No Anthropic
/// assets, logos or exact brand values are used.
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

  /// Light (Salman, v9.1): ONLY three colours — soft off-white
  /// (not clear/pure white), soft black, muted professional
  /// orange (not full/proper orange). Everything else is a
  /// tint/shade of these three.
  static const light = DTColorTokens(
    bg: Color(0xFFF6F3EE),
    surface: Color(0xFFFCFAF6),
    surfaceRaised: Color(0xFFFDFBF7),
    surfaceMuted: Color(0xFFECE7DF),
    ink: Color(0xFF161412),
    inkMuted: Color(0xFF5C5751),
    inkFaint: Color(0xFF8A847C),
    accent: Color(0xFFC75B2B),
    onAccent: Color(0xFFF6F3EE),
    accentSoft: Color(0xFFF3DDD0),
    hero: Color(0xFF161412),
    onHero: Color(0xFFF6F3EE),
    onHeroMuted: Color(0xFFB8B1A8),
    success: Color(0xFF161412),
    successSoft: Color(0xFFE8E3DA),
    danger: Color(0xFFA63E1B),
    dangerSoft: Color(0xFFF6D9CC),
    warning: Color(0xFFB46A32),
    warningSoft: Color(0xFFF1E2D3),
    border: Color(0xFFE3DDD3),
    borderStrong: Color(0xFFCFC7B9),
    scrim: Color(0x66161412),
  );

  /// Dark: soft-black canvas, off-white ink, lighter muted
  /// orange so it stays readable. Same three colours only.
  static const dark = DTColorTokens(
    bg: Color(0xFF161412),
    surface: Color(0xFF211E1B),
    surfaceRaised: Color(0xFF2A2622),
    surfaceMuted: Color(0xFF1D1A17),
    ink: Color(0xFFF6F3EE),
    inkMuted: Color(0xFFC4BDB2),
    inkFaint: Color(0xFF8A847C),
    accent: Color(0xFFD97A4A),
    onAccent: Color(0xFF161412),
    accentSoft: Color(0xFF3D2A20),
    hero: Color(0xFF100F0E),
    onHero: Color(0xFFF6F3EE),
    onHeroMuted: Color(0xFFB8B1A8),
    success: Color(0xFFF6F3EE),
    successSoft: Color(0xFF2E2A26),
    danger: Color(0xFFE08A5F),
    dangerSoft: Color(0xFF40271C),
    warning: Color(0xFFD97A4A),
    warningSoft: Color(0xFF3D2A20),
    border: Color(0xFF332E29),
    borderStrong: Color(0xFF4A443D),
    scrim: Color(0x99161412),
  );
}

/// Category ink primitives (ARGB ints, persisted in saved data).
/// Orange/black/grey scale only (v9.1 three-colour rule).
class DTCategoryInk {
  // Tints/shades of the three v9.1 colours only: orange scale,
  // soft-black/grey scale. No teal/plum/turmeric/indigo.
  static const transport = 0xFF3A3631;
  static const food = 0xFFC75B2B;
  static const groceries = 0xFF7A6A5C;
  static const home = 0xFF8C4A2D;
  static const mobile = 0xFF5C5751;
  static const study = 0xFF2E2A26;
  static const health = 0xFFD97A4A;
  static const gaming = 0xFF161412;
  static const hangout = 0xFFE0A173;
  static const salary = 0xFF161412;
  static const gift = 0xFFB46A32;
  static const other = 0xFF8A847C;

  /// Handed out to AI/user-created categories, in order.
  static const palette = <int>[
    food,
    transport,
    health,
    study,
    home,
    mobile,
    hangout,
    groceries,
    gift,
    other,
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

/// Soft warm elevation. Shadows are warm-brown, never grey-blue,
/// and quiet — surface tone does most of the separation work.
class DTElevation {
  static const List<BoxShadow> none = [];
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x1A161412), blurRadius: 18, offset: Offset(0, 6)),
  ];
  static const List<BoxShadow> raised = [
    BoxShadow(color: Color(0x24161412), blurRadius: 28, offset: Offset(0, 12)),
  ];
  static const List<BoxShadow> hero = [
    BoxShadow(color: Color(0x38161412), blurRadius: 36, offset: Offset(0, 16)),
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
  static const Duration entrance = Duration(milliseconds: 560);
  static const Duration scaleIn = Duration(milliseconds: 460);
  static const Duration pressRelease = Duration(milliseconds: 200);
  static const Duration tab = Duration(milliseconds: 380);
  static const Duration chart = Duration(milliseconds: 520);
  static const Duration bar = Duration(milliseconds: 620);
  static const Duration donut = Duration(milliseconds: 780);
  static const Duration ripple = Duration(milliseconds: 950);
  static const Duration thinking = Duration(milliseconds: 900);
  static const Duration pulse = Duration(milliseconds: 1600);
  static const Duration flash = Duration(milliseconds: 1800);
  static const int staggerFastMs = 75;
  static const int barStaggerMs = 45;

  /// Stagger step for entrances, capped so groups land ~500ms.
  static const Duration stagger = Duration(milliseconds: 85);
  static const int staggerCap = 8;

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

/// Typography tokens: elegant serif display (Fraunces) for
/// headlines/hero words, clean sans (Inter) for body, tabular
/// figures for every amount so columns align perfectly.
TextStyle _fb(TextStyle s) =>
    s.copyWith(fontFamilyFallback: DTTypography.banglaFallback);

class DTTypography {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];
  static const List<String> banglaFallback = [
    'Hind Siliguri',
    'Noto Sans Bengali'
  ];

  static TextStyle display(Color color, {double size = DTFontSize.displayLg}) =>
      _fb(GoogleFonts.fraunces(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.8,
        height: 1.02,
        fontFeatures: tabular,
      ));

  static TextStyle headline(Color color, {double size = DTFontSize.headline}) =>
      _fb(GoogleFonts.fraunces(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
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

  static TextStyle amountLarge(Color color,
          {double size = DTFontSize.displayLg}) =>
      _fb(GoogleFonts.inter(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.6,
        height: 1.0,
        fontFeatures: tabular,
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

/// Geometric stitch extras, recoloured into the v9.1
/// three-colour family (muted orange / soft black / off-white).
class DTKantha {
  static const turmeric = Color(0xFFD97A4A);
  static const plum = Color(0xFF5C5751);
  static const terracotta = Color(0xFFC75B2B);
  static const teal = Color(0xFF161412);
  static const stitchGap = 9.0;
  static const stitchDash = 5.0;
  static const latticeStep = 44.0;
}
