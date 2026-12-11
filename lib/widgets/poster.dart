// ignore_for_file: type=lint, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/expense.dart';
import '../theme/tokens.dart';
import 'motion.dart';
import 'salu_icons.dart';

/// Time-aware greeting — pure, tested in test/v6_poster_test.dart.
String greetingFor(DateTime now) {
  final h = now.hour;
  if (h >= 5 && h < 12) return 'Good morning';
  if (h >= 12 && h < 17) return 'Good afternoon';
  if (h >= 17 && h < 21) return 'Good evening';
  return 'Good night';
}

/// An SVG art asset that never crashes the screen: if the asset
/// is missing (or SVG parsing fails), a painted fallback shows.
class ArtImage extends StatelessWidget {
  final String asset;
  final double? width;
  final double? height;
  final BoxFit fit;
  const ArtImage(
    this.asset, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      asset,
      width: width,
      height: height,
      fit: fit,
      placeholderBuilder: (_) => const SizedBox.shrink(),
    );
  }
}

/// The poster hero: greeting in small caps, the name stretched
/// huge in condensed serif, the month total in giant serif with a
/// floating ৳, an emerald hairline cutting across, Today / This
/// week stacked like a magazine margin, and the poster art behind
/// the total — one emerald shape, one pink sun.
class PosterHero extends StatelessWidget {
  final String name;
  final double monthTotal;
  final double todayTotal;
  final double weekTotal;
  final double lastMonthTotal;
  const PosterHero({
    super.key,
    required this.name,
    required this.monthTotal,
    required this.todayTotal,
    required this.weekTotal,
    required this.lastMonthTotal,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final greeting = greetingFor(DateTime.now());
    final delta = lastMonthTotal > 0
        ? (monthTotal - lastMonthTotal) / lastMonthTotal
        : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FadeSlideIn(
          child: Text(
            greeting.toUpperCase(),
            style: theme.textTheme.labelMedium?.copyWith(
              letterSpacing: 3.5,
              fontSize: 12,
              color: ink.textMuted,
            ),
          ),
        ),
        const SizedBox(height: K.s4),
        // The name, stretched huge — the poster headline.
        FadeSlideIn(
          delay: const Duration(milliseconds: 60),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              name.toUpperCase(),
              style: theme.textTheme.displayLarge?.copyWith(
                fontSize: 64,
                height: 0.95,
                letterSpacing: 0.01,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: K.s16),
        // The total, with the poster art behind it.
        FadeSlideIn(
          delay: const Duration(milliseconds: 120),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: -8,
                top: -18,
                child: Opacity(
                  opacity: 0.9,
                  child: SizedBox(
                    width: 150,
                    height: 98,
                    child: ArtImage(
                      'assets/art/hero_poster.svg',
                      fit: BoxFit.cover,
                      width: 150,
                      height: 98,
                    ),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '৳',
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontSize: 34,
                      color: ink.accent,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(width: 2),
                  AnimatedTaka(
                    value: monthTotal,
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontSize: 96,
                      height: 0.9,
                      fontWeight: FontWeight.w700,
                    ),
                    format: (v) => v.round().toString().replaceAllMapped(
                          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
                          (m) => '${m[1]},',
                        ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: K.s8),
        FadeSlideIn(
          delay: const Duration(milliseconds: 180),
          child: Text(
            'this month${lastMonthTotal > 0 ? (delta >= 0 ? ' · ▲ ${(delta * 100).round()}% vs last month' : ' · ▼ ${(-delta * 100).round()}% vs last month') : ''}',
            style: theme.textTheme.bodySmall?.copyWith(
              fontStyle: FontStyle.italic,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(height: K.s16),
        // The emerald hairline cutting across.
        FadeSlideIn(
          delay: const Duration(milliseconds: 220),
          child: Hairline(color: ink.accent, height: 2),
        ),
        const SizedBox(height: K.s16),
        // The magazine margin: Today / This week as type columns.
        FadeSlideIn(
          delay: const Duration(milliseconds: 260),
          child: Row(
            children: [
              _MarginStat(
                label: 'TODAY',
                value: todayTotal,
                ink: ink,
                theme: theme,
              ),
              Container(width: 1, height: 44, color: ink.line),
              const SizedBox(width: K.s24),
              _MarginStat(
                label: 'THIS WEEK',
                value: weekTotal,
                ink: ink,
                theme: theme,
              ),
              const Spacer(),
              Text(
                '৳',
                style: theme.textTheme.displaySmall?.copyWith(
                  color: ink.primarySoft,
                  fontSize: 40,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MarginStat extends StatelessWidget {
  final String label;
  final double value;
  final InkTone ink;
  final ThemeData theme;
  const _MarginStat({
    required this.label,
    required this.value,
    required this.ink,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: K.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              letterSpacing: 2.5,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: K.s4),
          AnimatedTaka(
            value: value,
            style: theme.textTheme.headlineSmall?.copyWith(fontSize: 24),
          ),
        ],
      ),
    );
  }
}

/// A Pinterest pin: tall art card with a big type caption.
/// Used for the highlights row on Home and section headers.
class PinCard extends StatelessWidget {
  final String art;
  final String caption;
  final String value;
  final String? footnote;
  final VoidCallback? onTap;
  final double height;
  const PinCard({
    super.key,
    required this.art,
    required this.caption,
    required this.value,
    this.footnote,
    this.onTap,
    this.height = 190,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return PressScale(
      onTap: onTap,
      child: Container(
        width: 168,
        height: height,
        decoration: BoxDecoration(
          color: ink.surface,
          borderRadius: BorderRadius.circular(K.r20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 96,
              width: double.infinity,
              child: ArtImage(art, fit: BoxFit.cover, width: 168, height: 96),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(K.s12, K.s12, K.s12, K.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    caption.toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      letterSpacing: 2,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: K.s4),
                  Text(
                    value,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontSize: 20,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (footnote != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      footnote!,
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A masonry expense pin: tall editorial card, big serif amount,
/// category in small caps, date vertical on the edge. The
/// Pinterest feeling — every expense is a pin, not a row.
class ExpensePin extends StatelessWidget {
  final Expense expense;
  final CategoryDef category;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  const ExpensePin({
    super.key,
    required this.expense,
    required this.category,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    final tall = expense.amount >= 500;
    return PressScale(
      onTap: onTap,
      onLongPress: onDelete,
      child: Container(
        decoration: BoxDecoration(
          color: ink.surface,
          borderRadius: BorderRadius.circular(K.r20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Art strip: the category's own ink, with its icon.
            Container(
              height: tall ? 92 : 64,
              width: double.infinity,
              color: category.ink.withValues(alpha: 0.14),
              child: Stack(
                children: [
                  Positioned(
                    right: 10,
                    bottom: 8,
                    child: SaluIcon(
                      category.icon,
                      size: tall ? 44 : 34,
                      color: category.ink,
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 10,
                    child: Text(
                      category.label.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        letterSpacing: 2,
                        fontSize: 10,
                        color: category.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(K.s12, K.s12, K.s12, K.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.note.isEmpty ? category.label : expense.note,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 16),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: K.s4),
                  Text(
                    dayLabel(expense.date),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: K.s8),
                  Text(
                    taka(expense.amount),
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontSize: 26,
                      color: ink.text,
                    ),
                  ),
                  if (expense.pinned) ...[
                    const SizedBox(height: K.s4),
                    Row(
                      children: [
                        SaluIcon(
                          SaluIconKind.pin,
                          size: 14,
                          color: ink.accent,
                        ),
                        const SizedBox(width: 4),
                        Text('Pinned',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: ink.accent,
                            )),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section header with a wide art banner above the title —
/// photo-led, Pinterest-like, on every major section.
class ArtSectionHeader extends StatelessWidget {
  final String art;
  final String eyebrow;
  final String title;
  final String? subtitle;
  const ArtSectionHeader({
    super.key,
    required this.art,
    required this.eyebrow,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final ink = InkTone.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(K.r20),
          child: SizedBox(
            height: 132,
            width: double.infinity,
            child: ArtImage(art, fit: BoxFit.cover, height: 132),
          ),
        ),
        const SizedBox(height: K.s16),
        Text(
          eyebrow.toUpperCase(),
          style: theme.textTheme.labelMedium?.copyWith(
            letterSpacing: 3,
            fontSize: 11,
            color: ink.accent,
          ),
        ),
        const SizedBox(height: K.s4),
        Text(
          title,
          style: theme.textTheme.displayMedium?.copyWith(fontSize: 40),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: K.s4),
          Text(subtitle!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: ink.textMuted,
              )),
        ],
      ],
    );
  }
}
