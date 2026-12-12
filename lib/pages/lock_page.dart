// ignore_for_file: type=lint, deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/kit.dart';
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
  int _wrong = 0;
  int _cooldown = 0; // seconds left after 5 wrong tries
  Timer? _cooldownTimer;
  late final AnimationController _shake =
      AnimationController(vsync: this, duration: DTMotion.entrance);

  @override
  void dispose() {
    _shake.dispose();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldown = 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _cooldown--);
      if (_cooldown <= 0) {
        t.cancel();
        setState(() {
          _wrong = 0;
          _error = null;
        });
      }
    });
  }

  /// Forgot PIN: answer the security question, then set a
  /// new PIN and unlock.
  Future<void> _forgotPin() async {
    final store = widget.store;
    final ink = InkTone.of(context);
    if (!store.hasSecurityQuestion) {
      setState(() => _error =
          'No security question set — set one in Settings after unlocking.');
      return;
    }
    final answer = TextEditingController();
    final newPin = TextEditingController();
    final confirm = TextEditingController();
    var stage = 0; // 0 = answer, 1 = new PIN
    String? dialogError;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(stage == 0 ? 'Forgot PIN?' : 'Set a new PIN'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (stage == 0) ...[
                Text(store.securityQuestion,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: DTSpacing.sm),
                TextField(
                  controller: answer,
                  autofocus: true,
                  decoration: const InputDecoration(hintText: 'Your answer'),
                ),
              ] else ...[
                Text('New 4-digit PIN',
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: DTSpacing.sm),
                TextField(
                  controller: newPin,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  autofocus: true,
                  decoration: const InputDecoration(hintText: '••••'),
                ),
                const SizedBox(height: DTSpacing.xl),
                Text('Confirm PIN',
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: DTSpacing.sm),
                TextField(
                  controller: confirm,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  decoration: const InputDecoration(hintText: '••••'),
                ),
              ],
              if (dialogError != null) ...[
                const SizedBox(height: DTSpacing.md),
                Text(dialogError!,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: ink.danger)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('Cancel', style: TextStyle(color: ink.textMuted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: ink.lime,
                foregroundColor: ink.onLime,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(DTRadius.pill)),
              ),
              onPressed: () {
                if (stage == 0) {
                  if (store.verifySecurityAnswer(answer.text)) {
                    setLocal(() {
                      stage = 1;
                      dialogError = null;
                    });
                  } else {
                    setLocal(() => dialogError =
                        'Wrong answer — check spelling and try again.');
                  }
                } else if (newPin.text.length != 4 ||
                    int.tryParse(newPin.text) == null) {
                  setLocal(() => dialogError = 'PIN must be 4 digits.');
                } else if (newPin.text != confirm.text) {
                  setLocal(() => dialogError = 'PINs do not match.');
                } else {
                  Navigator.of(context).pop(true);
                }
              },
              child: Text(stage == 0 ? 'Check answer' : 'Save new PIN'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await store.setPin(newPin.text);
      if (mounted) widget.onUnlocked();
    }
  }

  void _digit(String d) {
    if (_cooldown > 0) return;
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
        _wrong++;
        setState(() {
          _pin = '';
          _error = _wrong >= 5
              ? 'Too many wrong tries — wait 30 seconds.'
              : 'Wrong PIN — ${5 - _wrong} tries left.';
        });
        if (_wrong >= 5) _startCooldown();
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
              const Spacer(),
              ScaleIn(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: ShapeDecoration(
                    color: ink.forest,
                    shape: const AngledBoxShape(radius: 20),
                  ),
                  child: AppIcon(Icons.lock_outline, size: 36, color: ink.lime),
                ),
              ),
              const SizedBox(height: K.s20),
              Text('Khoroch locked', style: theme.textTheme.headlineLarge),
              const SizedBox(height: DTSpacing.xs),
              Text(
                  _cooldown > 0
                      ? 'Locked for $_cooldown seconds — too many wrong tries.'
                      : 'Enter PIN to unlock',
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
              PressScale(
                key: const ValueKey('forgot-pin'),
                onTap: _forgotPin,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: K.s16, vertical: K.s8),
                  child: Text('Forgot PIN?',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(color: ink.lime)),
                ),
              ),
              const SizedBox(height: K.s8),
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
          decoration: ShapeDecoration(
            color: ink.surface,
            shape: const AngledBoxShape(radius: 20),
            shadows: DTElevation.card,
          ),
          alignment: Alignment.center,
          child: Text(d,
              style: theme.textTheme.headlineMedium
                  ?.copyWith(color: _cooldown > 0 ? ink.textMuted : null)),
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
