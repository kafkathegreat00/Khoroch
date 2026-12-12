// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/groq.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/kit.dart';
import '../widgets/motion.dart';
import 'categories_page.dart';

/// Settings — calm standard register (hero screens expressive,
/// settings calm). Name, budget, theme, AI key, categories,
/// export, replay landing, credit.
class SettingsPage extends StatefulWidget {
  final Store store;
  const SettingsPage({super.key, required this.store});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final _name = TextEditingController(text: widget.store.userName);
  late final _budget = TextEditingController(
    text: widget.store.monthlyBudget > 0
        ? '${widget.store.monthlyBudget.round()}'
        : '',
  );
  late final _key = TextEditingController(text: widget.store.groqApiKey);
  bool _testing = false;
  String? _testResult;
  bool _testOk = false;

  Store get store => widget.store;

  @override
  void dispose() {
    _name.dispose();
    _budget.dispose();
    _key.dispose();
    super.dispose();
  }

  void _snack(String message) {
    final m = ScaffoldMessenger.of(context);
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _testKey() async {
    setState(() {
      _testing = true;
      _testResult = null;
    });
    await store.setGroqKey(_key.text);
    final result = await GroqService(
      store.groqApiKey,
      preferredModel: store.groqModel.isEmpty ? null : store.groqModel,
      onModelUsed: (m) => store.setGroqModel(m),
    ).testKeyDetailed();
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testOk = result.error == null;
      _testResult = result.error ??
          'Works${result.model != null ? ' · ${result.model}' : ''}';
    });
  }

  Future<void> _pinDialog(BuildContext context) async {
    final pin = TextEditingController();
    final confirm = TextEditingController();
    final ink = InkTone.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(store.pinSet ? 'Change PIN' : 'Set PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('New 4-digit PIN',
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: DTSpacing.sm),
            TextField(
              controller: pin,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              autofocus: true,
              decoration: const InputDecoration(hintText: '••••'),
            ),
            const SizedBox(height: DTSpacing.xl),
            Text('Confirm PIN', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: DTSpacing.sm),
            TextField(
              controller: confirm,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: const InputDecoration(hintText: '••••'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel', style: TextStyle(color: ink.textMuted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ink.lime,
              foregroundColor: ink.onLime,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(DTRadius.pill)),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save PIN'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (pin.text.length != 4 || int.tryParse(pin.text) == null) {
      _snack('PIN 4 digit hote hobe');
      return;
    }
    if (pin.text != confirm.text) {
      _snack('PIN mile nai — abar try koro');
      return;
    }
    await store.setPin(pin.text);
    _snack('PIN set — next open e lock thakbe');
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            FadeUp(
              child: _card(
                context,
                children: [
                  Text('You', style: theme.textTheme.titleLarge),
                  const SizedBox(height: DTSpacing.xl),
                  Text('Name', style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    onSubmitted: (v) async {
                      await store.setUserName(v);
                      _snack('Name saved');
                    },
                    decoration: const InputDecoration(hintText: 'Salman'),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  Text('Monthly budget', style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: _budget,
                    keyboardType: TextInputType.number,
                    onSubmitted: (v) async {
                      await store.setBudget(
                          double.tryParse(v.replaceAll(',', '')) ?? 0);
                      _snack('Budget saved');
                    },
                    decoration: const InputDecoration(
                      prefixText: '৳ ',
                      hintText: 'e.g. 15000 — blank for none',
                    ),
                  ),
                  const SizedBox(height: DTSpacing.xs),
                  Text('Press done on the keyboard to save.',
                      style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            FadeUp(
              index: 1,
              child: _card(
                context,
                children: [
                  Text('Appearance', style: theme.textTheme.titleLarge),
                  const SizedBox(height: DTSpacing.xl),
                  Segmented<ThemeMode>(
                    options: const [
                      (value: ThemeMode.system, label: 'System'),
                      (value: ThemeMode.light, label: 'Light'),
                      (value: ThemeMode.dark, label: 'Dark'),
                    ],
                    selected: store.themeMode,
                    onChanged: (m) => store.setThemeMode(m),
                  ),
                ],
              ),
            ),
            FadeUp(
              index: 2,
              child: _card(
                context,
                children: [
                  Row(
                    children: [
                      AppIcon(Icons.auto_awesome, color: ink.text),
                      const SizedBox(width: K.s8),
                      Text('Khoroch AI', style: theme.textTheme.titleLarge),
                    ],
                  ),
                  const SizedBox(height: DTSpacing.sm),
                  Text(
                    'Type messy Bangla on Home and the AI organises it. '
                    'Works offline without a key; a free Groq key makes it smarter. '
                    'The key stays on this phone only.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: ink.textMuted),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  Text('Groq API key', style: theme.textTheme.labelLarge),
                  const SizedBox(height: DTSpacing.sm),
                  TextField(
                    controller: _key,
                    obscureText: true,
                    autocorrect: false,
                    decoration: const InputDecoration(hintText: 'gsk_…'),
                  ),
                  const SizedBox(height: DTSpacing.xs),
                  Text('Get one free at console.groq.com',
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: DTSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: PressScale(
                          onTap: () async {
                            await store.setGroqKey(_key.text);
                            _snack(store.groqApiKey.isEmpty
                                ? 'Key cleared — offline parser only'
                                : 'Key saved on this phone');
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: ink.forest,
                              borderRadius:
                                  BorderRadius.circular(DTRadius.pill),
                            ),
                            alignment: Alignment.center,
                            child: Text('Save key',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(color: ink.onForest)),
                          ),
                        ),
                      ),
                      const SizedBox(width: K.s12),
                      Expanded(
                        child: PressScale(
                          onTap: _testing ? null : _testKey,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: ink.lime,
                              borderRadius:
                                  BorderRadius.circular(DTRadius.pill),
                            ),
                            alignment: Alignment.center,
                            child: _testing
                                ? const ThinkingDots()
                                : Text('Test key',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(color: ink.onLime)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_testResult != null) ...[
                    const SizedBox(height: DTSpacing.md),
                    Row(
                      children: [
                        AppIcon(
                          _testOk
                              ? Icons.check_circle_outline
                              : Icons.error_outline,
                          size: 19,
                          color: _testOk ? ink.success : ink.danger,
                        ),
                        const SizedBox(width: K.s8),
                        Expanded(
                          child: Text(_testResult!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: _testOk ? ink.success : ink.danger,
                              )),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            FadeUp(
              index: 3,
              child: _card(
                context,
                children: [
                  Row(
                    children: [
                      Text('Categories', style: theme.textTheme.titleLarge),
                      const SizedBox(width: DTSpacing.sm),
                      const NewBadge(),
                    ],
                  ),
                  const SizedBox(height: DTSpacing.sm),
                  Text(
                    '${store.categories.length} categories, with totals, '
                    'add / edit / delete on their own page.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: ink.textMuted),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  _rowButton(
                    context,
                    Icons.category_outlined,
                    'Open Categories',
                    () => Navigator.of(context).push(
                      KPageRoute(builder: (_) => CategoriesPage(store: store)),
                    ),
                  ),
                ],
              ),
            ),
            FadeUp(
              index: 4,
              child: _card(
                context,
                children: [
                  Row(
                    children: [
                      AppIcon(Icons.lock_outline, color: ink.text),
                      const SizedBox(width: K.s8),
                      Text('App lock', style: theme.textTheme.titleLarge),
                      const SizedBox(width: DTSpacing.sm),
                      const NewBadge(),
                    ],
                  ),
                  const SizedBox(height: DTSpacing.sm),
                  Text(
                    store.pinSet
                        ? 'PIN set ache. App khulle PIN lagbe.'
                        : '4-digit PIN set koro, app khulle lock thakbe.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: ink.textMuted),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  _rowButton(
                    context,
                    Icons.pin_outlined,
                    store.pinSet ? 'Change PIN' : 'Set PIN',
                    () => _pinDialog(context),
                  ),
                  if (store.pinSet) ...[
                    const SizedBox(height: DTSpacing.md),
                    _rowButton(
                      context,
                      Icons.lock_open_outlined,
                      'Remove PIN',
                      () async {
                        await store.removePin();
                        _snack('PIN removed');
                      },
                    ),
                    const SizedBox(height: DTSpacing.xl),
                    Row(
                      children: [
                        AppIcon(Icons.fingerprint, color: ink.text),
                        const SizedBox(width: K.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Fingerprint unlock',
                                  style: theme.textTheme.titleMedium),
                              Text('PIN er bodle fingerprint diye kholo',
                                  style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                        Switch(
                          value: store.fingerprintEnabled,
                          activeThumbColor: ink.onLime,
                          activeTrackColor: ink.lime,
                          onChanged: (v) async {
                            await store.setFingerprintEnabled(v);
                            _snack(v
                                ? 'Fingerprint unlock on'
                                : 'Fingerprint unlock off');
                          },
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            FadeUp(
              index: 5,
              child: _card(
                context,
                children: [
                  Text('Your data', style: theme.textTheme.titleLarge),
                  const SizedBox(height: DTSpacing.sm),
                  Text(
                    '${store.expenses.length} expenses · ${store.debts.length} debts. '
                    'Everything lives on this phone.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: ink.textMuted),
                  ),
                  const SizedBox(height: DTSpacing.xl),
                  _rowButton(
                    context,
                    Icons.ios_share_outlined,
                    'Copy CSV export',
                    () async {
                      await Clipboard.setData(
                          ClipboardData(text: store.exportCsv()));
                      _snack('CSV copied — paste it anywhere');
                    },
                  ),
                  const SizedBox(height: DTSpacing.md),
                  _rowButton(
                    context,
                    Icons.replay_outlined,
                    'Replay the intro',
                    () async {
                      await store.replayOnboarding();
                      _snack('Intro will show on next open');
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: K.s24),
            Center(
              child: Text(
                'Khoroch v9.0 · Kantha Ledger · by Naimur Rahman',
                style: theme.textTheme.labelMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, {required List<Widget> children}) {
    final ink = InkTone.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(K.margin, K.s16, K.margin, 0),
      padding: const EdgeInsets.all(K.s20),
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(K.r24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _rowButton(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(K.s16),
        decoration: BoxDecoration(
          color: ink.surface2,
          borderRadius: BorderRadius.circular(K.r16),
        ),
        child: Row(
          children: [
            AppIcon(icon, color: ink.text),
            const SizedBox(width: K.s12),
            Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
            AppIcon(Icons.chevron_right, color: ink.textMuted),
          ],
        ),
      ),
    );
  }
}
