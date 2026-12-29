import 'package:flutter_test/flutter_test.dart';
import 'package:lotto_pulse/src/screens/game_detail_screen.dart';
import 'package:lotto_pulse/src/screens/home_shell.dart';
import 'package:lotto_pulse/src/state/lottery_store.dart';
import 'package:lotto_pulse/src/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<LotteryStore> _createStore() async {
  SharedPreferences.setMockInitialValues({});
  final store = LotteryStore();
  await store.initialize();
  return store;
}

Widget _buildTestApp(LotteryStore store) {
  return ChangeNotifierProvider<LotteryStore>.value(
    value: store,
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      home: const HomeShell(),
    ),
  );
}

void main() {
  testWidgets('HomeShell renders 4 tabs and switches between them', (
    WidgetTester tester,
  ) async {
    final store = (await tester.runAsync(_createStore))!;
    await tester.pumpWidget(_buildTestApp(store));
    await tester.pumpAndSettle();

    final navBar = find.byType(NavigationBar);

    // Results tab visible initially.
    expect(find.text('LottoPulse'), findsOneWidget);
    expect(find.text('All Jackpots'), findsOneWidget);
    expect(
      find.descendant(of: navBar, matching: find.text('Results')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: navBar, matching: find.text('Tickets')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: navBar, matching: find.text('Stats')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: navBar, matching: find.text('Widget')),
      findsOneWidget,
    );

    // Switch to Tickets tab.
    await tester.tap(find.descendant(of: navBar, matching: find.text('Tickets')));
    await tester.pumpAndSettle();
    expect(find.text('My Tickets'), findsOneWidget);
    expect(find.text('Add Ticket'), findsOneWidget);

    // Switch to Stats tab.
    await tester.tap(find.descendant(of: navBar, matching: find.text('Stats')));
    await tester.pumpAndSettle();
    expect(find.text('Number Analytics'), findsOneWidget);
    expect(find.text('Distribution Splits'), findsOneWidget);
    expect(find.text('Hot Numbers'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Cold Numbers'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Cold Numbers'), findsOneWidget);

    // Switch to Widget tab.
    await tester.tap(find.descendant(of: navBar, matching: find.text('Widget')));
    await tester.pumpAndSettle();
    expect(find.text('Home Widget'), findsOneWidget);
    expect(find.text('Sync Widget Now'), findsOneWidget);
  });

  testWidgets('Tapping a game card opens GameDetailScreen', (
    WidgetTester tester,
  ) async {
    final store = (await tester.runAsync(_createStore))!;
    await tester.pumpWidget(_buildTestApp(store));
    await tester.pumpAndSettle();

    final firstGame = store.games.first;
    await tester.tap(find.text(firstGame.name).first);
    await tester.pumpAndSettle();

    expect(find.byType(GameDetailScreen), findsOneWidget);
    expect(find.text('ESTIMATED JACKPOT'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Draw History'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Draw History'), findsOneWidget);
  });

  testWidgets('Add Ticket button opens picker sheet and Quick Pick enables save', (
    WidgetTester tester,
  ) async {
    final store = (await tester.runAsync(_createStore))!;
    await tester.pumpWidget(_buildTestApp(store));
    await tester.pumpAndSettle();

    // Navigate to Tickets tab.
    await tester.tap(find.text('Tickets'));
    await tester.pumpAndSettle();

    // Open AddTicketSheet via FAB.
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Add Ticket'));
    await tester.pumpAndSettle();

    expect(find.text('Pick your numbers or tap Quick Pick'), findsOneWidget);
    expect(find.text('Quick Pick'), findsOneWidget);

    // Generate a quick pick and verify Save Ticket becomes enabled.
    await tester.tap(find.text('Quick Pick'));
    await tester.pumpAndSettle();

    expect(find.text('Save Ticket'), findsOneWidget);
    final beforeCount = store.tickets.length;

    await tester.tap(find.text('Save Ticket'));
    await tester.pumpAndSettle();

    expect(store.tickets.length, beforeCount + 1);
  });

  testWidgets('Results region filter chips filter displayed games', (
    WidgetTester tester,
  ) async {
    final store = (await tester.runAsync(_createStore))!;
    await tester.pumpWidget(_buildTestApp(store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('PH PCSO'));
    await tester.pumpAndSettle();

    final phCount = store.games.where((g) => g.isPhilippines).length;
    expect(find.text('$phCount games'), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('${store.games.length} games'), findsOneWidget);
  });
}
