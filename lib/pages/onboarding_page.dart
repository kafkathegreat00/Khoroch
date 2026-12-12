// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';

import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/motion.dart';

/// First-open landing — value before data, three pages, Skip
/// always visible, name asked last with a Salman default.
class OnboardingPage extends StatefulWidget {
  final Store store;
  const OnboardingPage({super.key, required this.store});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  final _name = TextEditingController(text: 'Salman');
  final _limit = TextEditingController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    _name.dispose();
    _limit.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final limit = double.tryParse(_limit.text.replaceAll(',', '')) ?? 0;
    if (limit > 0) await widget.store.setBudget(limit);
    await widget.store.completeOnboarding(_name.text);
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final pages = <({IconData icon, String title, String body})>[
      (
        icon: Icons.auto_awesome,
        title: 'Type it in\nBangla.',
        body: '"cha 50, rickshaw 80, shirt 599" — messy, mixed, '
            'self-corrected. Khoroch splits it, titles it, dates it.',
      ),
      (
        icon: Icons.people_outline,
        title: 'Debts,\nwithout the\ndrama.',
        body: 'Who borrowed, who you owe, settle in one tap. '
            'Type "Rahim 500 taka dhar nilo" and it is recorded.',
      ),
      (
        icon: Icons.bar_chart_outlined,
        title: 'One number\ntells the\ntruth.',
        body: 'Left to spend, safe per day, where it went — '
            'no chart wall, just the answer.',
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(K.margin, K.s16, K.margin, 0),
              child: Row(
                children: [
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(
                          text: 'Khoroch',
                          style: theme.textTheme.headlineLarge),
                      TextSpan(
                        text: '.',
                        style: theme.textTheme.headlineLarge
                            ?.copyWith(color: ink.lime),
                      ),
                    ]),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _finish,
                    child: Text('Skip', style: TextStyle(color: ink.textMuted)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length + 1,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) {
                  if (i == pages.length) return _namePage(context);
                  final p = pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: K.margin),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Spacer(flex: 2),
                        // Shape-morph brand blob: radius breathes per page.
                        AnimatedContainer(
                          duration: K.slow,
                          curve: K.spring,
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: ink.lime,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(28 + i * 14.0),
                              topRight: const Radius.circular(48),
                              bottomLeft: const Radius.circular(48),
                              bottomRight: Radius.circular(56 - i * 14.0),
                            ),
                          ),
                          child: AppIcon(p.icon,
                              size: DTIcon.touch, color: ink.onLime),
                        ),
                        const SizedBox(height: K.s32),
                        Text(p.title, style: theme.textTheme.displayMedium),
                        const SizedBox(height: K.s16),
                        Text(
                          p.body,
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(color: ink.textMuted, height: 1.45),
                        ),
                        const Spacer(flex: 3),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(K.margin, 0, K.margin, K.s24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i <= pages.length; i++)
                        AnimatedContainer(
                          duration: K.med,
                          curve: K.spring,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: _page == i ? 26 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _page == i ? ink.forest : ink.surface2,
                            borderRadius: BorderRadius.circular(DTRadius.pill),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: K.s24),
                  PressScale(
                    onTap: () {
                      tapHaptic();
                      if (_page < pages.length) {
                        _controller.nextPage(duration: K.med, curve: K.spring);
                      } else {
                        _finish();
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 17),
                      decoration: BoxDecoration(
                        color: ink.lime,
                        borderRadius: BorderRadius.circular(DTRadius.pill),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _page < pages.length ? 'Next' : 'Start using Khoroch',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(color: ink.onLime),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _namePage(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: K.margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(flex: 2),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: ink.forest,
              borderRadius: BorderRadius.circular(DTRadius.xl),
            ),
            child: AppIcon(Icons.waving_hand_outlined,
                size: DTIcon.touch, color: ink.lime),
          ),
          const SizedBox(height: K.s32),
          Text('What should\nwe call you?',
              style: theme.textTheme.displayMedium),
          const SizedBox(height: K.s24),
          Text('Name', style: theme.textTheme.labelLarge),
          const SizedBox(height: DTSpacing.sm),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Salman'),
          ),
          const SizedBox(height: DTSpacing.xs),
          Text('Only for the greeting. Change it anytime in Settings.',
              style: theme.textTheme.bodySmall),
          const SizedBox(height: DTSpacing.xl),
          Text('Monthly income / limit (৳, optional)',
              style: theme.textTheme.labelLarge),
          const SizedBox(height: DTSpacing.sm),
          TextField(
            controller: _limit,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: 'e.g. 15000'),
          ),
          const SizedBox(height: DTSpacing.xs),
          Text('Wallets: Cash, bKash, Nagad and more are ready in the app.',
              style: theme.textTheme.bodySmall),
          const Spacer(flex: 3),
          Text('Khoroch · by Naimur Rahman',
              style: theme.textTheme.labelMedium),
          const SizedBox(height: K.s16),
        ],
      ),
    );
  }
}
