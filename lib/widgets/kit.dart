// ignore_for_file: type=lint, deprecated_member_use
import 'dart:convert';
import '../services/l10n.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import 'app_icons.dart';
import 'motion.dart';

/// Creator contact (v10.3.4, Salman): credit card tap and
/// Privacy Policy contact open this Facebook link.
const creatorFacebookUrl = 'https://www.facebook.com/share/1CbeVWmmL9/';

/// Opens [url] in the browser/Facebook app via a native
/// ACTION_VIEW intent — no url_launcher plugin (plugin lint
/// broke CI before, see image_picker #153).
Future<void> openExternalUrl(BuildContext context, String url) async {
  const channel = MethodChannel('khoroch/open_url');
  try {
    final ok = await channel.invokeMethod<bool>('open', {'url': url});
    if (ok != true && context.mounted) {
      showBakshoToast(context, 'Could not open the link'.tr);
    }
  } catch (_) {
    if (context.mounted) {
      showBakshoToast(context, 'Could not open the link'.tr);
    }
  }
}

/// In-app toast (v10.3.1, Salman): NEVER stuck. Root cause of
/// stuck banners was SnackBar actions defaulting to persistent.
/// Every toast here: persist:false, auto-dismisses in a few
/// seconds, swipe (horizontal) or tap the message to dismiss,
/// and a new toast replaces the old one instead of queueing up
/// behind it. Undo toasts get a little longer, still finite.
void showBakshoToast(BuildContext context, String message,
    {VoidCallback? onUndo, Duration? duration}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      key: const ValueKey('baksho-toast'),
      persist: false,
      duration: duration ??
          (onUndo == null
              ? const Duration(milliseconds: 3500)
              : const Duration(seconds: 5)),
      dismissDirection: DismissDirection.horizontal,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(K.margin, 0, K.margin, 176),
      content: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => messenger.hideCurrentSnackBar(),
        child: Row(
          children: [
            Expanded(child: Text(message)),
            const SizedBox(width: DTSpacing.sm),
            IconButton(
              key: const ValueKey('baksho-toast-close'),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: () => messenger.hideCurrentSnackBar(),
              icon: const Icon(Icons.close, size: 18),
            ),
          ],
        ),
      ),
      action: onUndo == null
          ? null
          : SnackBarAction(label: 'Undo'.tr, onPressed: onUndo),
    ),
  );
}

double budgetPercent(double spent, double budget) =>
    budget <= 0 ? 0 : (spent / budget).clamp(0.0, 1.0);

/// Monday-first grid cells for [month]; null = blank leading cell.
List<DateTime?> monthGrid(DateTime month) {
  final first = DateTime(month.year, month.month, 1);
  final days = DateTime(month.year, month.month + 1, 0).day;
  final lead = first.weekday - 1; // Mon=1
  return [
    for (var i = 0; i < lead; i++) null,
    for (var d = 1; d <= days; d++) DateTime(month.year, month.month, d),
  ];
}

/// Seen-NEW registry (Salman): tapping a NEW label (or its
/// feature) removes that label for good — ids persist locally
/// so it stays gone after restart.
class SeenNew extends ChangeNotifier {
  SeenNew._();
  static final SeenNew instance = SeenNew._();
  static const _key = 'seen_new_ids_v1';
  final Set<String> _seen = {};
  bool _loaded = false;
  bool get loaded => _loaded;
  bool isSeen(String id) => _seen.contains(id);

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    _seen.addAll(prefs.getStringList(_key) ?? const []);
    _loaded = true;
    notifyListeners();
  }

  Future<void> dismiss(String id) async {
    if (!_seen.add(id)) return;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, _seen.toList());
  }

  /// Test hook: forget in-memory state (prefs stay as set).
  void debugReset() {
    _seen.clear();
    _loaded = false;
  }
}

/// Small "NEW" label. Tap it and it shrinks away, permanently.
class NewBadge extends StatefulWidget {
  final String id;
  const NewBadge(this.id, {super.key});
  @override
  State<NewBadge> createState() => _NewBadgeState();
}

