// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/motion.dart';

/// First-open landing: standard iOS onboarding. Three plain
/// pages — one thin icon in a grey circle, one 28pt title, one
/// short line — dots, a labelled Next button, Skip top-right.
/// Last page asks the name. No art, no posters, no big serif.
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

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.store.userName);
    _controller.addListener(() {
      if (mounted) setState(() => _page = _controller.page ?? 0);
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
    await widget.store.completeOnboarding(_name.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final pages = const <Widget>[
      _OnboardPage(
        icon: CupertinoIcons.sparkles,
        title: 'Type in Bangla',
        body:
            'Messy, half-finished, ancholik — type it the way you say it. The AI understands.',
      ),
      _OnboardPage(
        icon: CupertinoIcons.doc_text,
        title: 'See it clearly',
        body:
            'One long story becomes separate entries — title, category, date, amount. All done for you.',
      ),
      _OnboardPage(
        icon: CupertinoIcons.person_2,
        title: 'Who owes whom',
        body: 'Lend, borrow, settle — every taka accounted for, in one place.',
      ),
    ];
    final last = _page.round() >= 2;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                child: Text(
                  'Skip',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: ink.textMuted,
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                children: pages,
              ),
            ),
            // Dots.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  AnimatedContainer(
                    duration: K.fast,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: (_page.round() == i) ? 22 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: _page.round() == i ? ink.primary : ink.surface2,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: K.s24),
            if (last) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: K.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WHAT SHOULD I CALL YOU?',
                      style: theme.textTheme.labelMedium?.copyWith(
                        letterSpacing: 2,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: K.s8),
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        hintText: 'Salman',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: K.s16),
              BottomPill(
                label: 'Begin',
                onPressed: _finish,
              ),
            ] else
              BottomPill(
                label: 'Next',
                onPressed: () {
                  HapticFeedback.selectionClick();
                  _controller.nextPage(
                    duration: K.med,
                    curve: K.ease,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _OnboardPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const _OnboardPage({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: K.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: ink.surface2,
              shape: BoxShape.circle,
            ),
            child: AppIcon(icon, size: 32),
          ),
          const SizedBox(height: K.s24),
          Text(
            title,
            style: theme.textTheme.displayMedium,
          ),
          const SizedBox(height: K.s16),
          Text(
            body,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: ink.textMuted,
              height: 1.5,
            ),
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}
