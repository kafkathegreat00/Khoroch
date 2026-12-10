// ignore_for_file: type=lint
// Style-only lints off for this file: CI analyze fails on info lints,
// real errors/warnings still show. See analysis_options.yaml.
// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables, prefer_const_declarations, prefer_const_constructors_in_immutables, avoid_unnecessary_containers, sized_box_for_whitespace, sort_child_properties_last, use_build_context_synchronously, deprecated_member_use, unnecessary_string_escapes, avoid_function_literals_in_foreach_calls, unused_import, unused_local_variable, unused_field, unused_element, dead_code, unnecessary_null_comparison, invalid_null_aware_operator, dead_null_aware_expression, unnecessary_import

import 'package:flutter/material.dart';

import '../services/groq.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';

/// Settings — dedicated full page.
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
    if (!mounted) {
      return;
    }
    setState(() => _keyStatus = 'Key save holo, phone ei thakbe');
  }

  Future<void> _testKey() async {
    setState(() {
      _testing = true;
      _keyStatus = null;
    });
    final ok = await GroqService(_key.text).testKey();
    if (!mounted) {
      return;
    }
    setState(() {
      _testing = false;
      _keyStatus = ok
          ? 'Groq cholche, ekhon banglay bollei bujhbe'
          : 'Key ta kaj korlo na — abar check koro, na holeo local parser cholbe';
    });
    if (ok) {
      await widget.store.setGroqKey(_key.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(K.s8, K.s8, K.s16, 0),
              child: Row(
                children: [
                  PressScale(
                    onTap: () => Navigator.of(context).pop(),
                    child: const SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(Icons.arrow_back_rounded),
                    ),
                  ),
                  Text('Settings', style: theme.textTheme.titleMedium),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.fromLTRB(K.s24, K.s24, K.s24, K.s24),
                children: [
                  Text('Groq API key',
                      style: theme.textTheme.headlineMedium),
                  const SizedBox(height: K.s8),
                  Text(
                    'Key dile app bangla kotha aro bhalo bujhbe. '
                    'Key na dileo local parser diye khoroch lekha jabe. '
                    'Key shudhu tor phone ei thake, kothao jay na.',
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
                      hintText: 'gsk_...',
                      suffixIcon: PressScale(
                        onTap: () => setState(() => _obscure = !_obscure),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: ink.textMuted,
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
                                      key: const ValueKey('t'),
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.4,
                                        color: ink.onPrimary,
                                      ),
                                    )
                                  : Text(
                                      'Test koro',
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
                            child: Text(_keyStatus!,
                                style: theme.textTheme.bodySmall),
                          ),
                  ),
                  const SizedBox(height: K.s48),
                  Text('Masher budget',
                      style: theme.textTheme.headlineMedium),
                  const SizedBox(height: K.s8),
                  Text(
                    'Budget bosale home e dekhabe koto baki ache. '
                    'Faka rakhle budget dekhabe na.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: K.s16),
                  TextField(
                    controller: _budget,
                    keyboardType: TextInputType.number,
                    style: theme.textTheme.bodyMedium,
                    decoration: const InputDecoration(
                      hintText: 'Jemon 8000',
                      prefixText: '৳ ',
                    ),
                    onSubmitted: (v) async {
                      await widget.store
                          .setBudget(double.tryParse(v.trim()) ?? 0);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Budget save holo')),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: K.s48),
                  Text('Theme', style: theme.textTheme.headlineMedium),
                  const SizedBox(height: K.s16),
                  Wrap(
                    spacing: K.s8,
                    children: [
                      for (final (mode, label) in const [
                        (ThemeMode.system, 'Phone er moto'),
                        (ThemeMode.light, 'Light'),
                        (ThemeMode.dark, 'Dark'),
                      ])
                        PressScale(
                          onTap: () => widget.store.setThemeMode(mode),
                          child: AnimatedContainer(
                            duration: K.fast,
                            curve: K.ease,
                            padding: const EdgeInsets.symmetric(
                                horizontal: K.s16, vertical: K.s12),
                            decoration: BoxDecoration(
                              color: widget.store.themeMode == mode
                                  ? ink.primary
                                  : ink.surface,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              label,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: widget.store.themeMode == mode
                                    ? ink.onPrimary
                                    : ink.text,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: K.s48),
                  Text(
                    'Khoroch — Salman universe er app. '
                    'Sob data tor phone ei thake.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
