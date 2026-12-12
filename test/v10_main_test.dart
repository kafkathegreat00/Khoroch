// ignore_for_file: type=lint
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/kit.dart';

/// v10.1 orange/cream/deep espresso, Anton display, calendar rows
/// (no blank cut-off), no geometric background.
void main() {
  test('exact Salman palette', () {
    const l = DTColorTokens.light;
    expect(l.bg, const Color(0xFFFAF3E7)); // cream
    expect(l.surface, const Color(0xFFFFFFFF)); // white card on cream
    expect(l.hero, const Color(0xFF2A1D16)); // deep espresso
    expect(l.ink, const Color(0xFF2A1D16));
    expect(l.accent, const Color(0xFFD96C27)); // orange expense
    expect(l.success, const Color(0xFF66713B)); // olive income
    expect(l.border, const Color(0xFFE8DCC8));
    expect(l.inkMuted, const Color(0xFF7D6B5D));
    expect(l.warning, const Color(0xFFD97706));
    expect(l.danger, const Color(0xFFC2410C));
    expect(DTBrand.cream, const Color(0xFFFAF3E7));
    expect(DTBrand.espresso, const Color(0xFF2A1D16));
    expect(DTBrand.orange, const Color(0xFFD96C27));
    expect(DTBrand.chart, const [
      Color(0xFF4A3220),
      Color(0xFFD96C27),
      Color(0xFF8A6A4A),
      Color(0xFFB45309),
      Color(0xFF7D6B5D),
      Color(0xFFF0A35E),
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
