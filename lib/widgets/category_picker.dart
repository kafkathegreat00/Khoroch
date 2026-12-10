// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import 'motion.dart';
import 'salu_icons.dart';

/// Horizontal category chips. Colour is identity: unselected, a
/// category is a quiet surface with its ink on the icon; selected,
/// the chip fills with that ink. The last chip creates a category.
class CategoryPicker extends StatelessWidget {
  final Store store;
  final String selectedId;
  final ValueChanged<String> onChanged;
  const CategoryPicker({
    super.key,
    required this.store,
    required this.selectedId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: K.s4),
        child: Row(
          children: [
            for (final category in store.categories) ...[
              _CategoryChip(
                category: category,
                selected: category.id == selectedId,
                onTap: () => onChanged(category.id),
              ),
              const SizedBox(width: K.s8),
            ],
            _NewCategoryChip(
              onTap: () => _createCategory(context, store, onChanged),
            ),
          ],
        ),
      ),
    );
  }
}

/// Same selection, wrapped — for the edit page where every
/// category should be visible at once.
class CategoryGrid extends StatelessWidget {
  final Store store;
  final String selectedId;
  final ValueChanged<String> onChanged;
  const CategoryGrid({
    super.key,
    required this.store,
    required this.selectedId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: K.s8,
      runSpacing: K.s8,
      children: [
        for (final category in store.categories)
          _CategoryChip(
            category: category,
            selected: category.id == selectedId,
            onTap: () => onChanged(category.id),
          ),
        _NewCategoryChip(
          onTap: () => _createCategory(context, store, onChanged),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final CategoryDef category;
  final bool selected;
  final VoidCallback onTap;
  const _CategoryChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    // Category inks are deep, saturated colours; paper-white
    // reads on all of them when the chip fills.
    const onInk = Color(0xFFFBFAF7);
    return Semantics(
      button: true,
      selected: selected,
      label: category.label,
      child: AnimatedScale(
        scale: selected ? 1.04 : 1,
        duration: K.med,
        curve: K.spring,
        child: PressScale(
          shrink: 0.95,
          onTap: onTap,
          child: AnimatedContainer(
            duration: K.fast,
            curve: K.ease,
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: K.s16),
            decoration: BoxDecoration(
              color: selected ? category.ink : ink.surface,
              borderRadius: BorderRadius.circular(999),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: category.ink.withValues(alpha: 0.32),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : const [],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: K.fast,
                  child: SaluIcon(
                    category.icon,
                    key: ValueKey(selected),
                    size: 20,
                    color: selected ? onInk : category.ink,
                    active: selected,
                  ),
                ),
                const SizedBox(width: K.s8),
                AnimatedDefaultTextStyle(
                  duration: K.fast,
                  curve: K.ease,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight:
                        selected ? FontWeight.w800 : FontWeight.w600,
                    letterSpacing: -0.1,
                    color: selected ? onInk : ink.text,
                  ),
                  child: Text(category.label),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NewCategoryChip extends StatelessWidget {
  final VoidCallback onTap;
  const _NewCategoryChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return Semantics(
      button: true,
      label: 'New category',
      child: PressScale(
        shrink: 0.95,
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: K.s16),
          decoration: BoxDecoration(
            color: ink.primarySoft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SaluIcon(SaluIconKind.add, size: 20, color: ink.primary),
              const SizedBox(width: K.s8),
              Text(
                'New',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.1,
                  color: ink.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Icon names the model knows how to draw (see iconForName).
const _iconChoices = <String>[
  'receipt',
  'food',
  'transport',
  'groceries',
  'home',
  'mobile',
  'study',
  'health',
  'gaming',
  'hangout',
  'smoking',
  'shopping',
  'gift',
  'travel',
  'bills',
  'clothes',
  'fitness',
  'pet',
  'work',
  'heart',
];

Future<void> _createCategory(
  BuildContext context,
  Store store,
  ValueChanged<String> onChanged,
) async {
  final ink = InkTone.of(context);
  final theme = Theme.of(context);
  final nameController = TextEditingController();
  var iconName = 'receipt';
  var creating = false;

  final newId = await showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          Future<void> create() async {
            final name = nameController.text.trim();
            if (name.isEmpty || creating) return;
            setState(() => creating = true);
            HapticFeedback.mediumImpact();
            final id = await store.ensureCategory(name, iconName);
            if (dialogContext.mounted) {
              Navigator.of(dialogContext).pop(id);
            }
          }

          return AlertDialog(
            backgroundColor: ink.bg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(horizontal: K.s16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(K.r28),
            ),
            titlePadding: const EdgeInsets.fromLTRB(K.s24, K.s24, K.s12, 0),
            contentPadding:
                const EdgeInsets.fromLTRB(K.s24, K.s16, K.s24, K.s24),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    'New category',
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                PressScale(
                  shrink: 0.9,
                  onTap: () => Navigator.of(dialogContext).pop(),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: ink.surface,
                      shape: BoxShape.circle,
                    ),
                    child: SaluIcon(
                      SaluIconKind.close,
                      size: 20,
                      color: ink.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    style: theme.textTheme.bodyLarge,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Cigarettes',
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => create(),
                  ),
                  const SizedBox(height: K.s16),
                  Text(
                    'Pick an icon — its ink colour is chosen for you.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: K.s12),
                  Wrap(
                    spacing: K.s8,
                    runSpacing: K.s8,
                    children: [
                      for (final name in _iconChoices)
                        PressScale(
                          shrink: 0.9,
                          onTap: () => setState(() => iconName = name),
                          child: AnimatedContainer(
                            duration: K.fast,
                            curve: K.ease,
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: name == iconName
                                  ? ink.primarySoft
                                  : ink.surface,
                              borderRadius: BorderRadius.circular(K.r16),
                              border: Border.all(
                                color: name == iconName
                                    ? ink.primary
                                    : Colors.transparent,
                                width: 1.6,
                              ),
                            ),
                            child: SaluIcon(
                              iconForName(name),
                              size: 22,
                              color: name == iconName
                                  ? ink.primary
                                  : ink.textMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: K.s24),
                  BottomPill(
                    label: creating ? 'Creating' : 'Create category',
                    icon: SaluIconKind.add,
                    busy: creating,
                    onTap: nameController.text.trim().isEmpty
                        ? null
                        : create,
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
  // Dispose after the exit animation, not under it.
  Future<void>.delayed(
    const Duration(milliseconds: 350),
    nameController.dispose,
  );
  if (newId != null) onChanged(newId);
}
