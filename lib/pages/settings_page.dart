// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/groq.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';
import '../widgets/poster.dart';
import '../widgets/salu_icons.dart';

/// Settings — English UI, grouped iOS lists. Groq key + live model
/// chain, budget, appearance, category management, data export.
class SettingsPage extends StatefulWidget {
  final Store store;
  const SettingsPage({super.key, required this.store});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

String prettyModel(String id) {
  if (id.contains('gpt-oss-120b')) return 'GPT-OSS 120B';
  if (id.contains('gpt-oss-20b')) return 'GPT-OSS 20B';
  if (id.toLowerCase().contains('qwen')) return 'Qwen';
  return id;
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _key;
  late final TextEditingController _budget;
  late final TextEditingController _name;
  late final TextEditingController _newCategory;
  bool _keyOk = false;
  String? _keyStatus;
  bool _testing = false;

  Store get store => widget.store;

  @override
  void initState() {
    super.initState();
    _key = TextEditingController(text: store.groqApiKey);
    _budget = TextEditingController(
      text:
          store.monthlyBudget > 0 ? store.monthlyBudget.round().toString() : '',
    );
    _name = TextEditingController(text: store.userName);
    _newCategory = TextEditingController();
    _keyOk = store.groqApiKey.trim().isNotEmpty;
  }

  @override
  void dispose() {
    _key.dispose();
    _budget.dispose();
    _name.dispose();
    _newCategory.dispose();
    super.dispose();
  }

  Future<void> _saveKey() async {
    if (_key.text.trim().isEmpty) {
      setState(() {
        _keyOk = false;
        _keyStatus = 'Paste your Groq key first — it starts with gsk_.';
      });
      return;
    }
    await store.setGroqKey(_key.text);
    if (!mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _keyOk = true;
      _keyStatus = 'Key saved on this phone only. Tap Test key to check it.';
    });
  }

  Future<void> _testKey() async {
    final key = _key.text.trim();
    if (key.isEmpty) {
      setState(() {
        _keyOk = false;
        _keyStatus = 'Paste your Groq key first — it starts with gsk_.';
      });
      return;
    }
    setState(() {
      _testing = true;
      _keyStatus = null;
    });
    final result = await GroqService(
      key,
      preferredModel: store.groqModel.isEmpty ? null : store.groqModel,
      onModelUsed: store.setGroqModel,
    ).testKeyDetailed();
    if (!mounted) return;
    if (result.error == null) {
      await store.setGroqKey(key);
      if (result.model != null && result.model!.isNotEmpty) {
        await store.setGroqModel(result.model!);
      }
      HapticFeedback.mediumImpact();
    }
    if (!mounted) return;
    setState(() {
      _testing = false;
      _keyOk = result.error == null;
      _keyStatus = result.error ??
          (result.model != null && result.model!.isNotEmpty
              ? 'Connected — working model: ${prettyModel(result.model!)} '
                  '(${result.model}). Typed Bangla will be understood properly.'
              : 'Groq is connected. Typed Bangla will be understood properly.');
    });
  }

