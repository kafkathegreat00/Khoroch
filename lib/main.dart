// ignore_for_file: type=lint, deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pages/home_page.dart';
import 'pages/lock_page.dart';
import 'pages/onboarding_page.dart';
import 'services/l10n.dart';
import 'services/store.dart';
import 'theme/tokens.dart';
import 'widgets/motion.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BakshoApp());
}

class BakshoApp extends StatefulWidget {
  const BakshoApp({super.key});

  @override
  State<BakshoApp> createState() => _BakshoAppState();
}

class _BakshoAppState extends State<BakshoApp> {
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
        title: 'Baksho',
        debugShowCheckedModeBanner: false,
        theme: khorochTheme(Brightness.light),
        darkTheme: khorochTheme(Brightness.dark),
        themeMode: _store.themeMode,
        locale: _store.language == AppLanguage.bangla
            ? const Locale('bn')
            : const Locale('en'),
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

/// Splash: orange canvas, stacked BAK/SHO wordmark. One beat, then app.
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
    return AnimatedSwitcher(
      duration: DTMotion.opening,
      switchInCurve: DTMotion.pageCurve,
      switchOutCurve: K.exit,
      child: _done && widget.store.loaded
          ? (widget.store.pinSet && !_unlocked
              ? LockPage(
                  key: ValueKey('lock-${widget.store.language.name}'),
                  store: widget.store,
                  onUnlocked: () => setState(() => _unlocked = true),
                )
              : (widget.store.onboarded
                  ? HomePage(
                      key: ValueKey('home-${widget.store.language.name}'),
                      store: widget.store)
                  : OnboardingPage(
                      key: ValueKey(
                          'onboarding-${widget.store.language.name}'),
                      store: widget.store)))
          : Scaffold(
              key: const ValueKey('splash'),
              // v10.3.3 (Salman): orange opening, clean stacked
              // BAK/SHO wordmark only — no credit, no tagline.
              backgroundColor: ink.lime,
              body: Center(
                child: FadeUp(
                  child: Text(
                    'BAK\nSHO',
                    key: const ValueKey('splash-wordmark'),
                    textAlign: TextAlign.center,
                    style: DTTypography.wordmark(ink.onLime, size: 88)
                        .copyWith(height: 0.95),
                  ),
                ),
              ),
            ),
    );
  }
}
