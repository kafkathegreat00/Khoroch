// ignore_for_file: type=lint
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khoroch/models/expense.dart';
import 'package:khoroch/pages/home_page.dart';
import 'package:khoroch/services/store.dart';
import 'package:khoroch/theme/tokens.dart';
import 'package:khoroch/widgets/motion.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Khoroch v6.2 — the minimal, typographical homepage.
/// Pins what Salman asked for after testing v6.1: the homepage is
/// clean typography only (greeting, big month total, a few summary
/// lines, a simple recent list), the AI is one small icon button
/// that springs open and collapses, and the motion is real iOS
/// spring throughout — never linear, never generic ease-in-out.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Store> freshStore({int expenses = 0}) async {
    SharedPreferences.setMockInitialValues({});
    final store = Store();
    await store.load();
    final now = DateTime.now();
    store.expenses = [
      for (var i = 0; i < expenses; i++)
        Expense(
          id: 'e$i',
          amount: (i + 1) * 50.0,
          categoryId: 'food',
          note: 'Cha ${i + 1}',
          date: now.subtract(Duration(days: i)),
          createdAt: now,
        ),
    ];
    return store;
  }

  Widget app(Store store) => MaterialApp(
        theme: khorochTheme(Brightness.light),
        home: HomePage(store: store),
      );

  group('minimal homepage structure', () {
    testWidgets('greeting, total, summary lines, recent — nothing else',
        (tester) async {
      final store = await freshStore(expenses: 2);
      await tester.pumpWidget(app(store));
      await tester.pumpAndSettle();

      // The typography: greeting + big month total. (The total
      // '৳150' also appears in the This week summary line.)
      expect(find.textContaining('Good'), findsOneWidget);
      expect(find.text('৳150'), findsNWidgets(2));
      expect(tester.widget<Text>(find.text('৳150').first).style?.fontSize, 34);
      // A few clean summary lines, no "Summary" card header.
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('This week'), findsOneWidget);
      expect(find.text('Safe to spend per day'), findsOneWidget);
      expect(find.text('SUMMARY'), findsNothing);
      // Recent list with its header.
      expect(find.text('RECENT'), findsOneWidget);
      expect(find.text('Cha 1'), findsOneWidget);
      // The clutter is gone: no search, no filter chips, no big
      // AI composer card sitting on the homepage.
      expect(find.text('Search expenses'), findsNothing);
      expect(find.text('ADD WITH AI'), findsNothing);
      expect(find.text('EXPENSES'), findsNothing);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('sections arrive in order: hero, summary, recent',
        (tester) async {
      final store = await freshStore(expenses: 1);
      await tester.pumpWidget(app(store));
      await tester.pumpAndSettle();

      final totalY = tester.getCenter(find.text('৳50').first).dy;
      final todayY = tester.getCenter(find.text('Today')).dy;
      final recentY = tester.getCenter(find.text('RECENT')).dy;
      expect(totalY, lessThan(todayY));
      expect(todayY, lessThan(recentY));
    });

    testWidgets('See all springs the rest of the list open', (tester) async {
      final store = await freshStore(expenses: 8);
      await tester.pumpWidget(app(store));
      await tester.pumpAndSettle();

      // Six recent rows, the rest hidden.
      expect(find.text('Cha 6'), findsOneWidget);
      expect(find.text('Cha 7'), findsNothing);
      expect(find.text('See all'), findsOneWidget);

      await tester.tap(find.text('See all'));
      await tester.pumpAndSettle();

      expect(find.text('Cha 7'), findsOneWidget);
      expect(find.text('Cha 8'), findsOneWidget);
      expect(find.text('Show less'), findsOneWidget);
    });
  });

  group('AI is one small icon button', () {
    testWidgets('composer hidden until the sparkles is tapped, then collapses',
        (tester) async {
      final store = await freshStore();
      await tester.pumpWidget(app(store));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNothing);
      expect(find.byIcon(CupertinoIcons.sparkles), findsOneWidget);

      await tester.tap(find.byIcon(CupertinoIcons.sparkles));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
      expect(find.textContaining('Type in Bangla'), findsOneWidget);

      // Tap the AppBar sparkles again — the composer collapses.
      // (The composer's own sparkles icon is decorative, so find
      // the AppBar one explicitly.)
      final appBarSparkles = find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(CupertinoIcons.sparkles),
      );
      expect(appBarSparkles, findsOneWidget);
      await tester.tap(appBarSparkles);
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNothing);
    });
  });

  group('iOS spring motion', () {
    testWidgets('AnimatedTaka counts up from the previous value, not zero',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AnimatedTaka(
              value: 100,
              format: _plain,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('100'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AnimatedTaka(
              value: 200,
              format: _plain,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      final mid = int.parse(tester.widget<Text>(find.byType(Text)).data!);
      expect(mid, greaterThan(100));
      expect(mid, lessThan(200));

      await tester.pumpAndSettle();
      expect(find.text('200'), findsOneWidget);
    });

    testWidgets('SpringFadeIn settles fully visible', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SpringFadeIn(
              delay: Duration(milliseconds: 50),
              child: Text('hello'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('hello'), findsOneWidget);
      final fade =
          tester.widget<FadeTransition>(find.byType(FadeTransition).first);
      expect(fade.opacity.value, 1.0);
    });

    test('the spring curve overshoots like an iOS spring', () {
      // Mid-flight the spring passes its rest value, then settles.
      expect(K.spring.transform(0.5), greaterThan(0.5));
      expect(K.spring.transform(1.0), 1.0);
      expect(K.spring.transform(0.0), 0.0);
    });
  });
}

String _plain(double v) => v.round().toString();
