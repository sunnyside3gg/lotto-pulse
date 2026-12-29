import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/lottery_store.dart';
import '../theme/app_theme.dart';
import '../widgets/lottery_ball.dart';
import 'tickets_screen.dart';

/// Detailed game view with hero jackpot banner, latest draw, quick actions,
/// matching user tickets, and scrollable draw history.
class GameDetailScreen extends StatelessWidget {
  const GameDetailScreen({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LotteryStore>();
    final game = store.gameById(gameId);
    final theme = Theme.of(context);
    final palette = context.lottoPalette;

    if (game == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Game Details')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_off_rounded, size: 42, color: palette.mutedText),
              const SizedBox(height: 12),
              Text('Game not found', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                'This game ("$gameId") is not currently loaded.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.mutedText,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final accent = AppTheme.parseHexColor(game.accentHex);
    final bonusColor = AppTheme.parseHexColor(
      game.bonusHex,
      fallback: AppTheme.goldAccent,
    );
    final isFavorite = store.favoriteGameIds.contains(game.id);
    final isPinned = store.pinnedWidgetGameId == game.id;
    final latestDraw = store.getLatestDraw(game.id);
    final history = store.getDrawHistory(game.id);
    final gameTickets = store.ticketsForGame(game.id);
    final nextDrawFmt = DateFormat('EEE, MMM d · h:mm a');
    final numberFmt = NumberFormat.decimalPattern();

    final heroStart = Color.lerp(const Color(0xFF0A1424), accent, 0.25)!;
    final heroEnd = Color.lerp(const Color(0xFF0D2830), accent, 0.52)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(game.name),
        actions: [
          IconButton(
            tooltip: isFavorite ? 'Remove favorite' : 'Add favorite',
            onPressed: () => store.toggleFavoriteGame(game.id),
            icon: Icon(
              isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: isFavorite ? palette.goldStrong : null,
            ),
          ),
          IconButton(
            tooltip: 'Refresh draw results',
            onPressed: store.isRefreshing
                ? null
                : () => store.refreshGame(game.id),
            icon: store.isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => store.refreshGame(game.id),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            // Hero jackpot banner.
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [heroStart, heroEnd],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.22),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _Pill(label: game.shortName, background: accent),
                      _Pill(
                        label: game.region.toUpperCase(),
                        background: Colors.white.withValues(alpha: 0.16),
                      ),
                      _Pill(
                        label: game.operatorName,
                        background: Colors.white.withValues(alpha: 0.12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'ESTIMATED JACKPOT',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.70),
                      letterSpacing: 0.9,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    game.formattedJackpot,
                    style: AppTheme.tabular(
                      theme.textTheme.displaySmall?.copyWith(
                        color: AppTheme.goldDark,
                        fontSize: 42,
                        fontWeight: FontWeight.w800,
                        height: 1.04,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Wrap(
                      spacing: 18,
                      runSpacing: 10,
                      children: [
                        _BannerMeta(
                          label: 'Next Draw',
                          value: nextDrawFmt.format(game.nextDrawAt),
                        ),
                        _BannerMeta(
                          label: 'Ticket Price',
                          value:
                              '${game.currencySymbol}${game.ticketPrice.toStringAsFixed(game.ticketPrice.truncateToDouble() == game.ticketPrice ? 0 : 2)}',
                        ),
                        _BannerMeta(
                          label: 'Jackpot Odds',
                          value: game.jackpotOdds,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Quick actions bar.
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isPinned
                        ? null
                        : () async {
                            await store.setPinnedWidgetGame(game.id);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${game.name} pinned to home-screen widget!',
                                ),
                              ),
                            );
                          },
                    icon: Icon(
                      isPinned
                          ? Icons.check_circle_rounded
                          : Icons.push_pin_rounded,
                      size: 18,
                    ),
                    label: Text(isPinned ? 'Pinned Widget' : 'Set as Widget'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final pick = store.generateQuickPick(game.id);
                      await store.addTicket(
                        gameId: game.id,
                        mainNumbers: pick.main,
                        bonusNumbers: pick.bonus,
                        label: 'Quick Pick',
                        isQuickPick: true,
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Saved Quick Pick for ${game.name}!',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.bolt_rounded, size: 18),
                    label: const Text('Quick Pick'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Latest draw result card.
            if (latestDraw != null) ...[
              Text('Latest Draw', style: theme.textTheme.titleLarge),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            latestDraw.formattedDrawDate,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          if (latestDraw.multiplier != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: palette.goldContainer,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: palette.gold.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Text(
                                'Multiplier ${latestDraw.multiplier}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: palette.onGoldContainer,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      LotteryBallRow(
                        mainNumbers: latestDraw.mainNumbers,
                        bonusNumbers: latestDraw.bonusNumbers,
                        bonusLabel: game.bonusLabel,
                        accentColor: accent,
                        bonusColor: bonusColor,
                        size: LotteryBallSize.large,
                        spacing: 7,
                      ),
                      const SizedBox(height: 16),
                      Divider(height: 1, color: palette.cardBorder),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(
                            Icons.groups_rounded,
                            size: 18,
                            color: palette.mutedText,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${numberFmt.format(latestDraw.winnersCount)} winning ${latestDraw.winnersCount == 1 ? "ticket" : "tickets"}',
                            style: AppTheme.tabular(
                              theme.textTheme.bodyMedium?.copyWith(
                                color: palette.mutedText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            latestDraw.formattedJackpot(game.currencySymbol),
                            style: AppTheme.tabular(
                              theme.textTheme.titleSmall?.copyWith(
                                color: palette.gold,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
            // User's tickets for this game.
            Row(
              children: [
                Text('Your Tickets', style: theme.textTheme.titleLarge),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: palette.subtleSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${gameTickets.length}',
                    style: AppTheme.tabular(theme.textTheme.labelMedium),
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () =>
                      showAddTicketSheet(context, initialGameId: game.id),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (gameTickets.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Icon(
                        Icons.confirmation_number_outlined,
                        color: palette.mutedText,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'No saved tickets for ${game.name} yet. Tap Quick Pick or Add to start matching!',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: palette.mutedText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...gameTickets.map((ticket) {
                final match = store.getLatestMatchForTicket(ticket) ??
                    store.getBestMatchForTicket(ticket);
                final isWinner = match?.isWinner ?? false;
                final matchedMain = match?.matchedMain.toSet() ?? const <int>{};
                final matchedBonus =
                    match?.matchedBonus.toSet() ?? const <int>{};

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: isWinner
                            ? palette.gold.withValues(alpha: 0.65)
                            : palette.cardBorder,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  ticket.label.isEmpty
                                      ? 'Saved Ticket'
                                      : ticket.label,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (match != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isWinner
                                        ? palette.goldContainer
                                        : palette.subtleSurface,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    match.prizeTier,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: isWinner
                                          ? palette.onGoldContainer
                                          : palette.mutedText,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          LotteryBallRow(
                            mainNumbers: ticket.mainNumbers,
                            bonusNumbers: ticket.bonusNumbers,
                            bonusLabel: game.bonusLabel,
                            accentColor: accent,
                            bonusColor: bonusColor,
                            matchedMain: matchedMain,
                            matchedBonus: matchedBonus,
                            dimUnmatched:
                                matchedMain.isNotEmpty ||
                                matchedBonus.isNotEmpty,
                            size: LotteryBallSize.compact,
                            spacing: 5,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 24),
            // Draw History.
            Text('Draw History', style: theme.textTheme.titleLarge),
            const SizedBox(height: 10),
            if (history.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'No historical draws available yet.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: palette.mutedText,
                    ),
                  ),
                ),
              )
            else
              Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: history.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: palette.cardBorder),
                  itemBuilder: (context, index) {
                    final draw = history[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                draw.formattedDrawDate,
                                style: theme.textTheme.labelLarge,
                              ),
                              if (draw.multiplier != null) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.goldContainer,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    draw.multiplier!,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: palette.onGoldContainer,
                                    ),
                                  ),
                                ),
                              ],
                              const Spacer(),
                              Text(
                                draw.formattedJackpot(game.currencySymbol),
                                style: AppTheme.tabular(
                                  theme.textTheme.labelLarge?.copyWith(
                                    color: palette.gold,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: LotteryBallRow(
                                  mainNumbers: draw.mainNumbers,
                                  bonusNumbers: draw.bonusNumbers,
                                  bonusLabel: game.bonusLabel,
                                  accentColor: accent,
                                  bonusColor: bonusColor,
                                  size: LotteryBallSize.compact,
                                  spacing: 4,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${numberFmt.format(draw.winnersCount)} win',
                                style: AppTheme.tabular(
                                  theme.textTheme.labelSmall?.copyWith(
                                    color: palette.mutedText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.background});

  final String label;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: background.computeLuminance() > 0.62
              ? const Color(0xFF0F172A)
              : Colors.white,
        ),
      ),
    );
  }
}

class _BannerMeta extends StatelessWidget {
  const _BannerMeta({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: 0.62),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTheme.tabular(
            const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
