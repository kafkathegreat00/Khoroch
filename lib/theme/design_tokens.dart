// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Khoroch design tokens — v10.2 orange / cream / espresso palette — NO blue at all (Salman) (2026-12-12).
///
/// Salman asked for a real token system BEFORE building screens:
/// "design token add kore ... Muse AI er design token niye
/// banaye dao app ta abar". So this file is the single source of
/// truth. Screens/widgets must consume tokens from here (directly,
/// or via the compatibility layer in tokens.dart) — no hard-coded
/// colours, font sizes, radii or spacing scattered in pages.
///
/// Salman's v10.2 colours: orange, cream, white and deep espresso brown.
/// Cream #FAF3E7 canvas (soft warm, never pure white), dark
/// espresso #2A1D16 hero/header/nav/ink, professional orange
/// #D96C27 accent/expense. Income, status and chart colours
/// are espresso/orange/olive weights and muted variants of the same
/// three hues — nothing outside the family. Dark mode is a
/// deep-espresso derivation with cream ink.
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

  /// Primary text/icon ink — deep espresso.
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

  /// Light — cream canvas, deep espresso, orange (v10.1).
  static const light = DTColorTokens(
    bg: Color(0xFFFAF3E7), // cream
    surface: Color(0xFFFFFFFF), // white card on cream
    surfaceRaised: Color(0xFFFFFFFF), // white
    surfaceMuted: Color(0xFFF3E9D7),
    ink: Color(0xFF2A1D16), // deep espresso
    inkMuted: Color(0xFF7D6B5D), // muted espresso
    inkFaint: Color(0xFFB3A08F),
    accent: Color(0xFFD96C27), // professional orange
    onAccent: Color(0xFFFFF7EA), // cream on orange
    accentSoft: Color(0xFFFBE3CC),
    hero: Color(0xFF2A1D16), // deep espresso hero/nav
    onHero: Color(0xFFFAF3E7), // cream
    onHeroMuted: Color(0xFFD8C6B4),
    success: Color(0xFF66713B), // olive income
    successSoft: Color(0xFFE7E8D2),
    danger: Color(0xFFC2410C), // burnt orange
    dangerSoft: Color(0xFFFDE8D7),
    warning: Color(0xFFD97706), // amber-orange
    warningSoft: Color(0xFFFEF0D5),
    border: Color(0xFFE8DCC8),
    borderStrong: Color(0xFFD8C7A8),
    scrim: Color(0x662A1D16),
  );

  /// Dark — deep espresso surfaces, cream ink, orange accent.
  static const dark = DTColorTokens(
    bg: Color(0xFF1E150F), // deep espresso
    surface: Color(0xFF2A1F17),
    surfaceRaised: Color(0xFF35271D),
    surfaceMuted: Color(0xFF403023),
    ink: Color(0xFFFAF3E7), // cream
    inkMuted: Color(0xFFD8C6B4),
    inkFaint: Color(0xFFB8A48F),
    accent: Color(0xFFF08A3C), // lighter orange on espresso
    onAccent: Color(0xFF2A1D16),
    accentSoft: Color(0xFF4A2E17),
    hero: Color(0xFF241811),
    onHero: Color(0xFFFAF3E7),
    onHeroMuted: Color(0xFFD8C6B4),
    success: Color(0xFFA8B06A), // pale olive
    successSoft: Color(0xFF33331F),
    danger: Color(0xFFE85D26),
    dangerSoft: Color(0xFF4A2410),
    warning: Color(0xFFF5B04C),
    warningSoft: Color(0xFF45300F),
    border: Color(0xFF4A3828),
    borderStrong: Color(0xFF5D4834),
    scrim: Color(0x991E150F),
  );
}

/// Category ink primitives (ARGB ints, persisted in saved data).
/// Espresso/orange weights only.
class DTCategoryInk {
  // Espresso/orange weights only (v10.1).
  static const espresso = 0xFF4A3220;
  static const orange = 0xFFD96C27;
  static const olive = 0xFF8A6A4A;
  static const burntOrange = 0xFFB45309;
  static const taupe = 0xFF7D6B5D;
  static const amberOrange = 0xFFD97706;
  static const lightOrange = 0xFFF0A35E;
  static const deepEspresso = 0xFF2A1D16;

  static const transport = espresso;
  static const food = orange;
  static const groceries = olive;
  static const home = amberOrange;
  static const mobile = olive;
  static const study = deepEspresso;
  static const health = olive;
  static const gaming = burntOrange;
  static const hangout = lightOrange;
  static const salary = olive;
  static const gift = amberOrange;
  static const other = taupe;

  /// Handed out to AI/user-created categories, in order.
  static const palette = <int>[
    espresso,
    orange,
    olive,
    burntOrange,
    taupe,
    amberOrange,
    lightOrange,
  ];
}

