// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';

import '../services/l10n.dart';
import '../theme/tokens.dart';
import '../widgets/kit.dart';
import '../widgets/motion.dart';

/// Terms & Conditions (v10.3.4, Salman): dedicated page from
/// Settings, English + professional Bangla, plain language.
class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  static const _sections = <(String, String)>[
    (
      'Using Baksho',
      'Baksho is a personal expense and debt tracker. By using it, you agree to these terms. It is made for your own money records, not for banking or business accounting.',
    ),
    (
      'Your records, your responsibility',
      'Your data lives only on this phone. Please check entries before saving, keep your PIN and security answer safe, and export a CSV copy if you want a backup. Deleting the app deletes its data.',
    ),
    (
      'AI suggestions',
      'AI entries and suggestions can make mistakes and are not financial advice. Always review amounts, categories and dates before you save or act on them.',
    ),
    (
      'Third-party AI service',
      'If you add your own Groq API key, your use of that service is also under Groq\'s own terms. Your key stays on this phone; keep it private.',
    ),
    (
      'No warranty',
      'Baksho is provided as it is, without warranty. The creator is not liable for lost data or decisions made from the app\'s records or suggestions.',
    ),
    (
      'Changes',
      'These terms and the app may change in future updates. Continuing to use Baksho after an update means you accept the updated terms.',
    ),
    (
      'Contact',
      'Questions about these terms? Message the creator on Facebook.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Terms & Conditions'.tr)),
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
                    key: const ValueKey('terms-contact'),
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
