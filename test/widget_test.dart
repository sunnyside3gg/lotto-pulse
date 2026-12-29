import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lotto_pulse/main.dart';
import 'package:lotto_pulse/src/state/lottery_store.dart';

void main() {
  testWidgets('LottoPulseApp renders HomeShell smoke test', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = LotteryStore();
    await store.initialize();

    await tester.pumpWidget(LottoPulseApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('LottoPulse'), findsOneWidget);
    expect(find.text('Results'), findsOneWidget);
  });
}
