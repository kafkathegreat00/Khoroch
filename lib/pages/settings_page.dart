// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/groq.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import '../widgets/motion.dart';

/// Settings — English UI. Groq key + live model chain, budget,
/// appearance, category management, data export.
class SettingsPage extends StatefulWidget {
  final Store store;
  const SettingsPage({super.key, required this.store});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

/// Pretty names for the models Groq actually serves now.
/// (The old llama ids 404 — they are gone from the chain.)
String prettyModel(String id) {
  if (id.contains('gpt-oss-120b')) return 'GPT-OSS 120B';
  if (id.contains('gpt-oss-20b')) return 'GPT-OSS 20B';
  if (id.toLowerCase().contains('qwen')) return 'Qwen';
  return id;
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
    if (_key.text.trim().isEmpty) {
      setState(() {
        _keyOk = false;
        _keyStatus = 'Paste your Groq key first — it starts with gsk_.';
      });
      return;
    }
    await widget.store.setGroqKey(_key.text);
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
      preferredModel:
          widget.store.groqModel.isEmpty ? null : widget.store.groqModel,
      onModelUsed: widget.store.setGroqModel,
    ).testKeyDetailed();
    if (!mounted) return;
    if (result.error == null) {
      await widget.store.setGroqKey(key);
      if (result.model != null && result.model!.isNotEmpty) {
        await widget.store.setGroqModel(result.model!);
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
                  '(${result.model}). Bangla voice will be understood properly.'
              : 'Groq is connected. Bangla voice will be understood properly.');
    });
  }

  Future<void> _saveBudget() async {
    final value = double.tryParse(_budget.text.trim()) ?? 0;
    await widget.store.setBudget(value < 0 ? 0 : value);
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

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final working = store.groqModel;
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

                // ---- Groq ----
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
                          const Spacer(),
                          AnimatedSwitcher(
                            duration: K.med,
                            child: store.groqApiKey.isEmpty
                                ? const SizedBox.shrink(
                                    key: ValueKey('none'))
                                : Container(
                                    key: const ValueKey('set'),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: K.s12, vertical: K.s4),
                                    decoration: BoxDecoration(
                                      color: ink.success
                                          .withValues(alpha: 0.12),
                                      borderRadius:
                                          BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.check_rounded,
                                            size: 14, color: ink.success),
                                        const SizedBox(width: K.s4),
                                        Text('Key set',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: ink.success,
                                            )),
                                      ],
                                    ),
                                  ),
                          ),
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
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PressScale(
                                onTap: () async {
                                  final data = await Clipboard.getData(
                                      Clipboard.kTextPlain);
                                  final text = data?.text?.trim() ?? '';
                                  if (text.isNotEmpty && mounted) {
                                    setState(() => _key.text = text);
                                  }
                                },
                                child: SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: Icon(Icons.content_paste_rounded,
                                      size: 20, color: ink.textMuted),
                                ),
                              ),
                              PressScale(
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
                            ],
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
                              child: AnimatedContainer(
                                duration: K.fast,
                                curve: K.ease,
                                height: 52,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _testing
                                      ? ink.surface2
                                      : ink.primary,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: AnimatedSwitcher(
                                  duration: K.fast,
                                  child: _testing
                                      ? Row(
                                          key: const ValueKey('testing'),
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            SizedBox(
                                              width: 18,
                                              height: 18,
                                              child:
                                                  CircularProgressIndicator(
                                                strokeWidth: 2.4,
                                                color: ink.textMuted,
                                              ),
                                            ),
                                            const SizedBox(width: K.s8),
                                            Text('Testing…',
                                                style: TextStyle(
                                                  color: ink.textMuted,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 16,
                                                )),
                                          ],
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
                        alignment: Alignment.topLeft,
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
                      const SizedBox(height: K.s24),
                      Text('MODEL CHAIN',
                          style: theme.textTheme.labelSmall),
                      const SizedBox(height: K.s12),
                      _ModelChain(workingModel: working),
                      const SizedBox(height: K.s8),
                      Text(
                        working.isEmpty
                            ? 'Tries GPT-OSS 120B first, then 20B, then Qwen. '
                                'Whichever answers becomes your working model.'
                            : 'Working model: ${prettyModel(working)} '
                                '($working). If it ever disappears, the '
                                'next one in the chain takes over.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: K.s48),

                // ---- Budget ----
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
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _budget,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(8),
                              ],
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(fontSize: 17),
                              decoration: const InputDecoration(
                                hintText: 'e.g. 8000',
                                prefixText: '৳ ',
                              ),
                              onSubmitted: (_) => _saveBudget(),
                            ),
                          ),
                          const SizedBox(width: K.s12),
                          PressScale(
                            onTap: _saveBudget,
                            child: Container(
                              height: 52,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: K.s24),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: ink.primary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text('Save',
                                  style: TextStyle(
                                    color: ink.onPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  )),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: K.s12),
                      Wrap(
                        spacing: K.s8,
                        runSpacing: K.s8,
                        children: [
                          for (final v in const [5000, 8000, 10000, 15000])
                            PressScale(
                              shrink: 0.94,
                              onTap: () {
                                setState(() => _budget.text = '$v');
                                _saveBudget();
                              },
                              child: AnimatedContainer(
                                duration: K.fast,
                                curve: K.ease,
                                height: 48,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: K.s16),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: store.monthlyBudget == v
                                      ? ink.primary
                                      : ink.surface,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  taka(v.toDouble()),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: store.monthlyBudget == v
                                        ? ink.onPrimary
                                        : ink.text,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (store.monthlyBudget > 0) ...[
                        const SizedBox(height: K.s24),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${taka(store.monthTotal)} spent of '
                                '${taka(store.monthlyBudget)}',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            if (store.safeToSpendPerDay != null)
                              Text(
                                '${taka(store.safeToSpendPerDay!)}/day safe',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: ink.success,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: K.s8),
                        GrowBar(
                          fraction:
                              store.monthTotal / store.monthlyBudget,
                          color: store.budgetPaceDelta > 0.08
                              ? ink.danger
                              : ink.primary,
                          height: 8,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: K.s48),

                // ---- Appearance ----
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
                        selected: store.themeMode,
                        onChanged: (mode) => store.setThemeMode(mode),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: K.s48),

                // ---- Categories ----
                StaggerIn(
                  index: 4,
                  child: _CategoriesSection(store: store),
                ),
                const SizedBox(height: K.s48),

                // ---- Data ----
                StaggerIn(
                  index: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your data',
                          style: theme.textTheme.headlineMedium),
                      const SizedBox(height: K.s8),
                      Text(
                        'Everything is stored on this phone — '
                        '${store.expenses.length} expenses, '
                        '${store.debts.length} debts, '
                        '${store.categories.length} categories. '
                        'No account, no bank login, works offline.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: K.s16),
                      PressScale(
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
                        child: Container(
                          height: 56,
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
                  'Khoroch v3 — speak Bangla, see it in English. '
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

/// The fallback chain, drawn: three nodes, the working one lit.
class _ModelChain extends StatelessWidget {
  final String workingModel;
  const _ModelChain({required this.workingModel});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    const chain = ['GPT-OSS 120B', 'GPT-OSS 20B', 'Qwen'];
    final workingPretty =
        workingModel.isEmpty ? null : prettyModel(workingModel);
    return Row(
      children: [
        for (var i = 0; i < chain.length; i++) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: K.s4),
              child: Icon(Icons.arrow_forward_rounded,
                  size: 15, color: ink.textMuted),
            ),
          Expanded(
            child: AnimatedContainer(
              duration: K.med,
              curve: K.ease,
              height: 48,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: K.s4),
              decoration: BoxDecoration(
                color: workingPretty == chain[i]
                    ? ink.primary
                    : ink.surface,
                borderRadius: BorderRadius.circular(K.r12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (workingPretty == chain[i]) ...[
                    Icon(Icons.check_rounded,
                        size: 14, color: ink.onPrimary),
                    const SizedBox(width: K.s4),
                  ],
                  Flexible(
                    child: Text(
                      chain[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: workingPretty == chain[i]
                            ? ink.onPrimary
                            : ink.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Category management — rename, recolour, delete, add.
/// (Moved here from Insights in v3; Insights now filters by category.)
class _CategoriesSection extends StatefulWidget {
  final Store store;
  const _CategoriesSection({required this.store});

  @override
  State<_CategoriesSection> createState() => _CategoriesSectionState();
}

class _CategoriesSectionState extends State<_CategoriesSection> {
  final TextEditingController _newName = TextEditingController();
  bool _adding = false;

  @override
  void dispose() {
    _newName.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final label = _newName.text.trim();
    if (label.isEmpty) return;
    await widget.store.ensureCategory(label, 'receipt');
    _newName.clear();
    if (mounted) setState(() => _adding = false);
  }

  Future<void> _editCategory(CategoryDef cat) async {
    final controller = TextEditingController(text: cat.label);
    var inkValue = cat.inkValue;
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ink.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(K.r28)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                K.s24,
                K.s24,
                K.s24,
                MediaQuery.viewInsetsOf(sheetContext).bottom + K.s24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AnimatedContainer(
                        duration: K.fast,
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Color(inkValue).withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(cat.icon,
                            color: Color(inkValue), size: 22),
                      ),
                      const SizedBox(width: K.s12),
                      Text('Edit category',
                          style: theme.textTheme.headlineMedium),
                    ],
                  ),
                  const SizedBox(height: K.s16),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 17),
                    decoration: const InputDecoration(hintText: 'Name'),
                  ),
                  const SizedBox(height: K.s24),
                  Wrap(
                    spacing: K.s8,
                    runSpacing: K.s8,
                    children: [
                      for (final value in categoryInkPalette)
                        PressScale(
                          shrink: 0.88,
                          onTap: () =>
                              setSheetState(() => inkValue = value),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: AnimatedContainer(
                                duration: K.fast,
                                curve: K.ease,
                                width: inkValue == value ? 42 : 36,
                                height: inkValue == value ? 42 : 36,
                                decoration: BoxDecoration(
                                  color: Color(value),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: inkValue == value
                                        ? ink.text
                                        : Colors.transparent,
                                    width: 2.4,
                                  ),
                                ),
                                child: inkValue == value
                                    ? const Icon(Icons.check_rounded,
                                        color: Colors.white, size: 20)
                                    : null,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: K.s24),
                  Row(
                    children: [
                      if (cat.id != 'other')
                        PressScale(
                          onTap: () async {
                            final messenger =
                                ScaffoldMessenger.of(context);
                            await widget.store.deleteCategory(cat.id);
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop(false);
                            }
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                    '${cat.label} deleted — its expenses '
                                    'moved to Other'),
                              ),
                            );
                          },
                          child: Container(
                            height: 52,
                            padding: const EdgeInsets.symmetric(
                                horizontal: K.s24),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: ink.surface,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text('Delete',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(color: ink.danger)),
                          ),
                        ),
                      const Spacer(),
                      PressScale(
                        onTap: () => Navigator.of(sheetContext).pop(true),
                        child: Container(
                          height: 52,
                          padding: const EdgeInsets.symmetric(
                              horizontal: K.s32),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: ink.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text('Save',
                              style: TextStyle(
                                color: ink.onPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              )),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (saved == true && controller.text.trim().isNotEmpty) {
      await widget.store.saveCategory(cat.copyWith(
        label: controller.text.trim(),
        inkValue: inkValue,
      ));
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Categories', style: theme.textTheme.headlineMedium),
            const Spacer(),
            PressScale(
              shrink: 0.94,
              onTap: () => setState(() => _adding = !_adding),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: K.s16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: ink.surface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 18, color: ink.primary),
                    const SizedBox(width: K.s4),
                    Text('Add',
                        style: TextStyle(
                          color: ink.primary,
                          fontWeight: FontWeight.w800,
                        )),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: K.s8),
        Text('Tap a category to rename or recolour it.',
            style: theme.textTheme.bodySmall),
        AnimatedSize(
          duration: K.med,
          curve: K.ease,
          alignment: Alignment.topLeft,
          child: _adding
              ? Padding(
                  padding: const EdgeInsets.only(top: K.s12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _newName,
                          autofocus: true,
                          textCapitalization: TextCapitalization.words,
                          style: theme.textTheme.bodyMedium,
                          decoration: const InputDecoration(
                            hintText: 'New category name, e.g. Cigarettes',
                          ),
                          onSubmitted: (_) => _create(),
                        ),
                      ),
                      PressScale(
                        onTap: _create,
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(Icons.check_circle_rounded,
                              color: ink.primary),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: K.s16),
        Wrap(
          spacing: K.s8,
          runSpacing: K.s8,
          children: [
            for (final c in widget.store.categories)
              PressScale(
                shrink: 0.93,
                onTap: () => _editCategory(c),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: K.s16),
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                        c.ink.withValues(alpha: 0.08), ink.surface),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(c.icon, size: 18, color: c.ink),
                      const SizedBox(width: K.s8),
                      Text(c.label,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: ink.text,
                          )),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
