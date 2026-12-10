// ignore_for_file: type=lint
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pages/home_page.dart';
import 'services/store.dart';
import 'theme/tokens.dart';
import 'widgets/motion.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KhorochApp());
}

class KhorochApp extends StatefulWidget {
  const KhorochApp({super.key});

  @override
  State<KhorochApp> createState() => _KhorochAppState();
}

class _KhorochAppState extends State<KhorochApp> {
  final Store _store = Store();

  @override
  void initState() {
    super.initState();
    _store.load();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        return MaterialApp(
          title: 'Khoroch',
          debugShowCheckedModeBanner: false,
          theme: khorochTheme(Brightness.light),
          darkTheme: khorochTheme(Brightness.dark),
          themeMode: _store.themeMode,
          builder: (context, child) {
            final dark = Theme.of(context).brightness == Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: dark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: _SplashGate(store: _store),
        );
      },
    );
  }
}

/// Animated splash: the word rises letter by letter, a line grows
/// under it, then the app crossfades in. Never a blank flash.
class _SplashGate extends StatefulWidget {
  final Store store;
  const _SplashGate({required this.store});

  @override
  State<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<_SplashGate> {
  bool _done = false;

  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 1350), () {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedSwitcher(
      duration: K.slow,
      switchInCurve: K.ease,
      switchOutCurve: K.ease,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.985, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: _done
          ? HomePage(key: const ValueKey('home'), store: widget.store)
          : Scaffold(
              key: const ValueKey('splash'),
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RevealText(
                      text: 'Khoroch.',
                      style: theme.textTheme.displayLarge!
                          .copyWith(fontSize: 64),
                    ),
                    const SizedBox(height: K.s16),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: K.slower,
                      curve: K.ease,
                      builder: (context, t, child) => Container(
                        width: 148 * t,
                        height: 4,
                        decoration: BoxDecoration(
                          color: ink.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: K.s16),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: K.slower,
                      curve: K.ease,
                      builder: (context, t, child) => Opacity(
                        opacity: t,
                        child: Text(
                          'Speak Bangla. See it clearly.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
