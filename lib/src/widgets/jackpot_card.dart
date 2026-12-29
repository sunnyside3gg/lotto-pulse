import 'package:material_ui/material_ui.dart';

import '../models/lottery_models.dart';
import '../theme/app_theme.dart';
import 'lottery_ball.dart';

/// Card presenting a lottery game's jackpot, schedule, latest draw balls,
/// favorite star, and widget-pinned state.
class JackpotCard extends StatelessWidget {
  const JackpotCard({
    super.key,
    required this.game,
    this.latestDraw,
    this.isFavorite = false,
    this.isPinned = false,
    this.isHero = false,
    this.onTap,
    this.onToggleFavorite,
  });

  final LotteryGame game;
  final DrawResult? latestDraw;
  final bool isFavorite;
  final bool isPinned;
  final bool isHero;
  final VoidCallback? onTap;
  final VoidCallback? onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    if (isHero) return _buildHeroCard(context);
    return _buildStandardCard(context);
  }

  Widget _buildHeroCard(BuildContext context) {
    final accent = AppTheme.parseHexColor(game.accentHex);
    final bonusColor = AppTheme.parseHexColor(
      game.bonusHex,
      fallback: AppTheme.goldAccent,
    );
    final theme = Theme.of(context);
    final heroDeep = Color.lerp(const Color(0xFF0A1424), accent, 0.24)!;
    final heroRich = Color.lerp(const Color(0xFF0D2B2F), accent, 0.44)!;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [heroDeep, heroRich],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          splashColor: Colors.white.withValues(alpha: 0.10),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _GameBadgePill(
                      shortName: game.shortName,
                      accent: accent,
                      onDark: true,
                    ),
                    const SizedBox(width: 8),
                    _RegionChip(region: game.region, onDark: true),
                    const Spacer(),
                    if (isPinned)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.darkPrimary.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppTheme.darkPrimary.withValues(alpha: 0.45),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.push_pin_rounded,
                              size: 12,
                              color: Color(0xFF99F6E4),
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Widget',
                              style: TextStyle(
                                color: Color(0xFFCCFBF1),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (onToggleFavorite != null) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: onToggleFavorite,
                        visualDensity: VisualDensity.compact,
                        tooltip: isFavorite
                            ? 'Remove from favorites'
                            : 'Add to favorites',
                        icon: Icon(
                          isFavorite
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: isFavorite
                              ? AppTheme.goldDark
                              : Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  game.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Text(
                        game.formattedJackpot,
                        style: AppTheme.tabular(
                          theme.textTheme.displaySmall?.copyWith(
                            color: AppTheme.goldDark,
                            fontSize: 38,
                            height: 1.02,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text(
                        'EST. JACKPOT',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.68),
                          letterSpacing: 0.9,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: Colors.white.withValues(alpha: 0.70),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        game.drawSchedule,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                    ),
                  ],
                ),
                if (latestDraw != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'LATEST DRAW · ${latestDraw!.formattedDrawDate}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.70),
                                letterSpacing: 0.6,
                              ),
                            ),
                            const Spacer(),
                            if (latestDraw!.multiplier != null)
                              _MultiplierChip(
                                label: latestDraw!.multiplier!,
                                onDark: true,
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        LotteryBallRow(
                          mainNumbers: latestDraw!.mainNumbers,
                          bonusNumbers: latestDraw!.bonusNumbers,
                          bonusLabel: game.bonusLabel,
                          accentColor: accent,
                          bonusColor: bonusColor,
                          size: LotteryBallSize.compact,
                          spacing: 6,
                          onDarkSurface: true,
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Tap for history, tickets & picks',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.76),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStandardCard(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.lottoPalette;
    final accent = AppTheme.parseHexColor(game.accentHex);
    final bonusColor = AppTheme.parseHexColor(
      game.bonusHex,
      fallback: AppTheme.goldAccent,
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(width: 4, color: accent),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 15, 14, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _GameBadgePill(shortName: game.shortName, accent: accent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  game.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                _RegionChip(region: game.region),
                                if (isPinned)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.successContainer,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.push_pin_rounded,
                                          size: 11,
                                          color: palette.onSuccessContainer,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          'Pinned to Widget',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                fontSize: 10,
                                                color:
                                                    palette.onSuccessContainer,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              game.drawSchedule,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            game.formattedJackpot,
                            style: AppTheme.tabular(
                              theme.textTheme.titleLarge?.copyWith(
                                color: palette.gold,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (onToggleFavorite != null)
                            SizedBox(
                              width: 32,
                              height: 28,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                onPressed: onToggleFavorite,
                                tooltip: isFavorite
                                    ? 'Remove from favorites'
                                    : 'Add to favorites',
                                icon: Icon(
                                  isFavorite
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  size: 20,
                                  color: isFavorite
                                      ? palette.goldStrong
                                      : palette.mutedText,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  if (latestDraw != null) ...[
                    const SizedBox(height: 12),
                    Divider(height: 1, color: palette.cardBorder),
                    const SizedBox(height: 11),
                    Row(
                      children: [
                        Expanded(
                          child: LotteryBallRow(
                            mainNumbers: latestDraw!.mainNumbers,
                            bonusNumbers: latestDraw!.bonusNumbers,
                            bonusLabel: game.bonusLabel,
                            accentColor: accent,
                            bonusColor: bonusColor,
                            size: LotteryBallSize.compact,
                            spacing: 5,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (latestDraw!.multiplier != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: _MultiplierChip(
                                  label: latestDraw!.multiplier!,
                                ),
                              ),
                            Text(
                              latestDraw!.formattedDrawDate,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: palette.mutedText,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: palette.mutedText,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GameBadgePill extends StatelessWidget {
  const _GameBadgePill({
    required this.shortName,
    required this.accent,
    this.onDark = false,
  });

  final String shortName;
  final Color accent;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 42),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: onDark ? accent.withValues(alpha: 0.90) : accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: onDark
              ? Colors.white.withValues(alpha: 0.25)
              : accent.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        shortName,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
          color: onDark
              ? (accent.computeLuminance() > 0.56 ? Colors.black : Colors.white)
              : accent,
        ),
      ),
    );
  }
}

class _RegionChip extends StatelessWidget {
  const _RegionChip({required this.region, this.onDark = false});

  final String region;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final palette = context.lottoPalette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: onDark
            ? Colors.white.withValues(alpha: 0.14)
            : palette.subtleSurface,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        region.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: onDark
              ? Colors.white.withValues(alpha: 0.90)
              : palette.mutedText,
        ),
      ),
    );
  }
}

class _MultiplierChip extends StatelessWidget {
  const _MultiplierChip({required this.label, this.onDark = false});

  final String label;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final palette = context.lottoPalette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: onDark
            ? AppTheme.goldDark.withValues(alpha: 0.22)
            : palette.goldContainer,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: onDark
              ? AppTheme.goldDark.withValues(alpha: 0.45)
              : palette.gold.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: onDark ? const Color(0xFFFDE68A) : palette.onGoldContainer,
        ),
      ),
    );
  }
}
