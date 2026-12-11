// ignore_for_file: type=lint, deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

/// Splash: standard and quiet — the wordmark, one line, then the
/// app. No art, no letter-by-letter reveal, no waiting around.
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
    _timer = Timer(
      const Duration(milliseconds: 800),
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
    return AnimatedSwitcher(
      duration: K.med,
      switchInCurve: K.ease,
      switchOutCurve: K.ease,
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
                      const Spacer(flex: 3),
                      SpringFadeIn(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'Khoroch',
                                style: theme.textTheme.displayLarge?.copyWith(
                                  fontSize: 34,
                                ),
                              ),
                              TextSpan(
                                text: '.',
                                style: theme.textTheme.displayLarge?.copyWith(
                                  fontSize: 34,
                                  color: ink.lime,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: K.s8),
                      SpringFadeIn(
                        delay: const Duration(milliseconds: 80),
                        child: Text(
                          'Type it in Bangla. See it clearly.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: ink.textMuted,
                          ),
                        ),
                      ),
                      const Spacer(flex: 4),
                      Text(
                        'Expenses and debts, in your own words.',
                        style: theme.textTheme.bodySmall,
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
