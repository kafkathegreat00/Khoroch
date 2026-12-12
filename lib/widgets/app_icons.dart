// ignore_for_file: type=lint
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Material icons only — iOS/Cupertino is out (Salman, 2026-12-12).
/// Outlined when quiet, filled when selected: M3 nav convention.
/// One colour, ink by default; lime only marks the active state.
class AppIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color? color;
  const AppIcon(this.icon, {super.key, this.size = 22, this.color});

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: size, color: color ?? InkTone.of(context).text);
}

IconData iconForCategory(String name) {
  switch (name) {
    case 'transport':
      return Icons.directions_bus_outlined;
    case 'food':
      return Icons.restaurant_outlined;
    case 'groceries':
      return Icons.shopping_basket_outlined;
    case 'home':
      return Icons.home_outlined;
    case 'mobile':
      return Icons.smartphone_outlined;
    case 'study':
      return Icons.menu_book_outlined;
    case 'health':
      return Icons.favorite_border;
    case 'gaming':
      return Icons.sports_esports_outlined;
    case 'hangout':
      return Icons.groups_outlined;
    case 'smoking':
      return Icons.smoking_rooms_outlined;
    case 'shopping':
      return Icons.local_mall_outlined;
    case 'gift':
      return Icons.card_giftcard_outlined;
    case 'travel':
      return Icons.flight_outlined;
    case 'bills':
      return Icons.receipt_long_outlined;
    case 'clothes':
      return Icons.checkroom_outlined;
    case 'fitness':
      return Icons.fitness_center_outlined;
    case 'pet':
      return Icons.pets_outlined;
    case 'work':
      return Icons.work_outline;
    case 'heart':
      return Icons.favorite_border;
    default:
      return Icons.receipt_long_outlined;
  }
}

/// Icon names offered when creating/editing a category.
const categoryIconNames = <String>[
  'food',
  'transport',
  'groceries',
  'home',
  'mobile',
  'study',
  'health',
  'gaming',
  'hangout',
  'shopping',
  'gift',
  'travel',
  'bills',
  'clothes',
  'fitness',
  'pet',
  'work',
  'receipt',
];

/// One matching custom icon family (v10.2, Salman: floating
/// menu icons weren't matching). Every glyph is drawn on the
/// same 24 grid with the same rounded stroke weight, caps and
/// joins — Home, Debts, Insights, Categories, Settings, AI.
enum KIconKind { home, debts, insights, categories, settings, ai, plus }

class KIcon extends StatelessWidget {
  final KIconKind kind;
  final double size;
  final Color? color;
  const KIcon(this.kind, {super.key, this.size = 23, this.color});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return CustomPaint(
      size: Size.square(size),
      painter: _KIconPainter(kind, color ?? ink.text, ink.onLime),
    );
  }
}

