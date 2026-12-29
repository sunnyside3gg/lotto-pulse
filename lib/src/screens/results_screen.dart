import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/lottery_models.dart';
import '../state/lottery_store.dart';
import '../theme/app_theme.dart';
import '../widgets/jackpot_card.dart';
import 'game_detail_screen.dart';

/// Main dashboard displaying pinned hero jackpot, live data status pill,
/// region filter chips, and scrollable game cards.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  LotteryRegionFilter _activeFilter = LotteryRegionFilter.all;

  void _openGame(BuildContext context, String gameId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameDetailScreen(gameId: gameId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LotteryStore>();
    final theme = Theme.of(context);
    final palette = context.lottoPalette;
    final pinnedGame = store.gameById(store.pinnedWidgetGameId) ??
        (store.games.isNotEmpty ? store.games.first : null);
    final filteredGames = store.filteredGames(_activeFilter);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: store.refreshAll,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Brand header + source pill + refresh button.
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  theme.colorScheme.primary,
                                  palette.gold,
                                ],
                              ),
                            ),
                            child: const Icon(
                              Icons.radar_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'LottoPulse',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                Text(
                                  store.formattedLastRefreshed,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: palette.mutedText,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _SourceStatusPill(mode: store.dataSourceMode),
                          const SizedBox(width: 4),
                          IconButton(
                            tooltip: 'Refresh results',
                            onPressed: store.isRefreshing
                                ? null
                                : store.refreshAll,
                            icon: store.isRefreshing
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: theme.colorScheme.primary,
                                    ),
                                  )
                                : const Icon(Icons.refresh_rounded),
                          ),
                        ],
                      ),
                      if (store.lastError != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: theme.colorScheme.onErrorContainer,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  store.lastError!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onErrorContainer,
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: store.clearError,
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              // Featured Hero Card (pinned widget game).
              if (pinnedGame != null)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 18),
                  sliver: SliverToBoxAdapter(
                    child: JackpotCard(
                      game: pinnedGame,
                      latestDraw: store.getLatestDraw(pinnedGame.id),
                      isFavorite: store.favoriteGameIds.contains(pinnedGame.id),
                      isPinned: true,
                      isHero: true,
                      onTap: () => _openGame(context, pinnedGame.id),
                      onToggleFavorite: () =>
                          store.toggleFavoriteGame(pinnedGame.id),
                    ),
                  ),
                ),
              // Filter chips header.
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'All Jackpots',
                            style: theme.textTheme.titleLarge,
                          ),
                          const Spacer(),
                          Text(
                            '${filteredGames.length} games',
                            style: AppTheme.tabular(
                              theme.textTheme.labelMedium?.copyWith(
                                color: palette.mutedText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildFilterChip(
                              filter: LotteryRegionFilter.all,
                              label: 'All',
                            ),
                            const SizedBox(width: 8),
                            _buildFilterChip(
                              filter: LotteryRegionFilter.favorites,
                              label: 'Favorites',
                              icon: Icons.star_rounded,
                            ),
                            const SizedBox(width: 8),
                            _buildFilterChip(
                              filter: LotteryRegionFilter.international,
                              label: 'US & EU',
                            ),
                            const SizedBox(width: 8),
                            _buildFilterChip(
                              filter: LotteryRegionFilter.philippines,
                              label: 'PH PCSO',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Game cards list.
              if (filteredGames.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.star_outline_rounded,
                              size: 36,
                              color: palette.mutedText,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _activeFilter == LotteryRegionFilter.favorites
                                  ? 'No favorite games yet'
                                  : 'No games match this filter',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _activeFilter == LotteryRegionFilter.favorites
                                  ? 'Tap the star icon on any jackpot card to pin it to your favorites.'
                                  : 'Try selecting All to view all tracked draws.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: palette.mutedText,
                              ),
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton(
                              onPressed: () => setState(
                                () => _activeFilter = LotteryRegionFilter.all,
                              ),
                              child: const Text('Show All Games'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  sliver: SliverList.separated(
                    itemCount: filteredGames.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final game = filteredGames[index];
                      return JackpotCard(
                        game: game,
                        latestDraw: store.getLatestDraw(game.id),
                        isFavorite: store.favoriteGameIds.contains(game.id),
                        isPinned: store.pinnedWidgetGameId == game.id,
                        onTap: () => _openGame(context, game.id),
                        onToggleFavorite: () =>
                            store.toggleFavoriteGame(game.id),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required LotteryRegionFilter filter,
    required String label,
    IconData? icon,
  }) {
    final selected = _activeFilter == filter;
    final palette = context.lottoPalette;
    return FilterChip(
      selected: selected,
      label: Text(label),
      avatar: icon != null
          ? Icon(
              icon,
              size: 16,
              color: selected ? palette.goldStrong : palette.mutedText,
            )
          : null,
      onSelected: (_) => setState(() => _activeFilter = filter),
    );
  }
}

class _SourceStatusPill extends StatelessWidget {
  const _SourceStatusPill({required this.mode});

  final DataSourceMode mode;

  @override
  Widget build(BuildContext context) {
    final palette = context.lottoPalette;
    final (label, color) = switch (mode) {
      DataSourceMode.live => ('Live', palette.success),
      DataSourceMode.cached => ('Cached', palette.gold),
      DataSourceMode.simulated => ('Simulated', const Color(0xFF6366F1)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
