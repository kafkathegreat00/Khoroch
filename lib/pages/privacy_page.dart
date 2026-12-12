// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';

import '../services/l10n.dart';
import '../theme/tokens.dart';
import '../widgets/kit.dart';
import '../widgets/motion.dart';

/// Privacy Policy (v10.3.4, Salman asked where it is):
/// dedicated page from Settings, English + professional
/// Bangla. Baksho is local-first — no account, no tracking.
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  static const _sections = <(String, String)>[
    (
      'Your data stays on your phone',
      'Expenses, debts, budget, categories and settings are stored only on this device. Baksho has no account and no server, so your money data is never uploaded to us. Deleting the app deletes its data from the phone.',
    ),
    (
      'AI features and your Groq key',
      'If you add a Groq API key, the text you type for the AI is sent to Groq only to organise it into entries and suggestions. Your key is stored only on this phone and is never shared with us. Without a key, Baksho uses its offline parser and sends nothing.',
    ),
    (
      'No tracking',
      'Baksho has no ads, no analytics and no tracking, and your data is never sold or shared for marketing.',
    ),
    (
      'Photos and widget',
      'A profile photo is read only when you choose one, and it stays on this phone. The launcher widget only shows your totals on your own home screen.',
    ),
    (
      'Contact',
      'Questions about privacy? Message the creator on Facebook.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Privacy Policy'.tr)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            K.margin, K.s8, K.margin, DTSpacing.floatingClearance),
        children: [
          FadeUp(
            child: Container(
              padding: const EdgeInsets.all(K.s20),
              decoration: BoxDecoration(
                color: ink.surface,
                borderRadius: BorderRadius.circular(DTRadius.xl),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < _sections.length; i++) ...[
                    if (i > 0) const SizedBox(height: DTSpacing.xl),
                    Text(_sections[i].$1.tr, style: theme.textTheme.titleLarge),
                    const SizedBox(height: DTSpacing.sm),
                    Text(_sections[i].$2.tr,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: ink.textMuted)),
                  ],
                  const SizedBox(height: DTSpacing.xl),
                  PressScale(
                    key: const ValueKey('privacy-contact'),
                    onTap: () => openExternalUrl(context, creatorFacebookUrl),
                    child: Container(
                      width: double.infinity,
                      padding:
                          const EdgeInsets.symmetric(vertical: DTSpacing.lg),
                      decoration: BoxDecoration(
                        color: ink.lime,
                        borderRadius: DTShape.button,
                      ),
                      alignment: Alignment.center,
                      child: Text('Contact on Facebook'.tr,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(color: ink.onLime)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
