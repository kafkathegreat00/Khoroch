// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/kit.dart';

/// v10.0 MAIN: Salman palette, Anton display, calendar rows
/// (no blank cut-off), no geometric background.
void main() {
  test('exact Salman palette', () {
    const l = DTColorTokens.light;
    expect(l.hero, const Color(0xFF111827)); // Charcoal header
    expect(l.ink, const Color(0xFF111827)); // Text main
    expect(l.success, const Color(0xFF14B8A6)); // Mint Teal income
    expect(l.accent, const Color(0xFFFB7185)); // Coral Rose expense
    expect(l.bg, const Color(0xFFF9FAFB));
    expect(l.surface, const Color(0xFFFFFFFF));
    expect(l.border, const Color(0xFFE5E7EB));
    expect(l.inkMuted, const Color(0xFF6B7280));
    expect(l.warning, const Color(0xFFF59E0B));
    expect(l.danger, const Color(0xFFE11D48));
    expect(DTBrand.blue, const Color(0xFF3B82F6));
    expect(DTBrand.chart, const [
      Color(0xFF6366F1),
      Color(0xFFF59E0B),
      Color(0xFF14B8A6),
      Color(0xFFFB7185),
      Color(0xFF8B5CF6),
      Color(0xFF64748B),
    ]);
  });

  testWidgets('Anton display/headline/verdict, Inter body', (tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    expect(DTTypography.display(Colors.black).fontFamily, contains('Anton'));
    expect(DTTypography.headline(Colors.black).fontFamily, contains('Anton'));
    expect(
        DTTypography.amountLarge(Colors.black).fontFamily, contains('Anton'));
    expect(DTTypography.body(Colors.black).fontFamily, contains('Inter'));
    expect(DTTypography.amount(Colors.black).fontFamily, contains('Inter'));
  });

  testWidgets('calendar renders all December days in plain rows',
      (tester) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: khorochTheme(Brightness.light),
      home: Scaffold(
        body: SingleChildScrollView(
          child: CalendarMonth(
            month: DateTime(2026, 12),
            dayTotals: const {12: 680},
            selected: DateTime(2026, 12, 12),
            onMonthChanged: (_) {},
            onDaySelected: (_) {},
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    for (final d in ['1', '12', '20', '21', '31']) {
      expect(find.text(d), findsWidgets, reason: 'day $d visible');
    }
    expect(find.text('680'), findsOneWidget);
    // No nested scrollable grid inside the calendar.
    expect(find.byType(GridView), findsNothing);
  });
}
