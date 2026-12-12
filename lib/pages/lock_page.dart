// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/motion.dart';
import 'dart:math' as _math;

double _sin(double x) => _math.sin(x);

/// App lock screen: 4-digit PIN pad only (fingerprint removed v10).
class LockPage extends StatefulWidget {
  final Store store;
  final VoidCallback onUnlocked;
  const LockPage({super.key, required this.store, required this.onUnlocked});
  @override
  State<LockPage> createState() => _LockPageState();
}

class _LockPageState extends State<LockPage>
    with SingleTickerProviderStateMixin {
  String _pin = '';
  String? _error;
  late final AnimationController _shake =
      AnimationController(vsync: this, duration: DTMotion.entrance);

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _digit(String d) {
    if (_pin.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin += d;
      _error = null;
    });
    if (_pin.length == 4) {
      if (widget.store.verifyPin(_pin)) {
        HapticFeedback.mediumImpact();
        widget.onUnlocked();
      } else {
        HapticFeedback.heavyImpact();
        _shake.forward(from: 0);
        setState(() {
          _pin = '';
          _error = 'Wrong PIN — try again';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: K.margin),
          child: Column(
            children: [
              const Spacer(flex: 2),
              ScaleIn(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: ink.forest,
                    borderRadius: BorderRadius.circular(DTRadius.lg),
                  ),
                  child: AppIcon(Icons.lock_outline, size: 36, color: ink.lime),
                ),
              ),
              const SizedBox(height: K.s20),
              Text('Khoroch locked', style: theme.textTheme.headlineLarge),
              const SizedBox(height: DTSpacing.xs),
              Text('Enter PIN to unlock',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: ink.textMuted)),
              const SizedBox(height: K.s24),
              AnimatedBuilder(
                animation: _shake,
                builder: (context, child) {
                  final t = _shake.value;
                  final dx = (1 - t) * 12 * _sin(t * 18.85);
                  return Transform.translate(
                      offset: Offset(dx, 0), child: child);
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 4; i++)
                      AnimatedContainer(
                        duration: K.fast,
                        curve: K.spring,
                        margin: const EdgeInsets.symmetric(
                            horizontal: DTSpacing.sm),
                        width: i < _pin.length ? 18 : 14,
                        height: i < _pin.length ? 18 : 14,
                        decoration: BoxDecoration(
                          color: i < _pin.length ? ink.lime : ink.surface2,
                          shape: BoxShape.circle,
                          boxShadow: DTElevation.card,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: K.s12),
              SizedBox(
                height: 22,
                child: _error == null
                    ? null
                    : Text(_error!,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: ink.danger)),
              ),
              const Spacer(),
              // Equal-cell grid: 0 sits centred under 2 (Salman).
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Column(
                  children: [
                    for (final row in [
                      ['1', '2', '3'],
                      ['4', '5', '6'],
                      ['7', '8', '9'],
                      ['', '0', 'back'],
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: DTSpacing.md),
                        child: Row(
                          children: [
                            for (final d in row)
                              Expanded(
                                child: d.isEmpty
                                    ? const SizedBox(height: 64)
                                    : d == 'back'
                                        ? _keyIcon(Icons.backspace_outlined,
                                            () {
                                            if (_pin.isNotEmpty) {
                                              setState(() => _pin =
                                                  _pin.substring(
                                                      0, _pin.length - 1));
                                            }
                                          })
                                        : _key(d),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const Spacer(),
              Text('by Naimur Rahman', style: theme.textTheme.labelMedium),
              const SizedBox(height: K.s16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _key(String d) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DTSpacing.sm),
      child: PressScale(
        onTap: () => _digit(d),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: ink.surface,
            borderRadius: BorderRadius.circular(DTRadius.lg),
            boxShadow: DTElevation.card,
          ),
          alignment: Alignment.center,
          child: Text(d, style: theme.textTheme.headlineMedium),
        ),
      ),
    );
  }

  Widget _keyIcon(IconData icon, VoidCallback onTap) {
    final ink = InkTone.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DTSpacing.sm),
      child: PressScale(
        onTap: onTap,
        child: Container(
          height: 64,
          alignment: Alignment.center,
          child: AppIcon(icon, size: 30, color: ink.forest),
        ),
      ),
    );
  }
}
