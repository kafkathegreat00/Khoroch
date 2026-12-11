// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';
import '../widgets/salu_icons.dart';

/// First-open landing: cinematic, typography-led, swipeable.
/// Dark espresso canvas, vanilla-cream type, emerald punctuation.
class OnboardingPage extends StatefulWidget {
  final Store store;
  const OnboardingPage({super.key, required this.store});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  late final TextEditingController _name;
  double _page = 0;

  static const _bg = Color(0xFF171310);
  static const _paper = Color(0xFFFBF3E0); // vanilla cream
  static const _muted = Color(0xFFC9B3A8);
  static const _emerald = Color(0xFF4CC39A); // emerald, lifted

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.store.userName);
    _controller.addListener(() {
      if (_controller.hasClients && mounted) {
        setState(() => _page = _controller.page ?? 0);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    HapticFeedback.mediumImpact();
    await widget.store.completeOnboarding(_name.text);
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_page >= 3) {
      _finish();
    } else {
      _controller.nextPage(duration: K.slow, curve: K.ease);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pages =
        <({String kicker, String title, String body, SaluIconKind icon})>[
      (
        kicker: 'KHOROCH',
        title: 'Type\nBangla.',
        body:
            '“Ajke 120 taka rickshaw” — type it, AI logs, categorises and titles it cleanly in English.',
        icon: SaluIconKind.edit,
      ),
      (
        kicker: 'AI THAT ACTS',
        title: 'Just\ncommand it.',
        body:
            '“Last khoroch delete koro.” “Budget 8000 kore dao.” It understands and does it.',
        icon: SaluIconKind.spark,
      ),
      (
        kicker: 'DEBTS + INSIGHTS',
        title: 'Every taka,\naccounted.',
        body:
            'Who owes whom, where the month went, what is safe to spend today.',
        icon: SaluIconKind.insights,
      ),
      (
        kicker: 'ONE LAST THING',
        title: 'What should\nI call you?',
        body: '',
        icon: SaluIconKind.person,
      ),
    ];

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(K.s24, K.s16, K.s24, 0),
              child: Row(
                children: [
                  InkDotsArrival(
                    colors: [for (final c in builtinCategories.take(7)) c.ink],
                  ),
                  const Spacer(),
                  PressScale(
                    onTap: _finish,
                    child: const SizedBox(
                      height: 48,
                      child: Center(
                        child: Text('Skip',
                            style: TextStyle(
                                color: _muted, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                itemBuilder: (context, i) {
                  final p = pages[i];
                  final delta = (_page - i).clamp(-1.0, 1.0).toDouble();
                  return Transform.translate(
                    offset: Offset(delta * 42, 0),
                    child: Opacity(
                      opacity: (1 - delta.abs() * 0.55).clamp(0.0, 1.0),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                            K.s24, K.s48, K.s24, K.s24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SaluIcon(p.icon, color: _emerald, size: 34),
                            const SizedBox(height: K.s24),
                            Text(p.kicker,
                                style: theme.textTheme.labelSmall?.copyWith(
                                    color: _muted, letterSpacing: 2.2)),
                            const SizedBox(height: K.s16),
                            for (final line in p.title.split('\n'))
                              RevealText(
                                text: line,
                                style: theme.textTheme.displayLarge!.copyWith(
                                  color: _paper,
                                  fontSize: 58,
                                  height: 1.04,
                                ),
                              ),
                            const SizedBox(height: K.s24),
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: const Duration(milliseconds: 800),
                              curve: K.ease,
                              builder: (context, t, _) => Container(
                                width: 120 * t,
                                height: 2,
                                color: _emerald,
                              ),
                            ),
                            const SizedBox(height: K.s24),
                            if (p.body.isNotEmpty)
                              Text(p.body,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                      color: _muted,
                                      fontSize: 17,
                                      height: 1.55))
                            else
                              TextField(
                                controller: _name,
                                textCapitalization: TextCapitalization.words,
                                style: theme.textTheme.headlineMedium
                                    ?.copyWith(color: _paper, fontSize: 30),
                                cursorColor: _emerald,
                                decoration: const InputDecoration(
                                  hintText: 'Salman',
                                  hintStyle: TextStyle(color: _muted),
                                  filled: false,
                                  border: UnderlineInputBorder(
                                      borderSide: BorderSide(color: _muted)),
                                  enabledBorder: UnderlineInputBorder(
                                      borderSide: BorderSide(color: _muted)),
                                  focusedBorder: UnderlineInputBorder(
                                      borderSide: BorderSide(
                                          color: _emerald, width: 2)),
                                  contentPadding:
                                      EdgeInsets.symmetric(vertical: K.s12),
                                ),
                                onSubmitted: (_) => _finish(),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(K.s24, 0, K.s24, K.s24),
              child: Column(
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < pages.length; i++) ...[
                        AnimatedContainer(
                          duration: K.med,
                          curve: K.spring,
                          width: _page.round() == i ? 34 : 10,
                          height: 4,
                          decoration: BoxDecoration(
                            color: _page.round() == i ? _emerald : _muted,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(width: K.s8),
                      ],
                    ],
                  ),
                  const SizedBox(height: K.s24),
                  PressScale(
                    onTap: _next,
                    child: Container(
                      height: 60,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _paper,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_page >= 3 ? 'Get started' : 'Next',
                              style: const TextStyle(
                                  color: _bg,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(width: K.s8),
                          SaluIcon(SaluIconKind.forward, color: _bg, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: K.s16),
                  const Text('by Salman Groovin',
                      style: TextStyle(color: _muted, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
