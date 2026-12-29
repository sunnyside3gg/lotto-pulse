import 'package:material_ui/material_ui.dart';

import '../models/lottery_models.dart';
import '../theme/app_theme.dart';
import 'lottery_ball.dart';

/// High-fidelity live visual replica of the native Android home-screen widget
/// (`lotto_widget_layout.xml`).
class HomeWidgetPreview extends StatelessWidget {
  const HomeWidgetPreview({
    super.key,
    required this.payload,
    this.isRefreshing = false,
    this.onTapRefresh,
    this.onTapCard,
  });

  final WidgetSyncPayload payload;
  final bool isRefreshing;
  final VoidCallback? onTapRefresh;
  final VoidCallback? onTapCard;

  List<int> _parseCsv(String csv) {
    if (csv.trim().isEmpty) return const [];
    final results = <int>[];
    for (final raw in csv.split(',')) {
      final parsed = int.tryParse(raw.trim());
      if (parsed != null) results.add(parsed);
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.parseHexColor(
      payload.accentHex,
      fallback: AppTheme.darkEmerald,
    );
    final mainNumbers = _parseCsv(payload.numbersCsv);
    final bonusNumbers = _parseCsv(payload.bonusNumbersCsv);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0E1729),
            Color(0xFF132238),
          ],
        ),
        border: Border.all(
          color: payload.hasWin
              ? AppTheme.darkEmerald.withValues(alpha: 0.72)
              : Colors.white.withValues(alpha: 0.14),
          width: payload.hasWin ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.36),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
          if (payload.hasWin)
            BoxShadow(
              color: AppTheme.darkEmerald.withValues(alpha: 0.22),
              blurRadius: 18,
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTapCard,
          borderRadius: BorderRadius.circular(24),
          splashColor: Colors.white.withValues(alpha: 0.08),
          child: Stack(
            children: [
              // Subtle radial glow echoing the pinned game's accent color.
              Positioned(
                top: -28,
                right: -28,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        accent.withValues(alpha: 0.26),
                        accent.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header row: game badge, region, jackpot, refresh button.
                    Row(
                      children: [
                        Container(
                          width: 4,
                          height: 18,
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            payload.gameName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            payload.region.toUpperCase(),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          payload.jackpot,
                          style: const TextStyle(
                            color: AppTheme.goldDark,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Material(
                          color: Colors.white.withValues(alpha: 0.10),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: isRefreshing ? null : onTapRefresh,
                            child: SizedBox(
                              width: 30,
                              height: 30,
                              child: isRefreshing
                                  ? const Padding(
                                      padding: EdgeInsets.all(7),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppTheme.darkPrimary,
                                      ),
                                    )
                                  : Icon(
                                      Icons.refresh_rounded,
                                      size: 17,
                                      color: Colors.white.withValues(alpha: 0.9),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Ball row.
                    if (mainNumbers.isNotEmpty)
                      LotteryBallRow(
                        mainNumbers: mainNumbers,
                        bonusNumbers: bonusNumbers,
                        bonusLabel: payload.bonusLabel,
                        accentColor: accent,
                        bonusColor: AppTheme.goldDark,
                        size: LotteryBallSize.normal,
                        spacing: 6,
                        onDarkSurface: true,
                      )
                    else
                      Text(
                        'Waiting for latest draw numbers…',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 13,
                        ),
                      ),
                    const SizedBox(height: 14),
                    // Divider + footer row.
                    Container(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                payload.drawDate,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                payload.lastUpdated,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.58),
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          constraints: const BoxConstraints(maxWidth: 165),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: payload.hasWin
                                ? AppTheme.darkEmerald.withValues(alpha: 0.22)
                                : Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: payload.hasWin
                                  ? AppTheme.goldDark.withValues(alpha: 0.65)
                                  : Colors.white.withValues(alpha: 0.12),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                payload.hasWin
                                    ? Icons.emoji_events_rounded
                                    : Icons.confirmation_number_outlined,
                                size: 12,
                                color: payload.hasWin
                                    ? AppTheme.goldDark
                                    : Colors.white.withValues(alpha: 0.72),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  payload.ticketMatches,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: payload.hasWin
                                        ? const Color(0xFFFDE68A)
                                        : Colors.white.withValues(alpha: 0.80),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
