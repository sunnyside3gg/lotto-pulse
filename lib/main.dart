import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'src/screens/home_shell.dart';
import 'src/state/lottery_store.dart';
import 'src/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = LotteryStore();
  await store.initialize();
  runApp(LottoPulseApp(store: store));
}

/// Root widget for the LottoPulse mobile lottery tracking app.
class LottoPulseApp extends StatelessWidget {
  const LottoPulseApp({super.key, required this.store});

  final LotteryStore store;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<LotteryStore>.value(
      value: store,
      child: Consumer<LotteryStore>(
        builder: (context, store, _) {
          return MaterialApp(
            title: 'LottoPulse',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: store.darkModeEnabled ? ThemeMode.dark : ThemeMode.light,
            home: const HomeShell(),
          );
        },
      ),
    );
  }
}
