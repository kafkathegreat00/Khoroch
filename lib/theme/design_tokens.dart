// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Khoroch design tokens — v9.0 Kantha Ledger (2026-12-12).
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

  /// Light: warm ivory paper, cream surfaces, warm charcoal ink,
  /// clay accent. Calm, book-like, premium.
  static const light = DTColorTokens(
    bg: Color(0xFFFBF3E4),
    surface: Color(0xFFFFFBF0),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF3E7CF),
    ink: Color(0xFF1B2A4A),
    inkMuted: Color(0xFF5D6478),
    inkFaint: Color(0xFF9A8F76),
    accent: Color(0xFFD9552C),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFFBE3D3),
    hero: Color(0xFF1B2A4A),
    onHero: Color(0xFFFBF3E4),
    onHeroMuted: Color(0xFFC9C2AE),
    success: Color(0xFF147A6E),
    successSoft: Color(0xFFD6ECE6),
    danger: Color(0xFFB3261E),
    dangerSoft: Color(0xFFF9DEDC),
    warning: Color(0xFF9A6B00),
    warningSoft: Color(0xFFFCEFC7),
    border: Color(0xFFE7DCC8),
    borderStrong: Color(0xFFD8C6A3),
    scrim: Color(0x661B2A4A),
  );

  /// Dark: warm charcoal canvas (not blue-black), lifted warm
  /// surfaces, cream ink, lighter clay so it stays readable.
  static const dark = DTColorTokens(
    bg: Color(0xFF121A2E),
    surface: Color(0xFF1B2A4A),
    surfaceRaised: Color(0xFF24365E),
    surfaceMuted: Color(0xFF182540),
    ink: Color(0xFFFBF3E4),
    inkMuted: Color(0xFFC9C2AE),
    inkFaint: Color(0xFF8E97B0),
    accent: Color(0xFFE9A426),
    onAccent: Color(0xFF2A1D00),
    accentSoft: Color(0xFF4A3517),
    hero: Color(0xFF0D1526),
    onHero: Color(0xFFFBF3E4),
    onHeroMuted: Color(0xFFB9C0D4),
    success: Color(0xFF5FC4B2),
    successSoft: Color(0xFF173D38),
    danger: Color(0xFFF2B8B5),
    dangerSoft: Color(0xFF4A2320),
    warning: Color(0xFFE9A426),
    warningSoft: Color(0xFF4A3517),
    border: Color(0xFF2A3550),
    borderStrong: Color(0xFF3D4E73),
    scrim: Color(0x99000000),
  );
}

/// Category ink primitives (ARGB ints, persisted in saved data).
/// Warm, muted, equal-prominence; no blue, never the clay CTA.
class DTCategoryInk {
  static const transport = 0xFF2F6F8F;
  static const food = 0xFFD9552C;
  static const groceries = 0xFF147A6E;
  static const home = 0xFF7A5C8F;
  static const mobile = 0xFF3E7CB1;
  static const study = 0xFF5D6478;
  static const health = 0xFFB84A6B;
  static const gaming = 0xFF6A5ACD;
  static const hangout = 0xFFE9A426;
  static const salary = 0xFF147A6E;
  static const gift = 0xFFB84A6B;
  static const other = 0xFF8A7D63;

  /// Handed out to AI/user-created categories, in order.
  static const palette = <int>[
    food,
    transport,
    groceries,
    health,
    hangout,
    study,
    mobile,
    home,
    gaming,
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
    BoxShadow(color: Color(0x1A141B36), blurRadius: 18, offset: Offset(0, 6)),
  ];
  static const List<BoxShadow> raised = [
    BoxShadow(color: Color(0x24141B36), blurRadius: 28, offset: Offset(0, 12)),
  ];
  static const List<BoxShadow> hero = [
    BoxShadow(color: Color(0x38141B36), blurRadius: 36, offset: Offset(0, 16)),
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
TextStyle _fb(TextStyle s) => s.copyWith(fontFamilyFallback: DTTypography.banglaFallback);

class DTTypography {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];
  static const List<String> banglaFallback = ['Hind Siliguri', 'Noto Sans Bengali'];

  static TextStyle display(Color color, {double size = DTFontSize.displayLg}) => _fb(GoogleFonts.fraunces(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.8,
        height: 1.02,
        fontFeatures: tabular,
      ));

  static TextStyle headline(Color color, {double size = DTFontSize.headline}) => _fb(GoogleFonts.fraunces(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
        height: 1.08,
      ));

  static TextStyle title(Color color, {double size = DTFontSize.title}) => _fb(GoogleFonts.inter(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        height: 1.2,
        fontFeatures: tabular,
      ));

  static TextStyle body(Color color, {double size = DTFontSize.body}) => _fb(GoogleFonts.inter(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w400,
        height: 1.45,
        fontFeatures: tabular,
      ));

  static TextStyle bodyStrong(Color color, {double size = DTFontSize.body}) => _fb(GoogleFonts.inter(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w600,
        height: 1.4,
        fontFeatures: tabular,
      ));

  static TextStyle label(Color color, {double size = DTFontSize.label}) => _fb(GoogleFonts.inter(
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
  static TextStyle amount(Color color, {double size = DTFontSize.titleSm}) => _fb(GoogleFonts.inter(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.05,
        fontFeatures: tabular,
      ));

  static TextStyle amountLarge(Color color,
          {double size = DTFontSize.displayLg}) => _fb(GoogleFonts.inter(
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

/// Kantha Ledger extras: stitch + turmeric/plum roles.
class DTKantha {
  static const turmeric = Color(0xFFE9A426);
  static const plum = Color(0xFF7A5C8F);
  static const terracotta = Color(0xFFD9552C);
  static const teal = Color(0xFF147A6E);
  static const stitchGap = 9.0;
  static const stitchDash = 5.0;
  static const latticeStep = 44.0;
}