class _KIconPainter extends CustomPainter {
  final KIconKind kind;
  final Color color;
  final Color core;
  const _KIconPainter(this.kind, this.color, this.core);

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24; // one grid unit
    Offset o(double x, double y) => Offset(x * u, y * u);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9 * u
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    switch (kind) {
      case KIconKind.home:
        canvas.drawPath(
          Path()
            ..moveTo(4 * u, 10.6 * u)
            ..lineTo(12 * u, 4.2 * u)
            ..lineTo(20 * u, 10.6 * u),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(6.2 * u, 9.2 * u)
            ..lineTo(6.2 * u, 18.6 * u)
            ..quadraticBezierTo(6.2 * u, 19.8 * u, 7.4 * u, 19.8 * u)
            ..lineTo(16.6 * u, 19.8 * u)
            ..quadraticBezierTo(17.8 * u, 19.8 * u, 17.8 * u, 18.6 * u)
            ..lineTo(17.8 * u, 9.2 * u),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(10 * u, 19.8 * u)
            ..lineTo(10 * u, 15.4 * u)
            ..quadraticBezierTo(10 * u, 13.6 * u, 12 * u, 13.6 * u)
            ..quadraticBezierTo(14 * u, 13.6 * u, 14 * u, 15.4 * u)
            ..lineTo(14 * u, 19.8 * u),
          stroke,
        );
      case KIconKind.debts:
        // Two people, same stroke: main + companion.
        canvas.drawCircle(o(9, 8), 3.1 * u, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(3.6 * u, 19.6 * u)
            ..cubicTo(3.6 * u, 16.6 * u, 6 * u, 14.9 * u, 9 * u, 14.9 * u)
            ..cubicTo(12 * u, 14.9 * u, 14.4 * u, 16.6 * u, 14.4 * u, 19.6 * u),
          stroke,
        );
        canvas.drawCircle(o(16.8, 9.2), 2.5 * u, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(15.8 * u, 15.1 * u)
            ..cubicTo(18.4 * u, 15.3 * u, 20.4 * u, 17 * u, 20.4 * u, 19.6 * u),
          stroke,
        );
      case KIconKind.insights:
        for (final (x, top) in [(4.6, 13.2), (10.1, 8.8), (15.6, 5.2)]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x * u, top * u, 3.8 * u, (19.8 - top) * u),
              Radius.circular(1.6 * u),
            ),
            stroke,
          );
        }
      case KIconKind.categories:
        for (final (x, y) in [
          (4.4, 4.4),
          (13.4, 4.4),
          (4.4, 13.4),
          (13.4, 13.4)
        ]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x * u, y * u, 6.2 * u, 6.2 * u),
              Radius.circular(2 * u),
            ),
            stroke,
          );
        }
      case KIconKind.settings:
        // Proper recognisable gear (Salman v10.2.1: the old
        // circle-and-lines read as a sun, not settings).
        // Eight trapezoidal teeth around a ring with a centre
        // hole — the classic settings silhouette, same family.
        final gear = Path()..fillType = PathFillType.evenOdd;
        const teeth = 8;
        for (var i = 0; i < teeth; i++) {
          final a = i * math.pi * 2 / teeth - math.pi / 2;
          // tooth: outer arc segment, valley arc segment
          for (final (da, r) in [
            (-0.20, 6.4),
            (-0.13, 9.3),
            (0.13, 9.3),
            (0.20, 6.4),
          ]) {
            final p = o(12 + r * math.cos(a + da), 12 + r * math.sin(a + da));
            if (i == 0 && da == -0.20) {
              gear.moveTo(p.dx, p.dy);
            } else {
              gear.lineTo(p.dx, p.dy);
            }
          }
          final va = a + math.pi / teeth;
          final vp = o(12 + 6.4 * math.cos(va), 12 + 6.4 * math.sin(va));
          gear.quadraticBezierTo(
            12 * u + 6.9 * u * math.cos(a + math.pi / teeth),
            12 * u + 6.9 * u * math.sin(a + math.pi / teeth),
            vp.dx,
            vp.dy,
          );
        }
        gear.close();
        gear.addOval(Rect.fromCircle(center: o(12, 12), radius: 3.1 * u));
        canvas.drawPath(gear, fill);
      case KIconKind.plus:
        // Manual add (Salman v10.2.1): clean plus, same stroke.
        final plus = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * u
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(o(12, 5.5), o(12, 18.5), plus);
        canvas.drawLine(o(5.5, 12), o(18.5, 12), plus);
      case KIconKind.ai:
        _paintSpark(canvas, size, fill, core);
    }
  }

  /// Premium AI mark (v10.2): tapered eight-ray asterisk,
  /// inspired by modern AI marks (Claude/Gemini style) but
  /// drawn original — clean, minimal, no cheap sparkle clutter.
  /// Long/short alternating rays give it a crafted rhythm;
  /// cream core keeps it in the icon family.
  static void _paintSpark(Canvas canvas, Size size, Paint fill, Color core) {
    final u = size.width / 24;
    final c = Offset(12 * u, 12 * u);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 - math.pi / 2;
      final len = (i.isEven ? 9.6 : 7.4) * u;
      final w = (i.isEven ? 1.55 : 1.3) * u;
      final dir = Offset(math.cos(a), math.sin(a));
      final perp = Offset(-dir.dy, dir.dx);
      final tip = c + dir * len;
      final baseL = c + perp * w + dir * (1.2 * u);
      final baseR = c - perp * w + dir * (1.2 * u);
      final path = Path()
        ..moveTo(baseL.dx, baseL.dy)
        ..quadraticBezierTo((c + dir * (len * 0.62) + perp * (w * 0.55)).dx,
            (c + dir * (len * 0.62) + perp * (w * 0.55)).dy, tip.dx, tip.dy)
        ..quadraticBezierTo((c + dir * (len * 0.62) - perp * (w * 0.55)).dx,
            (c + dir * (len * 0.62) - perp * (w * 0.55)).dy, baseR.dx, baseR.dy)
        ..quadraticBezierTo(c.dx, c.dy, baseL.dx, baseL.dy)
        ..close();
      canvas.drawPath(path, fill);
    }
    canvas.drawCircle(c, 1.55 * u, Paint()..color = core);
  }

  @override
  bool shouldRepaint(_KIconPainter old) =>
      old.kind != kind || old.color != color || old.core != core;
}

/// Khoroch AI mark (v10.2): tapered eight-ray asterisk,
/// cream core — premium minimal, same family as [KIcon].
class AiMark extends StatelessWidget {
  final double size;
  final Color? color;
  const AiMark({super.key, this.size = 22, this.color});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return KIcon(KIconKind.ai, size: size, color: color ?? ink.lime);
  }
}
