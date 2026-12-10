// ignore_for_file: type=lint, deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/expense.dart';
import 'pages/home_page.dart';
import 'pages/onboarding_page.dart';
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
            final ink = InkTone.of(context);
            final dark = Theme.of(context).brightness == Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: (dark
                      ? SystemUiOverlayStyle.light
                      : SystemUiOverlayStyle.dark)
                  .copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: ink.bg,
                systemNavigationBarIconBrightness:
                    dark ? Brightness.light : Brightness.dark,
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: _SplashGate(store: _store),
        );
      },
    );
  }
}

/// Editorial splash: the word rises letter by letter on porcelain,
/// a marigold full stop lands after it, a hairline draws itself,
/// then the tagline — one italic word, nothing else competing.
/// Then the app crossfades in. Never a blank flash.
class _SplashGate extends StatefulWidget {
  final Store store;
  const _SplashGate({required this.store});

  @override
  State<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<_SplashGate> {
  bool _done = false;
  bool _timerSet = false;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timerSet) return;
    _timerSet = true;
    final reduce = MediaQuery.disableAnimationsOf(context);
    _timer = Timer(
      Duration(milliseconds: reduce ? 450 : 1500),
      () {
        if (mounted) setState(() => _done = true);
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final display = theme.textTheme.displayLarge!.copyWith(fontSize: 72);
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
      child: _done && widget.store.loaded
          ? (widget.store.onboarded
              ? HomePage(key: const ValueKey('home'), store: widget.store)
              : OnboardingPage(
                  key: const ValueKey('onboarding'), store: widget.store))
          : Scaffold(
              key: const ValueKey('splash'),
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: K.s24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Spacer(flex: 5),
                      InkDotsArrival(
                        colors: [
                          for (final c in builtinCategories.take(7)) c.ink,
                        ],
                      ),
                      const SizedBox(height: K.s24),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          RevealText(text: 'Khoroch', style: display),
                          const SizedBox(width: 5),
                          // The marigold full stop — the one loud
                          // mark on the whole screen.
                          Padding(
                            padding: const EdgeInsets.only(bottom: 13),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: const Duration(milliseconds: 900),
                              curve: Curves.linear,
                              builder: (context, t, child) {
                                final pop = K.spring.transform(
                                  ((t - 0.55) / 0.45)
                                      .clamp(0.0, 1.0)
                                      .toDouble(),
                                );
                                return Transform.scale(
                                  scale: pop,
                                  child: Container(
                                    width: 13,
                                    height: 13,
                                    decoration: BoxDecoration(
                                      color: ink.accent,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: K.s24),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 1000),
                        curve: Curves.linear,
                        builder: (context, t, child) {
                          final line = K.ease.transform(
                            ((t - 0.35) / 0.65).clamp(0.0, 1.0).toDouble(),
                          );
                          return Container(
                            width: 168 * line,
                            height: 1.5,
                            color: ink.text.withValues(alpha: 0.85),
                          );
                        },
                      ),
                      const SizedBox(height: K.s16),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 650),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text: 'Speak Bangla. See it ',
                              ),
                              TextSpan(
                                text: 'clearly',
                                style: theme.textTheme.headlineSmall
                                    ?.copyWith(
                                  fontSize: 19,
                                  fontStyle: FontStyle.italic,
                                  color: ink.accent,
                                ),
                              ),
                              const TextSpan(text: '.'),
                            ],
                          ),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: ink.textMuted,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      const Spacer(flex: 6),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 900),
                        child: Text(
                          'Expenses and debts, in your own words.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(height: K.s32),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