class _NewBadgeState extends State<NewBadge> {
  @override
  void initState() {
    super.initState();
    SeenNew.instance.load();
  }

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    return AnimatedBuilder(
      animation: SeenNew.instance,
      builder: (context, _) {
        final gone =
            SeenNew.instance.loaded && SeenNew.instance.isSeen(widget.id);
        return AnimatedSize(
          duration: DTMotion.medium,
          curve: DTMotion.pageCurve,
          child: AnimatedOpacity(
            duration: DTMotion.fast,
            opacity: gone ? 0 : 1,
            child: gone
                ? const SizedBox.shrink()
                : Semantics(
                    button: true,
                    label: 'New feature — tap to dismiss'.tr,
                    child: GestureDetector(
                      key: ValueKey('new-badge-${widget.id}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => SeenNew.instance.dismiss(widget.id),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.4, end: 1),
                        duration: DTMotion.medium,
                        curve: DTMotion.springCurve,
                        builder: (context, v, child) =>
                            Transform.scale(scale: v, child: child),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: ink.lime,
                            borderRadius: DTShape.badge,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              DiamondDot(size: 5, color: ink.onLime),
                              const SizedBox(width: 4),
                              Text(
                                'NEW'.tr,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: ink.onLime,
                                      fontSize: DTFontSize.micro,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.8,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }
}

/// Small diamond dot accent (v10.2.2 geometric play): a tiny
/// rotated square used sparingly — NEW badges, nav active
/// indicator, credit-card bar. Never a border, never slanted
/// boxes; just one quiet geometric punctuation mark.
class DiamondDot extends StatelessWidget {
  final double size;
  final Color color;
  const DiamondDot({super.key, this.size = 6, required this.color});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: math.pi / 4,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(size * 0.28),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final bool isNew;
  final String? newId;
  const SectionHeader(this.title,
      {super.key, this.trailing, this.isNew = false, this.newId});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(K.margin, K.s24, K.margin, K.s12),
      child: Row(
        children: [
          Text(title.tr, style: Theme.of(context).textTheme.titleLarge),
          if (isNew) ...[
            const SizedBox(width: DTSpacing.sm),
            NewBadge(newId ?? 'section-$title'),
          ],
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// One expense: category tile, title + category·wallet·day,
/// amount right-aligned tabular, bookmark mark when pinned.
class ExpenseRow extends StatelessWidget {
  final Expense expense;
  final CategoryDef category;
  final VoidCallback onTap;
  const ExpenseRow({
    super.key,
    required this.expense,
    required this.category,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return PressScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: category.ink.withValues(alpha: 0.14),
                borderRadius: DTShape.iconTile,
              ),
              child: AppIcon(category.icon, size: 21, color: category.ink),
            ),
            const SizedBox(width: K.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          expense.note.isEmpty
                              ? category.label.tr
                              : expense.note,
                          style: theme.textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (expense.pinned) ...[
                        const SizedBox(width: DTSpacing.xs),
                        AppIcon(Icons.bookmark, size: 15, color: ink.warning),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${category.label.tr} · ${expense.wallet.tr} · ${dayLabel(expense.date)}',
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: K.s12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (expense.isIncome)
                  Text('+',
                      style: theme.textTheme.headlineSmall?.copyWith(
                          fontSize: DTFontSize.bodyLg, color: ink.success)),
                MoneyText(expense.amount,
                    style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: DTFontSize.bodyLg,
                        color: expense.isIncome ? ink.success : null)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 100% stacked bar — segments morph as category totals change
/// (signature motion: category bar morph).
class StackedBar extends StatelessWidget {
  final List<({Color color, double value})> segments;
  final double height;
  const StackedBar({super.key, required this.segments, this.height = 12});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final total = segments.fold<double>(0, (s, e) => s + e.value);
    if (total <= 0) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: ink.surface2,
          borderRadius: BorderRadius.circular(DTRadius.pill),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(DTRadius.pill),
      child: Row(
        children: [
          for (final seg in segments)
            Expanded(
              flex: math.max(1, (seg.value / total * 1000).round()),
              child: AnimatedContainer(
                duration: DTMotion.chart,
                curve: DTMotion.pageCurve,
                height: height,
                color: seg.color,
              ),
            ),
        ],
      ),
    );
  }
}

/// Thick rounded progress with spring fill.
class ProgressTrack extends StatelessWidget {
  final double value;
  final Color fill;
  final Color track;
  final double height;
  const ProgressTrack({
    super.key,
    required this.value,
    required this.fill,
    required this.track,
    this.height = 12,
  });

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (context, c) => Stack(
        children: [
          Container(
            height: height,
            decoration: BoxDecoration(
              color: track,
              borderRadius: BorderRadius.circular(DTRadius.pill),
            ),
          ),
          AnimatedContainer(
            duration: DTMotion.bar,
            curve: DTMotion.pageCurve,
            height: height,
            width: math.max(height, c.maxWidth * v),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(DTRadius.pill),
            ),
          ),
        ],
      ),
    );
  }
}

/// Donut, top slices only, total in the centre (Insights).
class Donut extends StatelessWidget {
  final List<({Color color, double value})> slices;
  final double size;
  final String centreLabel;
  final double centreValue;
  const Donut({
    super.key,
    required this.slices,
    this.size = 220,
    required this.centreLabel,
    required this.centreValue,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = InkTone.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: DTMotion.donut,
            curve: DTMotion.pageCurve,
            builder: (context, t, _) => CustomPaint(
              size: Size(size, size),
              painter: _DonutPainter(slices, t, ink.surface2),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(centreLabel, style: theme.textTheme.labelMedium),
              const SizedBox(height: 2),
              MoneyText(centreValue,
                  style: theme.textTheme.displaySmall
                      ?.copyWith(fontSize: DTFontSize.displayMd)),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<({Color color, double value})> slices;
  final double t;
  final Color empty;
  _DonutPainter(this.slices, this.t, this.empty);

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(0, (s, e) => s + e.value);
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..strokeCap = StrokeCap.butt;
    if (total <= 0) {
      paint.color = empty;
      canvas.drawArc(rect.deflate(14), 0, math.pi * 2, false, paint);
      return;
    }
    var start = -math.pi / 2;
    for (final seg in slices) {
      final sweep = (seg.value / total) * math.pi * 2 * t;
      paint.color = seg.color;
      canvas.drawArc(
          rect.deflate(14), start, math.max(0, sweep - 0.03), false, paint);
      start += (seg.value / total) * math.pi * 2;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.t != t || old.slices != slices;
}

/// Last-7-days bars, zero baseline, today in coral, staggered grow.
class WeekBars extends StatelessWidget {
  final List<({DateTime day, double total})> days;
  const WeekBars({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final maxV = days.fold<double>(0, (m, d) => math.max(m, d.total));
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < days.length; i++)
          Expanded(
            child: Column(
              children: [
                Text(
                  days[i].total > 0 ? '${days[i].total.round()}' : '',
                  style: theme.textTheme.labelSmall,
                  maxLines: 1,
                  softWrap: false,
                ),
                const SizedBox(height: 6),
                AnimatedContainer(
                  duration: Duration(
                      milliseconds: DTMotion.chart.inMilliseconds +
                          i * DTMotion.barStaggerMs),
                  curve: DTMotion.pageCurve,
                  width: 22,
                  height: maxV <= 0 ? 6 : 6 + 84 * (days[i].total / maxV),
                  decoration: BoxDecoration(
                    color: i == days.length - 1 ? ink.lime : ink.surface2,
                    borderRadius: BorderRadius.circular(DTRadius.xs),
                  ),
                ),
                const SizedBox(height: 6),
                Text(letters[days[i].day.weekday - 1],
                    style: theme.textTheme.labelMedium),
              ],
            ),
          ),
      ],
    );
  }
}

/// Month calendar with the day's total under each date.
class CalendarMonth extends StatelessWidget {
  final DateTime month;
  final Map<int, double> dayTotals;
  final DateTime selected;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDaySelected;
  const CalendarMonth({
    super.key,
    required this.month,
    required this.dayTotals,
    required this.selected,
    required this.onMonthChanged,
    required this.onDaySelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final now = DateTime.now();
    final cells = monthGrid(month);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                  '${months[month.month - 1].tr} ${L10n.digits('${month.year}')}',
                  style: theme.textTheme.titleLarge),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () =>
                  onMonthChanged(DateTime(month.year, month.month - 1)),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () =>
                  onMonthChanged(DateTime(month.year, month.month + 1)),
            ),
          ],
        ),
        const SizedBox(height: K.s8),
        Row(
          children: [
            for (final d in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
              Expanded(
                child: Center(
                    child: Text(d.tr, style: theme.textTheme.labelMedium)),
              ),
          ],
        ),
        const SizedBox(height: K.s8),
        // Plain rows, not a nested GridView: a shrink-wrapped grid
        // inside the home ListView measured short and left a blank
        // cut-off area under the calendar when scrolling (v9.1 bug).
        for (var r = 0; r * 7 < cells.length; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child:
                        (r * 7 + c < cells.length && cells[r * 7 + c] != null)
                            ? _dayCell(context, cells[r * 7 + c]!, now)
                            : const SizedBox.shrink(),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _dayCell(BuildContext context, DateTime day, DateTime now) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final total = dayTotals[day.day] ?? 0;
    final isSelected = day.year == selected.year &&
        day.month == selected.month &&
        day.day == selected.day;
    final isToday =
        day.year == now.year && day.month == now.month && day.day == now.day;
    return PressScale(
      onTap: () {
        tapHaptic();
        onDaySelected(day);
      },
      child: AnimatedScale(
        scale: isSelected ? 1.06 : 1.0,
        duration: K.fast,
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: K.fast,
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: isSelected
                ? ink.forest
                : total > 0
                    ? ink.surface2
                    : DTColorTokens.transparent,
            borderRadius: BorderRadius.circular(DTRadius.sm),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.day}',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: isSelected
                      ? ink.onForest
                      : isToday
                          ? ink.lime
                          : ink.text,
                  fontWeight: isToday ? FontWeight.w900 : null,
                ),
              ),
              Text(
                total > 0 ? '${total.round()}' : '',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: DTFontSize.micro,
                  color: isSelected ? ink.lime : ink.textMuted,
                ),
                maxLines: 1,
                softWrap: false,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: K.margin, vertical: K.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: ink.surface2,
              borderRadius: DTShape.squircle(56),
            ),
            child: AppIcon(icon, size: DTIcon.xl, color: ink.forest),
          ),
          const SizedBox(height: K.s16),
          Text(title.tr, style: theme.textTheme.headlineMedium),
          const SizedBox(height: K.s4),
          Text(body.tr,
              style:
                  theme.textTheme.bodyMedium?.copyWith(color: ink.textMuted)),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: K.s16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: ink.primary,
                foregroundColor: ink.onPrimary,
                shape:
                    const RoundedRectangleBorder(borderRadius: DTShape.button),
                padding: const EdgeInsets.symmetric(
                    horizontal: DTSpacing.xl, vertical: 14),
              ),
              onPressed: onAction,
              child: Text(actionLabel!.tr),
            ),
          ],
        ],
      ),
    );
  }
}

