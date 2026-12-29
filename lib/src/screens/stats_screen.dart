import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/lottery_models.dart';
import '../state/lottery_store.dart';
import '../theme/app_theme.dart';
import '../widgets/lottery_ball.dart';

/// Number frequency and distribution analytics studio.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  String? _selectedGameId;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LotteryStore>();
    final theme = Theme.of(context);
    final palette = context.lottoPalette;

    if (store.games.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('No games available for analytics.')),
      );
    }

    final effectiveId =
        (_selectedGameId != null && store.gameById(_selectedGameId!) != null)
        ? _selectedGameId!
        : (store.gameById(store.pinnedWidgetGameId)?.id ?? store.games.first.id);
    final game = store.gameById(effectiveId)!;
    final analytics = store.getAnalytics(game.id);
    final accent = AppTheme.parseHexColor(game.accentHex);

    final maxHotFreq = analytics.hotNumbers.isEmpty
        ? 1
        : analytics.hotNumbers.map((n) => n.frequency).reduce(math.max);
    final maxOverdue = analytics.overdueNumbers.isEmpty
        ? 1
        : analytics.overdueNumbers
              .map((n) => n.drawsSinceLastSeen)
              .reduce(math.max);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Number Analytics',
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Frequency patterns & draw balance',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: palette.successContainer,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: palette.success.withValues(alpha: 0.30),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.analytics_outlined,
                        size: 14,
                        color: palette.onSuccessContainer,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Last ${analytics.totalDrawsAnalyzed} draws',
                        style: AppTheme.tabular(
                          TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: palette.onSuccessContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Game selector chips.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final g in store.games) ...[
                    ChoiceChip(
                      label: Text(g.name),
                      selected: g.id == game.id,
                      onSelected: (_) =>
                          setState(() => _selectedGameId = g.id),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            // Odd/Even & High/Low split ratio card.
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.balance_rounded,
                          size: 19,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Distribution Splits',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SplitRatioBar(
                      leftLabel: 'Odd',
                      rightLabel: 'Even',
                      leftRatio: analytics.oddRatio,
                      leftColor: theme.colorScheme.primary,
                      rightColor: palette.gold,
                    ),
                    const SizedBox(height: 16),
                    _SplitRatioBar(
                      leftLabel: 'High (> ${game.mainMax ~/ 2})',
                      rightLabel: 'Low (1–${game.mainMax ~/ 2})',
                      leftRatio: analytics.highRatio,
                      leftColor: const Color(0xFF6366F1),
                      rightColor: const Color(0xFF0EA5E9),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Hot Numbers frequency bar list.
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.local_fire_department_rounded,
                          size: 20,
                          color: Color(0xFFEA580C),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Hot Numbers',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Most drawn',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.mutedText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (analytics.hotNumbers.isEmpty)
                      Text(
                        'Not enough draw history yet.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.mutedText,
                        ),
                      )
                    else
                      ...analytics.hotNumbers.map((stat) {
                        final ratio = maxHotFreq == 0
                            ? 0.0
                            : (stat.frequency / maxHotFreq).clamp(0.0, 1.0);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              LotteryBall(
                                number: stat.number,
                                isBonus: stat.isBonus,
                                accentColor: accent,
                                size: LotteryBallSize.compact,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: Stack(
                                    children: [
                                      Container(
                                        height: 10,
                                        color: palette.subtleSurface,
                                      ),
                                      FractionallySizedBox(
                                        widthFactor: math.max(ratio, 0.08),
                                        child: Container(
                                          height: 10,
                                          decoration: const BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Color(0xFFF59E0B),
                                                Color(0xFFEA580C),
                                              ],
                                            ),
                                            borderRadius: BorderRadius.all(
                                              Radius.circular(999),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              SizedBox(
                                width: 34,
                                child: Text(
                                  '${stat.frequency}×',
                                  textAlign: TextAlign.right,
                                  style: AppTheme.tabular(
                                    theme.textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Cold Numbers grid.
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.ac_unit_rounded,
                          size: 19,
                          color: Color(0xFF0EA5E9),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Cold Numbers',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Least drawn',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.mutedText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (analytics.coldNumbers.isEmpty)
                      Text(
                        'Not enough draw history yet.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.mutedText,
                        ),
                      )
                    else
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: analytics.coldNumbers.map((stat) {
                          return _ColdNumberChip(stat: stat);
                        }).toList(),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Overdue Numbers list.
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.hourglass_bottom_rounded,
                          size: 19,
                          color: palette.gold,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Overdue Numbers',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Draws since seen',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.mutedText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (analytics.overdueNumbers.isEmpty)
                      Text(
                        'Not enough draw history yet.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.mutedText,
                        ),
                      )
                    else
                      ...analytics.overdueNumbers.map((stat) {
                        final ratio = maxOverdue == 0
                            ? 0.0
                            : (stat.drawsSinceLastSeen / maxOverdue)
                                  .clamp(0.0, 1.0);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              LotteryBall(
                                number: stat.number,
                                isBonus: stat.isBonus,
                                accentColor: accent,
                                size: LotteryBallSize.compact,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          '${stat.drawsSinceLastSeen} draws ago',
                                          style: AppTheme.tabular(
                                            theme.textTheme.labelLarge,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          '${stat.frequency} total hits',
                                          style: AppTheme.tabular(
                                            theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: palette.mutedText,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(999),
                                      child: Stack(
                                        children: [
                                          Container(
                                            height: 6,
                                            color: palette.subtleSurface,
                                          ),
                                          FractionallySizedBox(
                                            widthFactor: math.max(ratio, 0.08),
                                            child: Container(
                                              height: 6,
                                              decoration: BoxDecoration(
                                                color: palette.goldStrong,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Note: Every lottery draw is statistically independent. Past frequency is provided for entertainment and tracking only.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.mutedText,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ColdNumberChip extends StatelessWidget {
  const _ColdNumberChip({required this.stat});

  final NumberStat stat;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const coldBlue = Color(0xFF0EA5E9);

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 5, 10, 5),
      decoration: BoxDecoration(
        color: isDark
            ? coldBlue.withValues(alpha: 0.14)
            : const Color(0xFFEFF8FF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: coldBlue.withValues(alpha: isDark ? 0.35 : 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              color: coldBlue,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                AppTheme.formatBallNumber(stat.number),
                style: AppTheme.tabular(
                  const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 7),
          Text(
            '${stat.frequency}×',
            style: AppTheme.tabular(
              TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? const Color(0xFFBAE6FD)
                    : const Color(0xFF0369A1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplitRatioBar extends StatelessWidget {
  const _SplitRatioBar({
    required this.leftLabel,
    required this.rightLabel,
    required this.leftRatio,
    required this.leftColor,
    required this.rightColor,
  });

  final String leftLabel;
  final String rightLabel;
  final double leftRatio;
  final Color leftColor;
  final Color rightColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clamped = leftRatio.clamp(0.0, 1.0);
    final leftPct = (clamped * 100).round();
    final rightPct = 100 - leftPct;
    final leftFlex = math.max(1, (clamped * 100).round());
    final rightFlex = math.max(1, 100 - leftFlex);

    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: leftColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$leftLabel $leftPct%',
              style: AppTheme.tabular(theme.textTheme.labelLarge),
            ),
            const Spacer(),
            Text(
              '$rightPct% $rightLabel',
              style: AppTheme.tabular(theme.textTheme.labelLarge),
            ),
            const SizedBox(width: 6),
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: rightColor,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 12,
            child: Row(
              children: [
                Expanded(
                  flex: leftFlex,
                  child: Container(color: leftColor),
                ),
                const SizedBox(width: 2),
                Expanded(
                  flex: rightFlex,
                  child: Container(color: rightColor),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
