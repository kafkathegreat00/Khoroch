// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Khoroch design tokens — v10.1 orange / cream / dark navy palette (2026-12-12).
///
/// Salman asked for a real token system BEFORE building screens:
/// "design token add kore ... Muse AI er design token niye
/// banaye dao app ta abar". So this file is the single source of
/// truth. Screens/widgets must consume tokens from here (directly,
/// or via the compatibility layer in tokens.dart) — no hard-coded
/// colours, font sizes, radii or spacing scattered in pages.
///
/// Salman's v10.1 colours: orange, cream, dark navy and white.
/// Cream #FAF3E7 canvas (soft warm, never pure white), dark
/// navy #0E2242 hero/header/nav/ink, professional orange
/// #D96C27 accent/expense. Income, status and chart colours
/// are navy/orange weights and muted variants of the same
/// three hues — nothing outside the family. Dark mode is a
/// deep-navy derivation with cream ink.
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

  /// Primary text/icon ink — dark navy.
  final Color ink;

  /// Secondary text.
  final Color inkMuted;

  /// Faint text / placeholders / disabled.
  final Color inkFaint;

  /// The one accent: orange. CTA, active state, progress.
  /// Sparing (5-10% of screen), never on an amount itself.
  final Color accent;

  /// Text/icon colour that sits ON [accent].
  final Color onAccent;

  /// Soft orange tint for selected chips, badges, highlights.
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

  /// Light — cream canvas, dark navy, orange (v10.1).
  static const light = DTColorTokens(
    bg: Color(0xFFFAF3E7), // cream
    surface: Color(0xFFFFFFFF), // white card on cream
    surfaceRaised: Color(0xFFFFFFFF), // white
    surfaceMuted: Color(0xFFF3E9D7),
    ink: Color(0xFF0E2242), // dark navy
    inkMuted: Color(0xFF5B6B82), // muted navy
    inkFaint: Color(0xFF93A0B3),
    accent: Color(0xFFD96C27), // professional orange
    onAccent: Color(0xFFFFF7EA), // cream on orange
    accentSoft: Color(0xFFFBE3CC),
    hero: Color(0xFF0E2242), // dark navy hero/nav
    onHero: Color(0xFFFAF3E7), // cream
    onHeroMuted: Color(0xFFC7D2E3),
    success: Color(0xFF2F5D7A), // steel-navy income
    successSoft: Color(0xFFDCE7EF),
    danger: Color(0xFFC2410C), // burnt orange
    dangerSoft: Color(0xFFFDE8D7),
    warning: Color(0xFFD97706), // amber-orange
    warningSoft: Color(0xFFFEF0D5),
    border: Color(0xFFE8DCC8),
    borderStrong: Color(0xFFD8C7A8),
    scrim: Color(0x660E2242),
  );

  /// Dark — deep navy surfaces, cream ink, orange accent.
  static const dark = DTColorTokens(
    bg: Color(0xFF0A1930), // deep navy
    surface: Color(0xFF12294B),
    surfaceRaised: Color(0xFF18335C),
    surfaceMuted: Color(0xFF1D3A66),
    ink: Color(0xFFFAF3E7), // cream
    inkMuted: Color(0xFFC7D2E3),
    inkFaint: Color(0xFF8FA3BE),
    accent: Color(0xFFF08A3C), // lighter orange on navy
    onAccent: Color(0xFF0E2242),
    accentSoft: Color(0xFF4A2E17),
    hero: Color(0xFF081830),
    onHero: Color(0xFFFAF3E7),
    onHeroMuted: Color(0xFFC7D2E3),
    success: Color(0xFF7FB3D5), // pale steel-navy
    successSoft: Color(0xFF1D3A55),
    danger: Color(0xFFE85D26),
    dangerSoft: Color(0xFF4A2410),
    warning: Color(0xFFF5B04C),
    warningSoft: Color(0xFF45300F),
    border: Color(0xFF27436E),
    borderStrong: Color(0xFF365A8A),
    scrim: Color(0x990A1930),
  );
}

