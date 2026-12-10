// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/groq.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';

/// Settings — dedicated full page, English UI.
class SettingsPage extends StatefulWidget {
  final Store store;
  const SettingsPage({super.key, required this.store});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _key;
  late final TextEditingController _budget;
  bool _obscure = true;
  bool _testing = false;
  String? _keyStatus;
  bool _keyOk = false;

  @override
  void initState() {
    super.initState();
    _key = TextEditingController(text: widget.store.groqApiKey);
    _budget = TextEditingController(
      text: widget.store.monthlyBudget > 0
          ? widget.store.monthlyBudget.round().toString()
          : '',
    );
  }

  @override
  void dispose() {
    _key.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _saveKey() async {
    await widget.store.setGroqKey(_key.text);
    if (!mounted) return;
    setState(() {
      _keyOk = true;
      _keyStatus = 'Key saved on this phone only.';
    });
  }

  Future<void> _testKey() async {
    setState(() {
      _testing = true;
      _keyStatus = null;
    });
    final error = await GroqService(_key.text).testKey();
    if (!mounted) return;
    setState(() {
      _testing = false;
      _keyOk = error == null;
      _keyStatus = error ??
          'Groq is connected. Bangla voice will be understood properly.';
    });
    if (error == null) {
      await widget.store.setGroqKey(_key.text);
      HapticFeedback.mediumImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        return CustomScrollView(
          physics: const ClampingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(K.s24, K.s24, K.s24, K.s48),
              sliver: SliverList.list(children: [
                StaggerIn(
                  index: 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('PREFERENCES',
                          style: theme.textTheme.labelSmall),
                      const SizedBox(height: K.s4),
                      RevealText(
                        text: 'Settings.',
                        style: theme.textTheme.displayLarge!,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: K.s32),
                StaggerIn(
                  index: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.auto_awesome_outlined,
                              size: 22, color: ink.primary),
                          const SizedBox(width: K.s8),
                          Text('Groq AI key',
                              style: theme.textTheme.headlineMedium),
                        ],
                      ),
                      const SizedBox(height: K.s8),
                      Text(
                        'With a key, AI Voice understands corrections, '
                        'debts and new categories. Without one, the '
                        'offline parser still logs your expenses. '
                        'Get a free key at console.groq.com — it stays '
                        'on this phone, never in the app code.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: K.s24),
                      TextField(
                        controller: _key,
                        obscureText: _obscure,
                        autocorrect: false,
                        enableSuggestions: false,
                        style: theme.textTheme.bodyMedium,
                        decoration: InputDecoration(
                          hintText: 'gsk_…',
                          suffixIcon: PressScale(
                            onTap: () =>
                                setState(() => _obscure = !_obscure),
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: AnimatedSwitcher(
                                duration: K.fast,
                                transitionBuilder: (child, anim) =>
                                    ScaleTransition(
                                        scale: anim, child: child),
                                child: Icon(
                                  _obscure
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  key: ValueKey(_obscure),
                                  color: ink.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: K.s16),
                      Row(
                        children: [
                          Expanded(
                            child: PressScale(
                              onTap: _saveKey,
                              child: Container(
                                height: 52,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: ink.surface,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text('Save',
                                    style: theme.textTheme.titleMedium),
                              ),
                            ),
                          ),
                          const SizedBox(width: K.s12),
                          Expanded(
                            child: PressScale(
                              onTap: _testing ? null : _testKey,
                              child: Container(
                                height: 52,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: ink.primary,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: AnimatedSwitcher(
                                  duration: K.fast,
                                  child: _testing
                                      ? SizedBox(
                                          key: const ValueKey('testing'),
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.4,
                                            color: ink.onPrimary,
                                          ),
                                        )
                                      : Text(
                                          'Test key',
                                          key: const ValueKey('label'),
                                          style: TextStyle(
                                            color: ink.onPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      AnimatedSize(
                        duration: K.med,
                        curve: K.ease,
                        child: _keyStatus == null
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.only(top: K.s16),
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      _keyOk
                                          ? Icons.check_circle_rounded
                                          : Icons.error_outline_rounded,
                                      size: 19,
                                      color:
                                          _keyOk ? ink.success : ink.danger,
                                    ),
                                    const SizedBox(width: K.s8),
                                    Expanded(
                                      child: Text(
                                        _keyStatus!,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: _keyOk
                                              ? ink.success
                                              : ink.danger,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                      const SizedBox(height: K.s12),
                      Text(
                        'Model: ${GroqService.primaryModel} '
                        '(falls back to ${GroqService.fallbackModel})',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: K.s48),
                StaggerIn(
                  index: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Monthly budget',
                          style: theme.textTheme.headlineMedium),
                      const SizedBox(height: K.s8),
                      Text(
                        'Set a budget and Home shows what is left and '
                        'what is safe to spend each day. Leave empty '
                        'to hide it.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: K.s16),
                      TextField(
                        controller: _budget,
                        keyboardType: TextInputType.number,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontSize: 17),
                        decoration: const InputDecoration(
                          hintText: 'e.g. 8000',
                          prefixText: '৳ ',
                        ),
                        onSubmitted: (v) async {
                          await widget.store
                              .setBudget(double.tryParse(v.trim()) ?? 0);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Budget saved')),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: K.s48),
                StaggerIn(
                  index: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Appearance',
                          style: theme.textTheme.headlineMedium),
                      const SizedBox(height: K.s16),
                      Segmented<ThemeMode>(
                        options: const [
                          (value: ThemeMode.system, label: 'System'),
                          (value: ThemeMode.light, label: 'Light'),
                          (value: ThemeMode.dark, label: 'Dark'),
                        ],
                        selected: widget.store.themeMode,
                        onChanged: (mode) =>
                            widget.store.setThemeMode(mode),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: K.s48),
                StaggerIn(
                  index: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your data',
                          style: theme.textTheme.headlineMedium),
                      const SizedBox(height: K.s8),
                      Text(
                        'Everything is stored on this phone. '
                        'No account, no bank login, works offline.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: K.s16),
                      PressScale(
                        onTap: () async {
                          await Clipboard.setData(ClipboardData(
                              text: widget.store.exportCsv()));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'CSV copied — paste it anywhere to save'),
                            ),
                          );
                        },
                        child: Container(
                          height: 52,
                          decoration: BoxDecoration(
                            color: ink.surface,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.ios_share_rounded,
                                  color: ink.primary, size: 20),
                              const SizedBox(width: K.s8),
                              Text('Export as CSV',
                                  style: theme.textTheme.titleMedium),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: K.s48),
                Text(
                  'Khoroch v2 — speak Bangla, see it in English. '
                  'Part of the Salman universe.',
                  style: theme.textTheme.bodySmall,
                ),
              ]),
            ),
          ],
        );
      },
    );
  }
}
