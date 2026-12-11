// ignore_for_file: type=lint
import 'package:flutter/material.dart';

/// Salman's own icon set — drawn from scratch for his app universe.
/// Signature: one confident rounded stroke (matched to label weight)
/// plus a single ink dot, like the full stop in his headlines.
/// Motion: strokes draw on, the dot pops last, spring settle — felt,
/// not bouncy. No borrowed icon font, no external assets.
enum SaluIconKind {
  home,
  debts,
  insights,
  settings,
  add,
  edit,
  delete,
  pin,
  search,
  check,
  checkCircle,
  doneAll,
  close,
  back,
  forward,
  up,
  calendar,
  wallet,
  chart,
  spark,
  stop,
  refresh,
  share,
  eye,
  eyeOff,
  paste,
  info,
  error,
  history,
  person,
  receipt,
  searchOff,
  trendUp,
  trendDown,
  fire,
  shield,
  repeat,
  arrowIn,
  arrowOut,
  transport,
  food,
  groceries,
  house,
  mobile,
  study,
  health,
  gaming,
  hangout,
  smoking,
  shopping,
  gift,
  travel,
  bills,
  clothes,
  fitness,
  pet,
  work,
  heart,
  generic,
}

class SaluIcon extends StatefulWidget {
  final SaluIconKind kind;
  final double size;
  final Color? color;
  final bool active;
  const SaluIcon(this.kind,
      {super.key, this.size = 24, this.color, this.active = false});

  @override
  State<SaluIcon> createState() => _SaluIconState();
}

class _SaluIconState extends State<SaluIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 460));

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void didUpdateWidget(SaluIcon old) {
    super.didUpdateWidget(old);
    if (old.kind != widget.kind || old.active != widget.active) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurface;
    return Semantics(
      image: true,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = Curves.easeOutCubic.transform(_c.value);
            return Transform.scale(
              scale: 0.9 + 0.1 * t,
              child: CustomPaint(
                painter: _SaluPainter(widget.kind, color, t, widget.active),
              ),
            );
          },
        ),
      ),
    );
  }
}

Path _line(List<Offset> pts, {bool close = false}) {
  final p = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (final o in pts.skip(1)) {
    p.lineTo(o.dx, o.dy);
  }
  if (close) p.close();
  return p;
}

Path _curve(Offset a, Offset c1, Offset c2, Offset b) => Path()
  ..moveTo(a.dx, a.dy)
  ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, b.dx, b.dy);

Path _circle(double x, double y, double r) =>
    Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

Path _rrect(double x, double y, double w, double h, double r) => Path()
  ..addRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)));

Path _arc(double x, double y, double r, double start, double sweep) => Path()
  ..addArc(Rect.fromCircle(center: Offset(x, y), radius: r), start, sweep);