/// Category ink primitives (ARGB ints, persisted in saved data).
/// Navy/orange weights only.
class DTCategoryInk {
  // Navy/orange weights only (v10.1).
  static const navy = 0xFF16345E;
  static const orange = 0xFFD96C27;
  static const steelNavy = 0xFF4A7396;
  static const burntOrange = 0xFFB45309;
  static const slateNavy = 0xFF5B6B82;
  static const amberOrange = 0xFFD97706;
  static const lightOrange = 0xFFF0A35E;
  static const deepNavy = 0xFF0E2242;

  static const transport = navy;
  static const food = orange;
  static const groceries = steelNavy;
  static const home = amberOrange;
  static const mobile = steelNavy;
  static const study = deepNavy;
  static const health = steelNavy;
  static const gaming = burntOrange;
  static const hangout = lightOrange;
  static const salary = steelNavy;
  static const gift = amberOrange;
  static const other = slateNavy;

  /// Handed out to AI/user-created categories, in order.
  static const palette = <int>[
    navy,
    orange,
    steelNavy,
    burntOrange,
    slateNavy,
    amberOrange,
    lightOrange,
  ];
}

/// Brand primitives: orange, cream, dark navy, white (v10.1).
class DTBrand {
  static const cream = Color(0xFFFAF3E7);
  static const white = Color(0xFFFFFFFF);
  static const darkNavy = Color(0xFF0E2242);
  static const orange = Color(0xFFD96C27);
  static const steelNavy = Color(0xFF2F5D7A);
  static const burntOrange = Color(0xFFC2410C);
  static const amberOrange = Color(0xFFD97706);
  static const chart = <Color>[
    Color(0xFF16345E),
    Color(0xFFD96C27),
    Color(0xFF4A7396),
    Color(0xFFB45309),
    Color(0xFF5B6B82),
    Color(0xFFF0A35E),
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

/// Halka soft shadows (Salman): gentle navy depth, low alpha,
/// navy — big soft shadows are expensive on Helio 150.
class DTElevation {
  static const List<BoxShadow> none = [];
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x120E2242), blurRadius: 14, offset: Offset(0, 3)),
  ];
  static const List<BoxShadow> raised = [
    BoxShadow(color: Color(0x1A0E2242), blurRadius: 18, offset: Offset(0, 5)),
  ];
  static const List<BoxShadow> hero = [
    BoxShadow(color: Color(0x220E2242), blurRadius: 22, offset: Offset(0, 7)),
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
  static const Duration entrance = Duration(milliseconds: 540);
  static const Duration scaleIn = Duration(milliseconds: 460);
  static const Duration pressRelease = Duration(milliseconds: 340);
  static const Duration tab = Duration(milliseconds: 380);
  static const Duration chart = Duration(milliseconds: 560);
  static const Duration bar = Duration(milliseconds: 600);
  static const Duration donut = Duration(milliseconds: 550);
  static const Duration ripple = Duration(milliseconds: 950);
  static const Duration thinking = Duration(milliseconds: 900);
  static const Duration pulse = Duration(milliseconds: 1600);
  static const Duration flash = Duration(milliseconds: 1800);
  static const int staggerFastMs = 40;
  static const int barStaggerMs = 30;

  /// Stagger step for entrances, capped so groups land ~500ms.
  static const Duration stagger = Duration(milliseconds: 55);
  static const int staggerCap = 6;

  /// Entering: emphasized decelerate.
  static const Curve ease = Cubic(0.05, 0.7, 0.1, 1);

  /// Leaving: emphasized accelerate, shorter/faster.
  static const Curve exit = Cubic(0.3, 0, 0.8, 0.15);

  /// Spatial spring approximation (mild overshoot) for implicit
  /// animations. Never drive opacity with it.
  static const Curve springCurve =
      Cubic(0.34, 1.56, 0.64, 1); // spongy overshoot
  static const Curve pageCurve = Cubic(0.34, 1.30, 0.64, 1);

  /// Real spring physics for entrances (motion.dart).
  static const double springStiffness = 170;
  static const double springDamping = 15; // under-damped: jelly settle
  static const double springSoftStiffness = 140;
  static const double springSoftDamping = 14;

  /// Press feedback scale — small actions still move.
  static const double pressScale = 0.94; // squash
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
