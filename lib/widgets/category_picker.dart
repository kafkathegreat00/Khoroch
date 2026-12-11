// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/store.dart';
import '../theme/tokens.dart';
import 'app_icons.dart';
import 'motion.dart';

/// Category chips — standard pills. Unselected: white chip, ink
/// icon and label. Selected: charcoal fill, white icon and label.
/// One colour per state, no colour per category, no decoration.
/// "+ New" creates a category inline.
class CategoryPicker extends StatefulWidget {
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
  State<CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends State<CategoryPicker> {
  bool _adding = false;
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final label = _controller.text.trim();
    if (label.isEmpty) return;
    final id = await widget.store.ensureCategory(label, 'receipt');
    _controller.clear();
    setState(() => _adding = false);
    widget.onChanged(id);
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: K.s8,
          runSpacing: K.s8,
          children: [
            for (final c in widget.store.categories)
              PressScale(
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onChanged(c.id);
                },
                child: AnimatedContainer(
                  duration: K.fast,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color:
                        widget.selectedId == c.id ? ink.primary : ink.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: widget.selectedId == c.id
                          ? Colors.transparent
                          : ink.line,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon(
                        c.icon,
                        size: 18,
                        color: widget.selectedId == c.id
                            ? ink.onPrimary
                            : ink.text,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        c.label,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: widget.selectedId == c.id
                              ? ink.onPrimary
                              : ink.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            PressScale(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _adding = !_adding);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: ink.primarySoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(CupertinoIcons.plus, size: 18, color: ink.primary),
                    const SizedBox(width: 6),
                    Text(
                      'New',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: ink.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (_adding) ...[
          const SizedBox(height: K.s12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  textCapitalization: TextCapitalization.words,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Category name…',
                  ),
                  onSubmitted: (_) => _add(),
                ),
              ),
              const SizedBox(width: K.s12),
              PressScale(
                onTap: _add,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: ink.primary,
                    shape: BoxShape.circle,
                  ),
                  child: AppIcon(CupertinoIcons.check_mark,
                      size: 20, color: ink.onPrimary),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