/// Returns (stroke paths, signature dot centre) on a 24 grid.
(List<Path>, Offset) _geometry(SaluIconKind k) {
  switch (k) {
    case SaluIconKind.home:
    case SaluIconKind.house:
      return (
        [
          _line([Offset(4, 11), Offset(12, 4), Offset(20, 11)]),
          _line(
              [Offset(6, 9.5), Offset(6, 20), Offset(18, 20), Offset(18, 9.5)]),
          _line([
            Offset(10, 20),
            Offset(10, 14.5),
            Offset(14, 14.5),
            Offset(14, 20)
          ]),
        ],
        Offset(12, 11.5)
      );
    case SaluIconKind.debts:
    case SaluIconKind.wallet:
      return (
        [
          _rrect(3.5, 6, 17, 13, 3.5),
          _line([Offset(3.5, 10), Offset(20.5, 10)]),
          _curve(Offset(8, 6), Offset(10, 3.8), Offset(15, 3.8), Offset(17, 6)),
        ],
        Offset(16.5, 14.5)
      );
    case SaluIconKind.insights:
    case SaluIconKind.chart:
      return (
        [
          _line([Offset(4, 4), Offset(4, 20), Offset(20, 20)]),
          _line([Offset(8, 16), Offset(8, 12)]),
          _line([Offset(12.5, 16), Offset(12.5, 8.5)]),
          _line([Offset(17, 16), Offset(17, 6)]),
        ],
        Offset(17, 6)
      );
    case SaluIconKind.settings:
      return (
        [
          _line([Offset(4, 7), Offset(20, 7)]),
          _line([Offset(4, 12), Offset(20, 12)]),
          _line([Offset(4, 17), Offset(20, 17)]),
          _circle(9, 7, 2.2),
          _circle(15, 12, 2.2),
          _circle(7.5, 17, 2.2),
        ],
        Offset(18.5, 17)
      );
    case SaluIconKind.add:
      return (
        [
          _line([Offset(12, 5), Offset(12, 19)]),
          _line([Offset(5, 12), Offset(19, 12)]),
        ],
        Offset(19, 5)
      );
    case SaluIconKind.edit:
      return (
        [
          _line([
            Offset(5, 19),
            Offset(6, 15),
            Offset(16.5, 4.5),
            Offset(19.5, 7.5),
            Offset(9, 18)
          ], close: true),
          _line([Offset(14.5, 6.5), Offset(17.5, 9.5)]),
        ],
        Offset(5, 19)
      );
    case SaluIconKind.delete:
      return (
        [
          _line([Offset(4, 7), Offset(20, 7)]),
          _line([Offset(6, 7), Offset(7, 20), Offset(17, 20), Offset(18, 7)]),
          _line([
            Offset(9.5, 7),
            Offset(9.5, 4.5),
            Offset(14.5, 4.5),
            Offset(14.5, 7)
          ]),
          _line([Offset(10, 11), Offset(10, 16)]),
          _line([Offset(14, 11), Offset(14, 16)]),
        ],
        Offset(12, 13.5)
      );
    case SaluIconKind.pin:
      return (
        [
          _line([
            Offset(9, 4),
            Offset(15, 4),
            Offset(15, 10),
            Offset(17.5, 13),
            Offset(6.5, 13),
            Offset(9, 10)
          ], close: true),
          _line([Offset(12, 13), Offset(12, 20.5)]),
        ],
        Offset(12, 7)
      );
    case SaluIconKind.search:
    case SaluIconKind.searchOff:
      return (
        [
          _circle(10.5, 10.5, 6),
          _line([Offset(15, 15), Offset(20, 20)]),
          if (k == SaluIconKind.searchOff)
            _line([Offset(8.5, 10.5), Offset(12.5, 10.5)]),
        ],
        Offset(10.5, 10.5)
      );
    case SaluIconKind.check:
      return (
        [
          _line([Offset(4.5, 12.5), Offset(9.5, 17.5), Offset(19.5, 6.5)])
        ],
        Offset(19.5, 6.5)
      );
    case SaluIconKind.checkCircle:
      return (
        [
          _circle(12, 12, 8.5),
          _line([Offset(8, 12.5), Offset(11, 15.5), Offset(16.5, 9)]),
        ],
        Offset(16.5, 9)
      );
    case SaluIconKind.doneAll:
      return (
        [
          _line([Offset(2.5, 13), Offset(6.5, 17), Offset(14, 7)]),
          _line([Offset(10, 17.5), Offset(11.5, 19), Offset(21, 8.5)]),
        ],
        Offset(21, 8.5)
      );
    case SaluIconKind.close:
      return (
        [
          _line([Offset(6, 6), Offset(18, 18)]),
          _line([Offset(18, 6), Offset(6, 18)]),
        ],
        Offset(12, 12)
      );
    case SaluIconKind.back:
      return (
        [
          _line([Offset(20, 12), Offset(5, 12)]),
          _line([Offset(10.5, 6), Offset(4.5, 12), Offset(10.5, 18)]),
        ],
        Offset(20, 12)
      );
    case SaluIconKind.forward:
      return (
        [
          _line([Offset(4, 12), Offset(19, 12)]),
          _line([Offset(13.5, 6), Offset(19.5, 12), Offset(13.5, 18)]),
        ],
        Offset(4, 12)
      );
    case SaluIconKind.up:
      return (
        [
          _line([Offset(12, 20), Offset(12, 5)]),
          _line([Offset(6, 10.5), Offset(12, 4.5), Offset(18, 10.5)]),
        ],
        Offset(12, 20)
      );
    case SaluIconKind.calendar:
      return (
        [
          _rrect(4, 5.5, 16, 15, 3),
          _line([Offset(4, 10), Offset(20, 10)]),
          _line([Offset(8, 3.5), Offset(8, 7.5)]),
          _line([Offset(16, 3.5), Offset(16, 7.5)]),
        ],
        Offset(12, 15)
      );
    case SaluIconKind.spark:
      return (
        [
          _curve(
              Offset(12, 3.5), Offset(13, 8), Offset(16, 11), Offset(20.5, 12)),
          _curve(Offset(20.5, 12), Offset(16, 13), Offset(13, 16),
              Offset(12, 20.5)),
          _curve(
              Offset(12, 20.5), Offset(11, 16), Offset(8, 13), Offset(3.5, 12)),
          _curve(
              Offset(3.5, 12), Offset(8, 11), Offset(11, 8), Offset(12, 3.5)),
        ],
        Offset(18.5, 5.5)
      );
    case SaluIconKind.stop:
      return ([_rrect(6.5, 6.5, 11, 11, 3)], Offset(12, 12));
    case SaluIconKind.refresh:
    case SaluIconKind.repeat:
      return (
        [
          _arc(12, 12, 7.5, -0.4, 4.6),
          _line([Offset(19.5, 4.5), Offset(19.8, 9), Offset(15.5, 8.2)]),
        ],
        Offset(12, 12)
      );
    case SaluIconKind.share:
      return (
        [
          _line([Offset(12, 15), Offset(12, 4)]),
          _line([Offset(7, 8), Offset(12, 3.5), Offset(17, 8)]),
          _line([Offset(5, 13), Offset(5, 20), Offset(19, 20), Offset(19, 13)]),
        ],
        Offset(12, 16.5)
      );
    case SaluIconKind.eye:
    case SaluIconKind.eyeOff:
      return (
        [
          _curve(Offset(3, 12), Offset(7, 6), Offset(17, 6), Offset(21, 12)),
          _curve(Offset(21, 12), Offset(17, 18), Offset(7, 18), Offset(3, 12)),
          _circle(12, 12, 3),
          if (k == SaluIconKind.eyeOff)
            _line([Offset(4.5, 19.5), Offset(19.5, 4.5)]),
        ],
        Offset(12, 12)
      );
    case SaluIconKind.paste:
      return (
        [
          _rrect(6, 5, 12, 16, 2.5),
          _rrect(9, 3, 6, 4, 1.8),
          _line([Offset(9.5, 12), Offset(14.5, 12)]),
          _line([Offset(9.5, 16), Offset(13, 16)]),
        ],
        Offset(15.5, 16)
      );
    case SaluIconKind.info:
    case SaluIconKind.error:
      return (
        [
          _circle(12, 12, 8.5),
          _line([
            Offset(12, k == SaluIconKind.info ? 11 : 8),
            Offset(12, k == SaluIconKind.info ? 16.5 : 13.5)
          ]),
        ],
        Offset(12, k == SaluIconKind.info ? 7.8 : 16.8)
      );
    case SaluIconKind.history:
      return (
        [
          _arc(12, 12, 7.5, 0.6, 5.0),
          _line([Offset(4.5, 5), Offset(4.8, 9.5), Offset(9, 8.5)]),
          _line([Offset(12, 8), Offset(12, 12.5), Offset(15.5, 14.5)]),
        ],
        Offset(12, 12.5)
      );
    case SaluIconKind.person:
      return (
        [
          _circle(12, 8, 3.8),
          _curve(Offset(4.5, 20.5), Offset(6, 15.5), Offset(18, 15.5),
              Offset(19.5, 20.5)),
        ],
        Offset(12, 8)
      );
    case SaluIconKind.receipt:
    case SaluIconKind.bills:
    case SaluIconKind.generic:
      return (
        [
          _line([
            Offset(6, 3.5),
            Offset(18, 3.5),
            Offset(18, 20.5),
            Offset(15, 18.8),
            Offset(12, 20.5),
            Offset(9, 18.8),
            Offset(6, 20.5)
          ], close: true),
          _line([Offset(9, 8), Offset(15, 8)]),
          _line([Offset(9, 12), Offset(15, 12)]),
        ],
        Offset(12, 16)
      );
    case SaluIconKind.trendUp:
      return (
        [
          _line([
            Offset(4, 17),
            Offset(9.5, 11),
            Offset(13, 14),
            Offset(19.5, 6)
          ]),
          _line([Offset(14.5, 5.5), Offset(20, 5.5), Offset(20, 11)]),
        ],
        Offset(9.5, 11)
      );
    case SaluIconKind.trendDown:
      return (
        [
          _line([
            Offset(4, 7),
            Offset(9.5, 13),
            Offset(13, 10),
            Offset(19.5, 18)
          ]),
          _line([Offset(14.5, 18.5), Offset(20, 18.5), Offset(20, 13)]),
        ],
        Offset(9.5, 13)
      );
    case SaluIconKind.fire:
      return (
        [
          _curve(Offset(12, 3.5), Offset(15, 8), Offset(18.5, 10.5),
              Offset(18.5, 15)),
          _curve(Offset(18.5, 15), Offset(18.5, 19), Offset(15.5, 21),
              Offset(12, 21)),
          _curve(Offset(12, 21), Offset(8.5, 21), Offset(5.5, 19),
              Offset(5.5, 15)),
          _curve(Offset(5.5, 15), Offset(5.5, 11), Offset(9, 9), Offset(10, 6)),
          _curve(Offset(10, 6), Offset(10.8, 8), Offset(11.5, 8.5),
              Offset(12, 3.5)),
        ],
        Offset(12, 16)
      );
    case SaluIconKind.shield:
      return (
        [
          _curve(Offset(12, 3.5), Offset(15.5, 5.5), Offset(18, 6),
              Offset(19.5, 6)),
          _curve(Offset(19.5, 6), Offset(19.5, 14), Offset(16.5, 18.5),
              Offset(12, 20.5)),
          _curve(Offset(12, 20.5), Offset(7.5, 18.5), Offset(4.5, 14),
              Offset(4.5, 6)),
          _curve(
              Offset(4.5, 6), Offset(6, 6), Offset(8.5, 5.5), Offset(12, 3.5)),
          _line([Offset(9, 12), Offset(11.2, 14.2), Offset(15.5, 9.8)]),
        ],
        Offset(12, 12)
      );
    case SaluIconKind.arrowIn:
      return (
        [
          _line([Offset(18, 6), Offset(7, 17)]),
          _line([Offset(7, 10.5), Offset(6.5, 17.5), Offset(13.5, 17)]),
        ],
        Offset(18, 6)
      );
    case SaluIconKind.arrowOut:
      return (
        [
          _line([Offset(6, 18), Offset(17, 7)]),
          _line([Offset(10.5, 6.5), Offset(17.5, 6.5), Offset(17.5, 13.5)]),
        ],
        Offset(6, 18)
      );
    case SaluIconKind.transport:
      return (
        [
          _rrect(4, 5, 16, 11, 3),
          _line([Offset(4, 11.5), Offset(20, 11.5)]),
          _line([Offset(8, 5), Offset(8, 11.5)]),
          _line([Offset(16, 5), Offset(16, 11.5)]),
          _circle(7.5, 18.5, 1.9),
          _circle(16.5, 18.5, 1.9),
        ],
        Offset(12, 14)
      );
    case SaluIconKind.food:
      return (
        [
          _line([Offset(7, 3.5), Offset(7, 9), Offset(10, 9), Offset(10, 3.5)]),
          _line([Offset(8.5, 9), Offset(8.5, 20.5)]),
          _curve(Offset(16.5, 3.5), Offset(19, 7), Offset(18.5, 11),
              Offset(16.5, 12)),
          _line([Offset(16.5, 3.5), Offset(16.5, 20.5)]),
        ],
        Offset(12.5, 17)
      );
    case SaluIconKind.groceries:
      return (
        [
          _line([Offset(4, 9), Offset(20, 9), Offset(18, 20), Offset(6, 20)],
              close: true),
          _curve(
              Offset(8.5, 9), Offset(9, 4.5), Offset(15, 4.5), Offset(15.5, 9)),
          _line([Offset(9.5, 13), Offset(9.5, 16.5)]),
          _line([Offset(14.5, 13), Offset(14.5, 16.5)]),
        ],
        Offset(12, 14.5)
      );
    case SaluIconKind.mobile:
      return (
        [
          _rrect(7, 3, 10, 18, 2.8),
          _line([Offset(10.5, 6), Offset(13.5, 6)]),
        ],
        Offset(12, 17.5)
      );
    case SaluIconKind.study:
      return (
        [
          _curve(Offset(12, 6), Offset(9.5, 4.2), Offset(6, 4), Offset(4, 4.5)),
          _line([Offset(4, 4.5), Offset(4, 19.5)]),
          _curve(Offset(4, 19.5), Offset(6, 19), Offset(9.5, 19.2),
              Offset(12, 21)),
          _curve(
              Offset(12, 6), Offset(14.5, 4.2), Offset(18, 4), Offset(20, 4.5)),
          _line([Offset(20, 4.5), Offset(20, 19.5)]),
          _curve(Offset(20, 19.5), Offset(18, 19), Offset(14.5, 19.2),
              Offset(12, 21)),
          _line([Offset(12, 6), Offset(12, 21)]),
        ],
        Offset(12, 11)
      );
    case SaluIconKind.health:
      return (
        [
          _rrect(4, 6.5, 16, 13.5, 3),
          _line([
            Offset(9.5, 6.5),
            Offset(9.5, 4),
            Offset(14.5, 4),
            Offset(14.5, 6.5)
          ]),
          _line([Offset(12, 10.5), Offset(12, 16.5)]),
          _line([Offset(9, 13.5), Offset(15, 13.5)]),
        ],
        Offset(12, 13.5)
      );
    case SaluIconKind.gaming:
      return (
        [
          _curve(Offset(7, 8), Offset(4.5, 8), Offset(3, 11), Offset(3.5, 15)),
          _curve(Offset(3.5, 15), Offset(3.8, 18), Offset(6.5, 18.5),
              Offset(8.5, 16.5)),
          _line([Offset(8.5, 16.5), Offset(15.5, 16.5)]),
          _curve(Offset(15.5, 16.5), Offset(17.5, 18.5), Offset(20.2, 18),
              Offset(20.5, 15)),
          _curve(
              Offset(20.5, 15), Offset(21, 11), Offset(19.5, 8), Offset(17, 8)),
          _line([Offset(17, 8), Offset(7, 8)]),
          _line([Offset(7.5, 11), Offset(7.5, 14.5)]),
          _line([Offset(5.8, 12.8), Offset(9.2, 12.8)]),
        ],
        Offset(16.5, 11.5)
      );
    case SaluIconKind.hangout:
      return (
        [
          _line(
              [Offset(5, 9), Offset(17, 9), Offset(16, 19.5), Offset(6, 19.5)],
              close: true),
          _arc(17.5, 13, 3.2, -1.2, 2.4),
          _curve(
              Offset(9, 6), Offset(8, 4.5), Offset(10, 3.8), Offset(9.2, 2.8)),
          _curve(Offset(13.5, 6), Offset(12.5, 4.5), Offset(14.5, 3.8),
              Offset(13.7, 2.8)),
        ],
        Offset(11, 14.5)
      );
    case SaluIconKind.smoking:
      return (
        [
          _line([Offset(3.5, 16.5), Offset(16, 16.5)]),
          _line([Offset(16, 14.5), Offset(16, 18.5)]),
          _line([Offset(19, 14.5), Offset(19, 18.5)]),
          _curve(Offset(17.5, 11), Offset(16.5, 8.5), Offset(18.5, 7),
              Offset(17.8, 4.5)),
        ],
        Offset(8, 16.5)
      );
    case SaluIconKind.shopping:
      return (
        [
          _line([
            Offset(5.5, 8),
            Offset(18.5, 8),
            Offset(17.5, 20.5),
            Offset(6.5, 20.5)
          ], close: true),
          _curve(Offset(9, 10.5), Offset(9, 4.5), Offset(15, 4.5),
              Offset(15, 10.5)),
        ],
        Offset(12, 15)
      );
    case SaluIconKind.gift:
      return (
        [
          _rrect(4, 10, 16, 10.5, 2),
          _line([Offset(3.5, 10), Offset(20.5, 10)]),
          _line([Offset(12, 10), Offset(12, 20.5)]),
          _curve(
              Offset(12, 10), Offset(8, 10), Offset(6.5, 7.5), Offset(8, 5.8)),
          _curve(
              Offset(8, 5.8), Offset(10, 4.2), Offset(12, 7), Offset(12, 10)),
          _curve(Offset(12, 10), Offset(16, 10), Offset(17.5, 7.5),
              Offset(16, 5.8)),
          _curve(
              Offset(16, 5.8), Offset(14, 4.2), Offset(12, 7), Offset(12, 10)),
        ],
        Offset(12, 15.5)
      );
    case SaluIconKind.travel:
      return (
        [
          _line([
            Offset(3.5, 12.5),
            Offset(20.5, 5),
            Offset(16, 20),
            Offset(12.5, 15)
          ], close: true),
          _line([Offset(12.5, 15), Offset(20.5, 5)]),
        ],
        Offset(8, 15.5)
      );
    case SaluIconKind.clothes:
      return (
        [
          _curve(Offset(9, 4.5), Offset(10, 6.5), Offset(14, 6.5),
              Offset(15, 4.5)),
          _line([
            Offset(9, 4.5),
            Offset(4, 8),
            Offset(6.5, 11.5),
            Offset(8, 10.5),
            Offset(8, 20),
            Offset(16, 20),
            Offset(16, 10.5),
            Offset(17.5, 11.5),
            Offset(20, 8),
            Offset(15, 4.5)
          ]),
        ],
        Offset(12, 14.5)
      );
    case SaluIconKind.fitness:
      return (
        [
          _line([Offset(6.5, 8), Offset(6.5, 16)]),
          _line([Offset(17.5, 8), Offset(17.5, 16)]),
          _line([Offset(3.5, 10), Offset(3.5, 14)]),
          _line([Offset(20.5, 10), Offset(20.5, 14)]),
          _line([Offset(6.5, 12), Offset(17.5, 12)]),
        ],
        Offset(12, 12)
      );
    case SaluIconKind.pet:
      return (
        [
          _circle(7, 8, 2),
          _circle(12, 6, 2.1),
          _circle(17, 8, 2),
          _curve(
              Offset(6, 17), Offset(6, 13.5), Offset(18, 13.5), Offset(18, 17)),
          _curve(Offset(18, 17), Offset(18, 20), Offset(15, 20.5),
              Offset(12, 20.5)),
          _curve(
              Offset(12, 20.5), Offset(9, 20.5), Offset(6, 20), Offset(6, 17)),
        ],
        Offset(12, 16.5)
      );
    case SaluIconKind.work:
      return (
        [
          _rrect(3.5, 8, 17, 12, 3),
          _line([Offset(9, 8), Offset(9, 5.5), Offset(15, 5.5), Offset(15, 8)]),
          _line([Offset(3.5, 13), Offset(20.5, 13)]),
        ],
        Offset(12, 16.5)
      );
    case SaluIconKind.heart:
      return (
        [
          _curve(Offset(12, 20.5), Offset(5, 15.5), Offset(3.8, 11),
              Offset(6.5, 7.5)),
          _curve(Offset(6.5, 7.5), Offset(8.8, 4.8), Offset(12, 6.5),
              Offset(12, 9)),
          _curve(Offset(12, 9), Offset(12, 6.5), Offset(15.2, 4.8),
              Offset(17.5, 7.5)),
          _curve(Offset(17.5, 7.5), Offset(20.2, 11), Offset(19, 15.5),
              Offset(12, 20.5)),
        ],
        Offset(12, 12.5)
      );
  }
}

