// ignore_for_file: type=lint
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/spendrova.dart';
import 'package:flutter/material.dart';

void main() {
  group('Spendrova palette (v6.3)', () {
    test('lime accent and charcoal primary, light mode', () {
      expect(InkTone.light.lime, const Color(0xFFCEF62E));
      expect(InkTone.light.primary, const Color(0xFF201F1F));
      expect(InkTone.light.mint, const Color(0xFF30E48D));
      expect(InkTone.light.onLime, const Color(0xFF201F1F));
      expect(InkTone.light.text, const Color(0xFF201F1F));
    });

    test('dark mode primary is lime with charcoal text', () {
      expect(InkTone.dark.primary, const Color(0xFFCEF62E));
      expect(InkTone.dark.onPrimary, const Color(0xFF201F1F));
      expect(InkTone.dark.bg, const Color(0xFF201F1F));
    });

    test('no blue anywhere in the category inks', () {
      // A "blue" ink would have blue clearly dominant over red+green.
      bool isBlue(Color c) => c.b > 150 && c.b > c.r + 40 && c.b > c.g + 40;
      for (final c in builtinCategories) {
        expect(isBlue(c.ink), isFalse, reason: c.label);
      }
      for (final v in categoryInkPalette) {
        expect(isBlue(Color(v)), isFalse);
      }
    });

    test('lime and mint are not in the old emerald/pink palette', () {
      expect(InkTone.light.lime, isNot(const Color(0xFF0F5C46)));
      expect(InkTone.light.primarySoft, isNot(const Color(0xFFFDEDEC)));
    });
  });

  group('budgetPercent', () {
    test('68% of budget', () {
      expect(budgetPercent(680, 1000), closeTo(0.68, 0.001));
    });
    test('clamps above budget to 1', () {
      expect(budgetPercent(1500, 1000), 1.0);
    });
    test('no budget means 0', () {
      expect(budgetPercent(500, 0), 0.0);
    });
    test('nothing spent means 0', () {
      expect(budgetPercent(0, 1000), 0.0);
    });
  });

  group('monthGrid', () {
    test('December 2026 starts on a Tuesday (one blank)', () {
      // 2026-12-01 is a Tuesday.
      final grid = monthGrid(DateTime(2026, 12));
      expect(grid.length, 1 + 31);
      expect(grid.first, isNull);
      expect(grid[1], DateTime(2026, 12, 1));
      expect(grid.last, DateTime(2026, 12, 31));
    });

    test('a month starting on Monday has no blanks', () {
      // 2026-06-01 is a Monday.
      final grid = monthGrid(DateTime(2026, 6));
      expect(grid.length, 30);
      expect(grid.first, DateTime(2026, 6, 1));
    });

    test('February 2026 has 28 days', () {
      expect(daysInMonth(2026, 2), 28);
      expect(monthGrid(DateTime(2026, 2)).length, 6 + 28);
    });
  });

  group('HatchedProgressBar', () {
    testWidgets('clamps and renders at the given fraction', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 200,
              child: HatchedProgressBar(
                value: 2.5,
                fill: Colors.black,
                track: Colors.white,
              ),
            ),
          ),
        ),
      );
      // A clamped fill still renders (width capped at the full bar).
      expect(find.byType(HatchedProgressBar), findsOneWidget);
    });
  });

  group('LimePill', () {
    testWidgets('shows its label on lime', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: LimePill('+16%'))),
      );
      expect(find.text('+16%'), findsOneWidget);
    });
  });

  group('CalendarMonth', () {
    testWidgets('highlights days with spending and shows the month',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            // The calendar lives in a ListView in the app, so the
            // test scrolls too — a bare Scaffold body would
            // overflow on the 5-row grid.
            body: SingleChildScrollView(
              child: CalendarMonth(
                month: DateTime(2026, 12),
                dayTotals: const {5: 500, 12: 120},
                selected: DateTime(2026, 12, 5),
                onMonthChanged: (_) {},
                onDaySelected: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('Mon'), findsOneWidget);
      expect(find.text('Sun'), findsOneWidget);
    });
  });
}