/// Brand primitives: orange, cream, deep espresso, white (v10.1).
class DTBrand {
  static const cream = Color(0xFFFAF3E7);
  static const white = Color(0xFFFFFFFF);
  static const espresso = Color(0xFF2A1D16);
  static const orange = Color(0xFFD96C27);
  static const olive = Color(0xFF66713B);
  static const burntOrange = Color(0xFFC2410C);
  static const amberOrange = Color(0xFFD97706);
  static const chart = <Color>[
    Color(0xFF4A3220),
    Color(0xFFD96C27),
    Color(0xFF8A6A4A),
    Color(0xFFB45309),
    Color(0xFF7D6B5D),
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
  static const double margin =
      22; // v10.2.1: side spacing eased back (28 was too much)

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

/// Geometric shape play (Salman v10.2.2): angled aka-baka boxes
/// everywhere looked bad, so cards are clean rectangular rounded
/// again and the hero is the ONLY angled shape. Buttons and
/// small elements instead share ONE quiet geometric language:
/// diagonal-pair asymmetric radius — top-left + bottom-right
/// corners generous, top-right + bottom-left tighter (a leaf /
/// petal read), squircle-leaf icon tiles, a cut-corner badge and
/// a small diamond dot accent. Subtle, premium, consistent;
/// never slanted, never a border line.
class DTShape {
  /// Primary button: pill whose tight diagonal corners read as
  /// one cut-corner accent pair.
  static const BorderRadius button = BorderRadius.only(
    topLeft: Radius.circular(28),
    topRight: Radius.circular(12),
    bottomRight: Radius.circular(28),
    bottomLeft: Radius.circular(12),
  );

  /// Chip: leaf pill (round diagonal, tighter other diagonal).
  static const BorderRadius chip = BorderRadius.only(
    topLeft: Radius.circular(DTRadius.pill),
    topRight: Radius.circular(12),
    bottomRight: Radius.circular(DTRadius.pill),
    bottomLeft: Radius.circular(12),
  );

  /// Tiny badge (NEW): leaf pill with a sharper cut corner.
  static const BorderRadius badge = BorderRadius.only(
    topLeft: Radius.circular(DTRadius.pill),
    topRight: Radius.circular(4),
    bottomRight: Radius.circular(DTRadius.pill),
    bottomLeft: Radius.circular(4),
  );

  /// Icon container tile: squircle-leaf.
  static const BorderRadius iconTile = BorderRadius.only(
    topLeft: Radius.circular(16),
    topRight: Radius.circular(7),
    bottomRight: Radius.circular(16),
    bottomLeft: Radius.circular(7),
  );

  /// Avatar: same leaf language, a touch softer.
  static const BorderRadius avatar = BorderRadius.only(
    topLeft: Radius.circular(18),
    topRight: Radius.circular(8),
    bottomRight: Radius.circular(18),
    bottomLeft: Radius.circular(8),
  );

  /// Segmented track / thumb: clean symmetric pill (v10.3 —
  /// the leaf-pill diagonal read as a broken/clipped bar on
  /// Salman's phone, so tracks are plain pills now).
  static const BorderRadius segmentedTrack =
      BorderRadius.all(Radius.circular(DTRadius.pill));
  static const BorderRadius segmentedThumb =
      BorderRadius.all(Radius.circular(DTRadius.pill));

  /// Floating menu bar: one clean premium pill, symmetric on
  /// every corner, never leaf/clipped (v10.3, Salman screenshot).
  static const BorderRadius navPill =
      BorderRadius.all(Radius.circular(DTRadius.pill));

  /// Squircle-leaf for a square element of [size] (floating AI
  /// button, nav active indicator, AI send button): generous
  /// diagonal, tighter other diagonal. Circle+bar/squircle combos
  /// come from pairing this with a plain circle neighbour.
  static BorderRadius squircle(double size) => BorderRadius.only(
        topLeft: Radius.circular(size * 0.42),
        topRight: Radius.circular(size * 0.18),
        bottomRight: Radius.circular(size * 0.42),
        bottomLeft: Radius.circular(size * 0.18),
      );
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

/// Halka soft shadows (Salman): gentle espresso depth, low alpha,
/// espresso — big soft shadows are expensive on Helio 150.
class DTElevation {
  static const List<BoxShadow> none = [];
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x0A2A1D16), blurRadius: 18, offset: Offset(0, 3)),
  ];
  static const List<BoxShadow> raised = [
    BoxShadow(color: Color(0x122A1D16), blurRadius: 24, offset: Offset(0, 5)),
  ];
  static const List<BoxShadow> hero = [
    BoxShadow(color: Color(0x142A1D16), blurRadius: 28, offset: Offset(0, 7)),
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
      Cubic(0.34, 1.25, 0.64, 1); // gentle spongy overshoot
  static const Curve pageCurve = Cubic(0.22, 1.0, 0.36, 1);

  /// Real spring physics for entrances (motion.dart).
  static const double springStiffness = 215;
  static const double springDamping =
      23; // smooth spongy settle, no wobble (v10.2)
  static const double springSoftStiffness = 175;
  static const double springSoftDamping = 21;

  /// Press feedback scale — small actions still move.
  static const double pressScale = 0.96; // soft squash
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

  /// Greeting (v10.3, Salman: change the greeting font):
  /// elegant Fraunces serif, deliberately different from the
  /// Anton wordmark/verdict so the hello feels warm, not loud.
  static TextStyle greeting(Color color, {double size = 54}) =>
      _fb(GoogleFonts.fraunces(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
        height: 1.04,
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
