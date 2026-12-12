// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/groq.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/app_icons.dart';
import '../widgets/kit.dart';
import '../widgets/motion.dart';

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

  Future<void> _editCategory(CategoryDef? existing) async {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final label = TextEditingController(text: existing?.label ?? '');
    var iconName = existing?.iconName ?? 'food';
    var inkValue = existing?.inkValue ?? categoryInkPalette.first;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ink.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(K.r32)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            K.margin,
            K.s24,
            K.margin,
            MediaQuery.of(context).viewInsets.bottom + K.s24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(existing == null ? 'New category' : 'Edit category',
                  style: theme.textTheme.headlineMedium),
              const SizedBox(height: 20),
              Text('Name', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              TextField(
                controller: label,
                autofocus: existing == null,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'e.g. Cigarettes'),
              ),
              const SizedBox(height: 20),
              Text('Icon', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final name in categoryIconNames)
                    PressScale(
                      onTap: () => setSheet(() => iconName = name),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: iconName == name ? ink.forest : ink.surface2,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: AppIcon(
                          iconForCategory(name),
                          size: 22,
                          color: iconName == name ? ink.lime : ink.text,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Colour', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                children: [
                  for (final v in categoryInkPalette)
                    PressScale(
                      onTap: () => setSheet(() => inkValue = v),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Color(v),
                          shape: BoxShape.circle,
                          border: inkValue == v
                              ? Border.all(color: ink.text, width: 3)
                              : null,
                        ),
                        child: inkValue == v
                            ? const AppIcon(Icons.check,
                                size: 18, color: Colors.white)
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              PressScale(
                onTap: () => Navigator.of(context).pop(true),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: ink.lime,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.center,
                  child: Text('Save category',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(color: ink.onLime)),
                ),
              ),
              if (existing != null && existing.id != 'other') ...[
                const SizedBox(height: 12),
                PressScale(
                  onTap: () async {
                    await store.deleteCategory(existing.id);
                    if (context.mounted) Navigator.of(context).pop(false);
                    _snack(
                        '${existing.label} deleted — its expenses moved to Other');
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: ink.danger),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    alignment: Alignment.center,
                    child: Text('Delete category',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(color: ink.danger)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (saved == true && label.text.trim().isNotEmpty) {
      if (existing != null) {
        await store.saveCategory(existing.copyWith(
          label: label.text.trim(),
          iconName: iconName,
          inkValue: inkValue,
        ));
      } else {
        final id = await store.ensureCategory(label.text.trim(), iconName);
        await store
            .saveCategory(store.categoryById(id).copyWith(inkValue: inkValue));
      }
      _snack('Category saved');
    }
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
                  const SizedBox(height: 20),
                  Text('Name', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    onSubmitted: (v) async {
                      await store.setUserName(v);
                      _snack('Name saved');
                    },
                    decoration: const InputDecoration(hintText: 'Salman'),
                  ),
                  const SizedBox(height: 20),
                  Text('Monthly budget', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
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
                  const SizedBox(height: 4),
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
                  const SizedBox(height: 20),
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
                  const SizedBox(height: 8),
                  Text(
                    'Type messy Bangla on Home and the AI organises it. '
                    'Works offline without a key; a free Groq key makes it smarter. '
                    'The key stays on this phone only.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: ink.textMuted),
                  ),
                  const SizedBox(height: 20),
                  Text('Groq API key', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _key,
                    obscureText: true,
                    autocorrect: false,
                    decoration: const InputDecoration(hintText: 'gsk_…'),
                  ),
                  const SizedBox(height: 4),
                  Text('Get one free at console.groq.com',
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: 20),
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
                              borderRadius: BorderRadius.circular(999),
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
                              borderRadius: BorderRadius.circular(999),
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
                    const SizedBox(height: 12),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    'Categories',
                    trailing: TextButton.icon(
                      onPressed: () => _editCategory(null),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('New'),
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: K.margin),
                    padding: const EdgeInsets.symmetric(
                        horizontal: K.s16, vertical: K.s8),
                    decoration: BoxDecoration(
                      color: ink.surface,
                      borderRadius: BorderRadius.circular(K.r24),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < store.categories.length; i++) ...[
                          if (i > 0) Divider(height: 1, color: ink.line),
                          PressScale(
                            onTap: () => _editCategory(store.categories[i]),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: store.categories[i].ink
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: AppIcon(store.categories[i].icon,
                                        size: 20,
                                        color: store.categories[i].ink),
                                  ),
                                  const SizedBox(width: K.s12),
                                  Expanded(
                                    child: Text(store.categories[i].label,
                                        style: theme.textTheme.titleMedium),
                                  ),
                                  Text(
                                    '${store.categoryUseCounts[store.categories[i].id] ?? 0}',
                                    style: theme.textTheme.labelMedium,
                                  ),
                                  const SizedBox(width: 4),
                                  AppIcon(Icons.chevron_right,
                                      color: ink.textMuted),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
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
                  Text('Your data', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    '${store.expenses.length} expenses · ${store.debts.length} debts. '
                    'Everything lives on this phone.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: ink.textMuted),
                  ),
                  const SizedBox(height: 20),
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
                  const SizedBox(height: 12),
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
                'Khoroch v7.0 · by Salman Groovin',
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