  Future<void> _saveBudget() async {
    final value = double.tryParse(_budget.text.trim()) ?? 0;
    await store.setBudget(value < 0 ? 0 : value);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value > 0
            ? 'Budget saved — ${taka(value)} a month'
            : 'Budget cleared'),
      ),
    );
  }

  Future<void> _saveName() async {
    await store.setUserName(_name.text);
    if (!mounted) return;
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Name saved.')),
    );
  }

  Future<void> _renameCategory(CategoryDef c) async {
    final controller = TextEditingController(text: c.label);
    final next = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename category'),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (next != null && next.isNotEmpty && next != c.label) {
      await store.saveCategory(c.copyWith(label: next));
    }
  }

  Future<void> _deleteCategory(CategoryDef c) async {
    final used = store.categoryUseCounts[c.id] ?? 0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${c.label}?'),
        content: Text(used > 0
            ? '$used ${used == 1 ? 'expense' : 'expenses'} will move to Other.'
            : 'This category is not used yet.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: InkTone.of(context).danger,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) await store.deleteCategory(c.id);
  }

  Future<void> _addCategory() async {
    final label = _newCategory.text.trim();
    if (label.isEmpty) return;
    await store.ensureCategory(label, 'receipt');
    _newCategory.clear();
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding:
                      const EdgeInsets.fromLTRB(K.s24, K.s16, K.s24, K.s24),
                  sliver: SliverList.list(children: [
                    Text(
                      'SETTINGS',
                      style: theme.textTheme.labelMedium?.copyWith(
                        letterSpacing: 3,
                        fontSize: 11,
                        color: ink.accent,
                      ),
                    ),
                    const SizedBox(height: K.s4),
                    Text(
                      'Make it yours.',
                      style: theme.textTheme.displayMedium?.copyWith(
                        fontSize: 40,
                      ),
                    ),
                    const SizedBox(height: K.s24),
                    // ---- AI ----
                    _SectionTitle('AI · GROQ'),
                    _Group(children: [
                      _FieldRow(
                        label: 'Groq API key',
                        hint: 'gsk_…',
                        controller: _key,
                        obscure: true,
                        onSubmitted: (_) => _saveKey(),
                      ),
                      if (_keyStatus != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                              K.s16, K.s8, K.s16, K.s8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SaluIcon(
                                _keyOk
                                    ? SaluIconKind.checkCircle
                                    : SaluIconKind.error,
                                size: 18,
                                color: _keyOk ? ink.success : ink.danger,
                              ),
                              const SizedBox(width: K.s8),
                              Expanded(
                                child: Text(
                                  _keyStatus!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: _keyOk ? ink.success : ink.danger,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                            K.s16, K.s8, K.s16, K.s16),
                        child: Row(
                          children: [
                            Expanded(
                              child: PressScale(
                                onTap: _saveKey,
                                child: Container(
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: ink.primary,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Save key',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(color: ink.onPrimary),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: K.s12),
                            Expanded(
                              child: PressScale(
                                onTap: _testing ? null : _testKey,
                                child: Container(
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: ink.surface2,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  alignment: Alignment.center,
                                  child: _testing
                                      ? const ThinkingDots()
                                      : Text(
                                          'Test key',
                                          style: theme.textTheme.titleMedium,
                                        ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(left: K.s16, top: K.s4),
                      child: Text(
                        'Without a key, the offline parser still organises your typing.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(height: K.s24),
                    // ---- You ----
                    _SectionTitle('YOU'),
                    _Group(children: [
                      _FieldRow(
                        label: 'Your name',
                        hint: 'Salman',
                        controller: _name,
                        onSubmitted: (_) => _saveName(),
                      ),
                      _FieldRow(
                        label: 'Monthly budget (৳)',
                        hint: '8000',
                        controller: _budget,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        onSubmitted: (_) => _saveBudget(),
                      ),
                      Padding(
                        padding:
                            const EdgeInsets.fromLTRB(K.s16, 0, K.s16, K.s16),
                        child: Segmented<ThemeMode>(
                          options: const [
                            (ThemeMode.system, 'System'),
                            (ThemeMode.light, 'Light'),
                            (ThemeMode.dark, 'Dark'),
                          ],
                          selected: store.themeMode,
                          onChanged: (m) => store.setThemeMode(m),
                        ),
                      ),
                    ]),
                    const SizedBox(height: K.s24),
                    // ---- Categories ----
                    _SectionTitle('CATEGORIES'),
                    _Group(children: [
                      for (final c in store.categories)
                        _CategoryRow(
                          category: c,
                          count: store.categoryUseCounts[c.id] ?? 0,
                          onRename: () => _renameCategory(c),
                          onDelete: c.builtin ? null : () => _deleteCategory(c),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                            K.s16, K.s8, K.s16, K.s16),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _newCategory,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  hintText: 'New category…',
                                ),
                                onSubmitted: (_) => _addCategory(),
                              ),
                            ),
                            const SizedBox(width: K.s12),
                            PressScale(
                              onTap: _addCategory,
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: ink.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: SaluIcon(SaluIconKind.add,
                                    size: 22, color: ink.onPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ]),
                    const SizedBox(height: K.s24),
                    // ---- Data ----
                    _SectionTitle('YOUR DATA'),
                    _Group(children: [
                      _ActionRow(
                        icon: SaluIconKind.share,
                        label: 'Export as CSV',
                        note: 'Copied to clipboard',
                        onTap: () async {
                          await Clipboard.setData(
                              ClipboardData(text: store.exportCsv()));
                          if (!context.mounted) return;
                          HapticFeedback.mediumImpact();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'CSV copied — paste it anywhere to save'),
                            ),
                          );
                        },
                      ),
                      _ActionRow(
                        icon: SaluIconKind.refresh,
                        label: 'Replay intro',
                        note: 'See the landing again',
                        onTap: () => store.replayOnboarding(),
                      ),
                    ]),
                    const SizedBox(height: K.s32),
                    Center(
                      child: Column(
                        children: [
                          const ArtImage(
                            'assets/art/hero_poster.svg',
                            height: 110,
                          ),
                          const SizedBox(height: K.s12),
                          Text(
                            'Khoroch v6.0 · by Salman Groovin',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: K.s4),
                          Text(
                            'Type it in Bangla. See it clearly.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ]),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: K.s16, bottom: K.s8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              letterSpacing: 2.5,
              fontSize: 11,
              color: InkTone.of(context).accent,
            ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final List<Widget> children;
  const _Group({required this.children});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return Container(
      decoration: BoxDecoration(
        color: ink.surface,
        borderRadius: BorderRadius.circular(K.r20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _FieldRow extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final ValueChanged<String> onSubmitted;
  const _FieldRow({
    required this.label,
    required this.hint,
    required this.controller,
    required this.onSubmitted,
    this.obscure = false,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(K.s16, K.s16, K.s16, K.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: theme.textTheme.labelMedium?.copyWith(
              letterSpacing: 2,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: K.s8),
          TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboardType,
            decoration: InputDecoration(hintText: hint),
            onSubmitted: onSubmitted,
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final SaluIconKind icon;
  final String label;
  final String note;
  final VoidCallback onTap;
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.note,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return PressScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: K.s16, vertical: 14),
        child: Row(
          children: [
            SaluIcon(icon, size: 20, color: ink.primary),
            const SizedBox(width: K.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: theme.textTheme.titleMedium),
                  Text(note, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            SaluIcon(SaluIconKind.forward, size: 18, color: ink.textMuted),
          ],
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final CategoryDef category;
  final int count;
  final VoidCallback onRename;
  final VoidCallback? onDelete;
  const _CategoryRow({
    required this.category,
    required this.count,
    required this.onRename,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: K.s16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: category.ink.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: SaluIcon(category.icon, size: 20, color: category.ink),
          ),
          const SizedBox(width: K.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(category.label, style: theme.textTheme.titleMedium),
                Text(
                  count == 0
                      ? 'Not used yet'
                      : '$count ${count == 1 ? 'expense' : 'expenses'}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          PressScale(
            onTap: onRename,
            child: Text('Edit',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: ink.primary,
                )),
          ),
          if (onDelete != null) ...[
            const SizedBox(width: K.s16),
            PressScale(
              onTap: onDelete,
              child: SaluIcon(SaluIconKind.delete, size: 18, color: ink.danger),
            ),
          ],
        ],
      ),
    );
  }
}
