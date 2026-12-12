// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/kit.dart';
import '../widgets/motion.dart';

/// App lock screen: 4-digit PIN pad, optional fingerprint
/// (separate toggle in Settings), fallback to PIN always.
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
  void initState() {
    super.initState();
    if (widget.store.fingerprintEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fingerprint());
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Future<void> _fingerprint() async {
    try {
      final auth = LocalAuthentication();
      final ok = await auth.authenticate(
        localizedReason: 'Unlock Khoroch',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (ok && mounted) widget.onUnlocked();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Fingerprint kaj korlo na — PIN dao');
      }
    }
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
          _error = 'Wrong PIN — abar try koro';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: GeometricBackground()),
          SafeArea(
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
                      child: AppIcon(Icons.lock_outline,
                          size: 36, color: ink.lime),
                    ),
                  ),
                  const SizedBox(height: K.s20),
                  Text('Khoroch locked', style: theme.textTheme.headlineLarge),
                  const SizedBox(height: DTSpacing.xs),
                  Text('PIN dao unlock korte',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: ink.textMuted)),
                  const SizedBox(height: K.s24),
                  AnimatedBuilder(
                    animation: _shake,
                    builder: (context, child) {
                      final t = _shake.value;
                      final dx = t == 0
                          ? 0.0
                          : (1 - t) * 10 * (t * 6 % 2 < 1 ? 1 : -1);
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
                              border: Border.all(color: ink.line),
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
                  for (final row in [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: DTSpacing.md),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final d in row) _key(d),
                        ],
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.store.fingerprintEnabled)
                        _keyIcon(Icons.fingerprint, _fingerprint)
                      else
                        const SizedBox(width: 76),
                      _key('0'),
                      _keyIcon(Icons.backspace_outlined, () {
                        if (_pin.isNotEmpty) {
                          setState(
                              () => _pin = _pin.substring(0, _pin.length - 1));
                        }
                      }),
                    ],
                  ),
                  const Spacer(),
                  Text('by Naimur Rahman', style: theme.textTheme.labelMedium),
                  const SizedBox(height: K.s16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _key(String d) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DTSpacing.md),
      child: PressScale(
        onTap: () => _digit(d),
        child: Container(
          width: 76,
          height: 64,
          decoration: BoxDecoration(
            color: ink.surface,
            borderRadius: BorderRadius.circular(DTRadius.lg),
            border: Border.all(color: ink.line),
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
      padding: const EdgeInsets.symmetric(horizontal: DTSpacing.md),
      child: PressScale(
        onTap: onTap,
        child: Container(
          width: 76,
          height: 64,
          alignment: Alignment.center,
          child: AppIcon(icon, size: 30, color: ink.forest),
        ),
      ),
    );
  }
}
