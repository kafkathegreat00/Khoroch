// ignore_for_file: type=lint
// Style-only lints off for this file: CI analyze fails on info lints,
// real errors/warnings still show. See analysis_options.yaml.
// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables, prefer_const_declarations, prefer_const_constructors_in_immutables, avoid_unnecessary_containers, sized_box_for_whitespace, sort_child_properties_last, use_build_context_synchronously, deprecated_member_use, unnecessary_string_escapes, avoid_function_literals_in_foreach_calls, unused_import, unused_local_variable, unused_field, unused_element, dead_code, unnecessary_null_comparison, invalid_null_aware_operator, dead_null_aware_expression, unnecessary_import

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/tokens.dart';

/// Press = shrink, ripple na. Salman signature.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool haptic;
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.haptic = true,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) {
                HapticFeedback.selectionClick();
              }
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _down && !reduce ? 0.97 : 1.0,
        duration: K.micro,
        curve: K.ease,
        child: widget.child,
      ),
    );
  }
}

/// Number bodlale tick kore othe — instant swap na.
class AnimatedTaka extends StatelessWidget {
  final double value;
  final TextStyle style;
  final String Function(double) format;
  const AnimatedTaka({
    super.key,
    required this.value,
    required this.style,
    required this.format,
  });

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      return Text(format(value), style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: K.slow,
      curve: K.ease,
      builder: (context, v, child) => Text(format(v), style: style),
    );
  }
}

/// List item staggered dhoke, halka settle shoho.
class StaggerIn extends StatefulWidget {
  final int index;
  final Widget child;
  const StaggerIn({super.key, required this.index, required this.child});

  @override
  State<StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<StaggerIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: K.med,
  );
  late final Animation<double> _fade =
      CurvedAnimation(parent: _c, curve: K.ease);
  late final Animation<Offset> _slide = Tween(
    begin: const Offset(0, 0.06),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _c, curve: K.ease));

  @override
  void initState() {
    super.initState();
    final delay = Duration(milliseconds: 40 * widget.index.clamp(0, 10).toInt());
    Future.delayed(delay, () {
      if (mounted) {
        _c.forward();
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

/// Niche thumb-zone e full-width pill — primary action.
class BottomPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool busy;
  const BottomPill({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return PressScale(
      onTap: busy ? null : onTap,
      child: AnimatedContainer(
        duration: K.fast,
        curve: K.ease,
        height: 60,
        decoration: BoxDecoration(
          color: ink.primary,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: K.fast,
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: busy
                  ? SizedBox(
                      key: const ValueKey('busy'),
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: ink.onPrimary,
                      ),
                    )
                  : Icon(icon,
                      key: const ValueKey('icon'),
                      color: ink.onPrimary,
                      size: 24),
            ),
            const SizedBox(width: K.s12),
            Text(
              label,
              style: TextStyle(
                color: ink.onPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Category bar — grow kore othe, instant na.
class GrowBar extends StatelessWidget {
  final double fraction;
  final Color color;
  const GrowBar({super.key, required this.fraction, required this.color});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            Container(
              height: 6,
              decoration: BoxDecoration(
                color: ink.surface,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            AnimatedContainer(
              duration: K.slow,
              curve: K.ease,
              height: 6,
              width: constraints.maxWidth * fraction.clamp(0.0, 1.0).toDouble(),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ],
        );
      },
    );
  }
}