class _SaluPainter extends CustomPainter {
  final SaluIconKind kind;
  final Color color;
  final double t;
  final bool active;
  _SaluPainter(this.kind, this.color, this.t, this.active);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    canvas.scale(s);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      // Stroke in grid units, matched to label weight.
      ..strokeWidth = active ? 2.15 : 1.85
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final (paths, dot) = _geometry(kind);
    for (var i = 0; i < paths.length; i++) {
      // Stagger sub-strokes slightly so the icon draws itself.
      final local = ((t * 1.25) - i * 0.07).clamp(0.0, 1.0).toDouble();
      if (local <= 0) continue;
      for (final metric in paths[i].computeMetrics()) {
        canvas.drawPath(metric.extractPath(0, metric.length * local), paint);
      }
    }
    // Signature ink dot pops in last.
    final dt = ((t - 0.55) / 0.45).clamp(0.0, 1.0).toDouble();
    if (dt > 0) {
      final r = 1.35 * Curves.easeOutBack.transform(dt);
      canvas.drawCircle(
          dot,
          r,
          Paint()
            ..color = const Color(0xFF0E7A5B).withValues(alpha: dt)
            ..style = PaintingStyle.fill);
    }
  }

  @override
  bool shouldRepaint(_SaluPainter old) =>
      old.kind != kind ||
      old.color != color ||
      old.t != t ||
      old.active != active;
}
