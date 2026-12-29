import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/lottery_store.dart';
import '../theme/app_theme.dart';
import 'game_detail_screen.dart';
import 'results_screen.dart';
import 'stats_screen.dart';
import 'tickets_screen.dart';
import 'widget_settings_screen.dart';

/// Root navigation shell hosting LottoPulse's 4 tabs and handling widget
/// deep-link navigation to [GameDetailScreen].
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  bool _handlingDeepLink = false;

  static const _screens = <Widget>[
    ResultsScreen(),
    TicketsScreen(),
    StatsScreen(),
    WidgetSettingsScreen(),
  ];

  void _scheduleDeepLinkIfNeeded(LotteryStore store) {
    final targetGameId = store.pendingDeepLinkGameId;
    if (targetGameId == null || _handlingDeepLink) return;

    _handlingDeepLink = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _handlingDeepLink = false;
        return;
      }
      store.consumeDeepLink();
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => GameDetailScreen(gameId: targetGameId),
        ),
      );
      _handlingDeepLink = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LotteryStore>();
    final palette = context.lottoPalette;
    final winCount = store.winningTicketsCount;

    _scheduleDeepLinkIfNeeded(store);

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: palette.cardBorder),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            if (_selectedIndex != index) {
              setState(() => _selectedIndex = index);
            }
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Results',
            ),
            NavigationDestination(
              icon: _TicketsTabIcon(
                icon: Icons.confirmation_number_outlined,
                winCount: winCount,
              ),
              selectedIcon: _TicketsTabIcon(
                icon: Icons.confirmation_number_rounded,
                winCount: winCount,
              ),
              label: 'Tickets',
            ),
            const NavigationDestination(
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(Icons.insights_rounded),
              label: 'Stats',
            ),
            const NavigationDestination(
              icon: Icon(Icons.widgets_outlined),
              selectedIcon: Icon(Icons.widgets_rounded),
              label: 'Widget',
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketsTabIcon extends StatelessWidget {
  const _TicketsTabIcon({required this.icon, required this.winCount});

  final IconData icon;
  final int winCount;

  @override
  Widget build(BuildContext context) {
    if (winCount <= 0) return Icon(icon);
    return Badge(
      backgroundColor: context.lottoPalette.goldStrong,
      textColor: const Color(0xFF1F1600),
      label: Text(
        '$winCount',
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      child: Icon(icon),
    );
  }
}