/// Segmented control (wallet, theme, debt direction).
class Segmented<T> extends StatelessWidget {
  final List<({T value, String label})> options;
  final T selected;
  final ValueChanged<T> onChanged;
  const Segmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(DTSpacing.xs),
      decoration: BoxDecoration(
        color: ink.surface2,
        borderRadius: DTShape.segmentedTrack,
      ),
      child: Row(
        children: [
          for (final o in options)
            Expanded(
              child: PressScale(
                onTap: () {
                  tapHaptic();
                  onChanged(o.value);
                },
                child: AnimatedContainer(
                  duration: K.fast,
                  curve: K.spring,
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                  decoration: BoxDecoration(
                    color: o.value == selected
                        ? ink.forest
                        : DTColorTokens.transparent,
                    borderRadius: DTShape.segmentedThumb,
                  ),
                  alignment: Alignment.center,
                  // Equal-width segments (Expanded above); label is
                  // ALWAYS one line — FittedBox shrinks long labels
                  // ('Immediately'.tr) instead of wrapping/breaking.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      o.label.tr,
                      maxLines: 1,
                      softWrap: false,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontSize: DTFontSize.bodySm,
                        fontWeight:
                            o.value == selected ? FontWeight.w800 : null,
                        color:
                            o.value == selected ? ink.onForest : ink.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Profile picture avatar: uploaded image if set, else initial.
/// Crop (zoom + pan) from the customizer is applied here.
class ProfileAvatar extends StatelessWidget {
  final String base64;
  final String name;
  final double size;
  final double scale;
  final double dx;
  final double dy;
  const ProfileAvatar(
      {super.key,
      required this.base64,
      required this.name,
      this.size = 46,
      this.scale = 1,
      this.dx = 0,
      this.dy = 0});

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    Widget child;
    if (base64.isNotEmpty) {
      try {
        child = Transform.translate(
          offset: Offset(dx * size * 0.35, dy * size * 0.35),
          child: Transform.scale(
            scale: scale,
            child: Image.memory(base64Decode(base64),
                width: size, height: size, fit: BoxFit.cover),
          ),
        );
      } catch (_) {
        child = _initial(context, ink);
      }
    } else {
      child = _initial(context, ink);
    }
    return ClipRRect(
      borderRadius: DTShape.avatar,
      child: SizedBox(width: size, height: size, child: child),
    );
  }

  Widget _initial(BuildContext context, InkTone ink) => Container(
        color: ink.lime,
        alignment: Alignment.center,
        child: Text(
          name.isEmpty ? 'S' : name[0].toUpperCase(),
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(color: ink.onLime),
        ),
      );
}

/// Profile picture customization ONLY (v10.3.1, Salman
/// supersede): tapping the profile pic opens this — change,
/// remove, zoom/pan crop — NOT Settings. Settings lives in
/// the floating menu now.
Future<void> showProfilePicCustomizer(BuildContext context, Store store) async {
  const channel = MethodChannel('khoroch/profile_pic');
  var scale = store.profilePicScale;
  var dx = store.profilePicDx;
  var dy = store.profilePicDy;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: InkTone.of(context).surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(DTRadius.xl)),
    ),
    builder: (context) => StatefulBuilder(
      builder: (context, setLocal) {
        final ink = InkTone.of(context);
        final theme = Theme.of(context);
        Future<void> pick() async {
          try {
            final bytes = await channel.invokeMethod<Uint8List>('pickImage');
            if (bytes == null || bytes.isEmpty) return;
            await store.setProfilePic(base64Encode(bytes));
            scale = 1;
            dx = 0;
            dy = 0;
            await store.setProfilePicCrop(1, 0, 0);
            setLocal(() {});
          } catch (_) {
            if (context.mounted) {
              showBakshoToast(context, 'Upload failed — try again'.tr);
            }
          }
        }

        return SafeArea(
          child: Padding(
            padding:
                const EdgeInsets.fromLTRB(K.margin, K.s20, K.margin, K.s20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Profile picture'.tr, style: theme.textTheme.titleLarge),
                const SizedBox(height: DTSpacing.lg),
                Center(
                  child: GestureDetector(
                    key: const ValueKey('profile-crop-preview'),
                    onPanUpdate: (d) => setLocal(() {
                      dx = (dx + d.delta.dx / 90).clamp(-1, 1);
                      dy = (dy + d.delta.dy / 90).clamp(-1, 1);
                    }),
                    child: ProfileAvatar(
                      base64: store.profilePicBase64,
                      name: store.userName,
                      size: 160,
                      scale: scale,
                      dx: dx,
                      dy: dy,
                    ),
                  ),
                ),
                if (store.profilePicBase64.isNotEmpty) ...[
                  const SizedBox(height: DTSpacing.md),
                  Row(
                    children: [
                      Text('Zoom'.tr, style: theme.textTheme.labelLarge),
                      Expanded(
                        child: Slider(
                          key: const ValueKey('profile-crop-zoom'),
                          value: scale,
                          min: 1,
                          max: 2.5,
                          activeColor: ink.lime,
                          onChanged: (v) => setLocal(() => scale = v),
                        ),
                      ),
                    ],
                  ),
                  Text('Drag the photo to position it.'.tr,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: ink.textMuted)),
                ],
                const SizedBox(height: DTSpacing.lg),
                PressScale(
                  onTap: pick,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                        color: ink.lime, borderRadius: DTShape.button),
                    alignment: Alignment.center,
                    child: Text(
                        store.profilePicBase64.isEmpty
                            ? 'Choose photo'.tr
                            : 'Change photo'.tr,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(color: ink.onLime)),
                  ),
                ),
                const SizedBox(height: DTSpacing.sm),
                Row(
                  children: [
                    if (store.profilePicBase64.isNotEmpty)
                      Expanded(
                        child: PressScale(
                          onTap: () async {
                            await store.setProfilePic('');
                            await store.setProfilePicCrop(1, 0, 0);
                            if (context.mounted) Navigator.of(context).pop();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                                color: ink.surface2,
                                borderRadius: DTShape.button),
                            alignment: Alignment.center,
                            child: Text('Remove'.tr,
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(color: ink.danger)),
                          ),
                        ),
                      ),
                    if (store.profilePicBase64.isNotEmpty)
                      const SizedBox(width: K.s12),
                    Expanded(
                      child: PressScale(
                        key: const ValueKey('profile-crop-save'),
                        onTap: () async {
                          await store.setProfilePicCrop(scale, dx, dy);
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                              color: ink.forest, borderRadius: DTShape.button),
                          alignment: Alignment.center,
                          child: Text('Save'.tr,
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(color: ink.onForest)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
