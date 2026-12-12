// ignore_for_file: type=lint, deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pages/home_page.dart';
import 'pages/lock_page.dart';
import 'pages/onboarding_page.dart';
import 'services/store.dart';
import 'theme/tokens.dart';
import 'widgets/app_icons.dart';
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
      builder: (context, _) => MaterialApp(
        title: 'Khoroch',
        debugShowCheckedModeBanner: false,
        theme: khorochTheme(Brightness.light),
        darkTheme: khorochTheme(Brightness.dark),
        themeMode: _store.themeMode,
        builder: (context, child) {
          final ink = InkTone.of(context);
          final dark = Theme.of(context).brightness == Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value:
                (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
                    .copyWith(
              statusBarColor: DTColorTokens.transparent,
              systemNavigationBarColor: ink.bg,
              systemNavigationBarIconBrightness:
                  dark ? Brightness.light : Brightness.dark,
            ),
            child: Stack(
              children: [
                Positioned.fill(child: ColoredBox(color: ink.bg)),
                child ?? const SizedBox.shrink(),
              ],
            ),
          );
        },
        home: _SplashGate(store: _store),
      ),
    );
  }
}

/// Splash: espresso canvas, orange AI mark, wordmark. One beat, then app.
class _SplashGate extends StatefulWidget {
  final Store store;
  const _SplashGate({required this.store});

  @override
  State<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<_SplashGate> with WidgetsBindingObserver {
  bool _done = false;
  bool _unlocked = false;
  DateTime? _backgroundedAt;
  Timer? _timer;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // PIN behaviour (Salman v10.2.1): lock on app open; while
    // using the app it stays unlocked; going to background
    // re-locks after the chosen timeout (immediately / 1 min
    // default / 5 min).
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _backgroundedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final at = _backgroundedAt;
      _backgroundedAt = null;
      if (widget.store.pinSet && at != null && _unlocked) {
        final away = DateTime.now().difference(at);
        final limit = Duration(minutes: widget.store.lockTimeoutMinutes);
        if (widget.store.lockTimeoutMinutes == 0 || away >= limit) {
          setState(() => _unlocked = false);
        }
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer(DTMotion.splashHold, () {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedSwitcher(
      duration: DTMotion.opening,
      switchInCurve: DTMotion.pageCurve,
      switchOutCurve: K.exit,
      child: _done && widget.store.loaded
          ? (widget.store.pinSet && !_unlocked
              ? LockPage(
                  key: const ValueKey('lock'),
                  store: widget.store,
                  onUnlocked: () => setState(() => _unlocked = true),
                )
              : (widget.store.onboarded
                  ? HomePage(key: const ValueKey('home'), store: widget.store)
                  : OnboardingPage(
                      key: const ValueKey('onboarding'), store: widget.store)))
          : Scaffold(
              key: const ValueKey('splash'),
              backgroundColor: ink.forest,
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: K.margin),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Spacer(flex: 3),
                      FadeUp(
                        child: Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            color: ink.lime,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(
                                  DTRadius.xl + DTSpacing.md - DTSpacing.xxs),
                              topRight: Radius.circular(
                                  DTRadius.xl + DTSpacing.md - DTSpacing.xxs),
                              bottomLeft: Radius.circular(
                                  DTRadius.xl + DTSpacing.md - DTSpacing.xxs),
                              bottomRight: Radius.circular(DTRadius.sm),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: AiMark(size: 52, color: ink.onLime),
                        ),
                      ),
                      const SizedBox(height: K.s24),
                      FadeUp(
                        index: 1,
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(
                              text: 'Khoroch',
                              style: theme.textTheme.displayMedium
                                  ?.copyWith(color: ink.onForest),
                            ),
                            TextSpan(
                              text: '.',
                              style: theme.textTheme.displayMedium
                                  ?.copyWith(color: ink.lime),
                            ),
                          ]),
                        ),
                      ),
                      const SizedBox(height: K.s8),
                      FadeUp(
                        index: 2,
                        child: Text(
                          'Type it like you say it. Know what\'s left.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: ink.onForest.withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                      const Spacer(flex: 4),
                      Text(
                        'by Naimur Rahman',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: ink.onForest.withValues(alpha: 0.55),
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
