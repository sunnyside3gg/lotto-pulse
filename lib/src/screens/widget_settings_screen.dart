import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/lottery_models.dart';
import '../state/lottery_store.dart';
import '../theme/app_theme.dart';
import '../widgets/home_widget_preview.dart';
import 'game_detail_screen.dart';

/// Studio for customizing, previewing, syncing, and pinning the native Android
/// home-screen widget, plus app preferences.
class WidgetSettingsScreen extends StatefulWidget {
  const WidgetSettingsScreen({super.key});

  @override
  State<WidgetSettingsScreen> createState() => _WidgetSettingsScreenState();
}

class _WidgetSettingsScreenState extends State<WidgetSettingsScreen> {
  bool _syncing = false;
  bool _pinning = false;

  Future<void> _syncNow(LotteryStore store) async {
    setState(() => _syncing = true);
    final ok = await store.syncWidgetNow();
    if (!mounted) return;
    setState(() => _syncing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Home-screen widget synced with latest data!'
              : 'Saved widget data locally. Pin on Android to see live updates.',
        ),
      ),
    );
  }

  Future<void> _pinWidget(LotteryStore store) async {
    setState(() => _pinning = true);
    final ok = await store.pinWidgetToHomeScreen();
    if (!mounted) return;
    setState(() => _pinning = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Pin request sent! Confirm on your Android home screen.'
              : 'Direct pinning is not supported by this launcher. Long-press your Android home screen and add LottoPulse from Widgets.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LotteryStore>();
    final theme = Theme.of(context);
    final palette = context.lottoPalette;
    final payload = store.buildWidgetPayload();

    final (sourceLabel, sourceColor, sourceDesc) = switch (store.dataSourceMode) {
      DataSourceMode.live => (
        'Live API Feed',
        palette.success,
        'Connected to live lottery draw feeds.',
      ),
      DataSourceMode.cached => (
        'Cached Snapshot',
        palette.gold,
        'Showing the most recently cached draw data.',
      ),
      DataSourceMode.simulated => (
        'Simulated Preview',
        const Color(0xFF6366F1),
        'Using offline fallback data until live sync succeeds.',
      ),
    };

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          children: [
            Text(
              'Home Widget',
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 2),
            Text(
              'Live preview & Android launcher controls',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: palette.mutedText,
              ),
            ),
            const SizedBox(height: 18),
            // Mini Android phone-wallpaper backdrop containing the live widget preview.
            _PhoneWallpaperBackdrop(
              child: HomeWidgetPreview(
                payload: payload,
                isRefreshing: store.isRefreshing || _syncing,
                onTapRefresh: () async {
                  await store.refreshGame(payload.gameId);
                  await store.syncWidgetNow();
                },
                onTapCard: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GameDetailScreen(gameId: payload.gameId),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            // Sync & Pin action buttons.
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _syncing ? null : () => _syncNow(store),
                    icon: _syncing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_rounded, size: 18),
                    label: const Text('Sync Widget Now'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pinning ? null : () => _pinWidget(store),
                    icon: const Icon(Icons.add_to_home_screen_rounded, size: 18),
                    label: const Text('Pin to Home'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Pinned game selector card.
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.push_pin_rounded,
                          size: 19,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Pinned Game',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Choose which lottery appears on your Android home screen widget.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.mutedText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: store.games.map((game) {
                        final selected = game.id == store.pinnedWidgetGameId;
                        final accent = AppTheme.parseHexColor(game.accentHex);
                        return ChoiceChip(
                          selected: selected,
                          avatar: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          label: Text(game.name),
                          onSelected: (_) => store.setPinnedWidgetGame(game.id),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Data source & sync status card.
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.cloud_done_outlined,
                          size: 19,
                          color: sourceColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Data Source & Sync',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: sourceColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            sourceLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: sourceColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      sourceDesc,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: palette.mutedText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 15,
                          color: palette.mutedText,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            store.formattedLastRefreshed,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.mutedText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: store.isRefreshing
                              ? null
                              : store.refreshAll,
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Refresh'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Android setup guide card.
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.phone_android_rounded,
                          size: 19,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Android Widget Setup',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const _SetupStep(
                      number: '1',
                      text:
                          'Long-press any empty space on your Android home screen.',
                    ),
                    const SizedBox(height: 10),
                    const _SetupStep(
                      number: '2',
                      text: 'Tap Widgets and scroll to LottoPulse.',
                    ),
                    const SizedBox(height: 10),
                    const _SetupStep(
                      number: '3',
                      text:
                          'Drag the LottoPulse card onto your home screen and resize if desired.',
                    ),
                    const SizedBox(height: 10),
                    const _SetupStep(
                      number: '4',
                      text:
                          'Tap the refresh button to pull draws, or tap the card to open details.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // App preferences card.
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
                    child: Text(
                      'App Preferences',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SwitchListTile(
                    secondary: Icon(
                      store.darkModeEnabled
                          ? Icons.dark_mode_rounded
                          : Icons.light_mode_rounded,
                    ),
                    title: const Text('Dark Mode'),
                    subtitle: const Text('Midnight navy obsidian palette'),
                    value: store.darkModeEnabled,
                    onChanged: store.setDarkMode,
                  ),
                  Divider(height: 1, color: palette.cardBorder),
                  SwitchListTile(
                    secondary: Icon(
                      store.notificationsEnabled
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_off_outlined,
                    ),
                    title: const Text('Draw Notifications'),
                    subtitle: const Text('Alerts for jackpots & winning matches'),
                    value: store.notificationsEnabled,
                    onChanged: store.setNotificationsEnabled,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhoneWallpaperBackdrop extends StatelessWidget {
  const _PhoneWallpaperBackdrop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0A1F2E),
            Color(0xFF0F2F36),
            Color(0xFF141E30),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.20),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -30,
            left: -20,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.darkPrimary.withValues(alpha: 0.24),
                    AppTheme.darkPrimary.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -36,
            right: -14,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.goldDark.withValues(alpha: 0.18),
                    AppTheme.goldDark.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Column(
            children: [
              // Subtle mock launcher status/time bar.
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 6, 12),
                child: Row(
                  children: [
                    Text(
                      'HOME SCREEN PREVIEW',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: Colors.white.withValues(alpha: 0.56),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.wifi_rounded,
                      size: 13,
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.battery_5_bar_rounded,
                      size: 13,
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                  ],
                ),
              ),
              child,
              const SizedBox(height: 14),
              // Subtle dock silhouette.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(4, (i) {
                  return Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      const [
                        Icons.call_rounded,
                        Icons.chat_bubble_rounded,
                        Icons.public_rounded,
                        Icons.photo_camera_rounded,
                      ][i],
                      size: 16,
                      color: Colors.white.withValues(alpha: 0.36),
                    ),
                  );
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SetupStep extends StatelessWidget {
  const _SetupStep({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.lottoPalette;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: palette.successContainer,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: palette.onSuccessContainer,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.88),
            ),
          ),
        ),
      ],
    );
  }
}
