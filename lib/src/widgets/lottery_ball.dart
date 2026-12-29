import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Size presets for [LotteryBall].
enum LotteryBallSize {
  compact(diameter: 30, fontSize: 11.5, badgeSize: 0),
  normal(diameter: 38, fontSize: 14, badgeSize: 13),
  large(diameter: 46, fontSize: 17, badgeSize: 16);

  const LotteryBallSize({
    required this.diameter,
    required this.fontSize,
    required this.badgeSize,
  });

  final double diameter;
  final double fontSize;
  final double badgeSize;
}

/// Tactile 3D glossy gradient sphere representing a lottery draw or ticket ball.
class LotteryBall extends StatelessWidget {
  const LotteryBall({
    super.key,
    required this.number,
    this.isBonus = false,
    this.accentColor,
    this.bonusColor,
    this.isMatched = false,
    this.isDimmed = false,
    this.size = LotteryBallSize.normal,
    this.padTwoDigits = true,
  });

  final int number;
  final bool isBonus;
  final Color? accentColor;
  final Color? bonusColor;
  final bool isMatched;
  final bool isDimmed;
  final LotteryBallSize size;
  final bool padTwoDigits;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = context.lottoPalette;
    final d = size.diameter;
    final label = padTwoDigits
        ? AppTheme.formatBallNumber(number)
        : number.toString();

    final effectiveBonus = bonusColor ?? accentColor ?? AppTheme.goldAccent;
    final matchRingColor = isDark ? AppTheme.darkPrimary : AppTheme.darkEmerald;

    Gradient sphereGradient;
    Color textColor;
    List<BoxShadow> shadows;
    Border? border;

    if (isDimmed && !isMatched) {
      sphereGradient = RadialGradient(
        center: const Alignment(-0.32, -0.36),
        radius: 0.95,
        colors: isDark
            ? const [Color(0xFF28354B), Color(0xFF1A2538)]
            : const [Color(0xFFE9EEF5), Color(0xFFD5DCE6)],
      );
      textColor = isDark
          ? const Color(0xFF7B8AA3)
          : const Color(0xFF6B7280);
      shadows = const [];
      border = Border.all(
        color: isDark ? const Color(0xFF2F3E57) : const Color(0xFFCBD5E1),
        width: 1,
      );
    } else if (isBonus) {
      final highlight = Color.lerp(effectiveBonus, Colors.white, 0.38)!;
      final deep = Color.lerp(effectiveBonus, Colors.black, 0.30)!;
      sphereGradient = RadialGradient(
        center: const Alignment(-0.34, -0.36),
        radius: 0.92,
        colors: [highlight, effectiveBonus, deep],
        stops: const [0.0, 0.56, 1.0],
      );
      textColor = _bestInkFor(effectiveBonus);
      shadows = [
        BoxShadow(
          color: effectiveBonus.withValues(alpha: isDark ? 0.38 : 0.32),
          blurRadius: d * 0.24,
          offset: Offset(0, d * 0.08),
        ),
      ];
      border = isMatched
          ? Border.all(color: matchRingColor, width: 2.3)
          : Border.all(
              color: Colors.white.withValues(alpha: 0.32),
              width: 0.9,
            );
    } else {
      sphereGradient = const RadialGradient(
        center: Alignment(-0.35, -0.38),
        radius: 0.98,
        colors: [
          Color(0xFFFFFFFF),
          Color(0xFFF1F5F9),
          Color(0xFFD0D9E6),
        ],
        stops: [0.0, 0.58, 1.0],
      );
      textColor = const Color(0xFF0F172A);
      shadows = [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.14),
          blurRadius: d * 0.2,
          offset: Offset(0, d * 0.08),
        ),
      ];
      border = isMatched
          ? Border.all(color: matchRingColor, width: 2.3)
          : Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.30)
                  : const Color(0xFFCBD5E1),
              width: 0.9,
            );
    }

    if (isMatched) {
      shadows = [
        BoxShadow(
          color: matchRingColor.withValues(alpha: isDark ? 0.52 : 0.40),
          blurRadius: d * 0.34,
          spreadRadius: 1.2,
        ),
        ...shadows,
      ];
    }

    final sphere = Semantics(
      label: isBonus
          ? 'Bonus ball $number${isMatched ? ", matched" : ""}'
          : 'Ball $number${isMatched ? ", matched" : ""}',
      child: Container(
        width: d,
        height: d,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: sphereGradient,
          border: border,
          boxShadow: shadows,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Specular highlight dot for a tactile 3D glass-sphere finish.
            if (!isDimmed || isMatched)
              Positioned(
                top: d * 0.14,
                left: d * 0.20,
                child: Transform.rotate(
                  angle: -0.55,
                  child: Container(
                    width: d * 0.30,
                    height: d * 0.16,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(d),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: isBonus ? 0.62 : 0.90),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            // Crisp bottom rim tint for subtle grounded depth.
            if (isMatched && !isBonus)
              Container(
                width: d * 0.88,
                height: d * 0.88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: palette.success.withValues(alpha: 0.18),
                    width: 1.5,
                  ),
                ),
              ),
            Text(
              label,
              style: TextStyle(
                fontSize: size.fontSize,
                fontWeight: FontWeight.w800,
                color: textColor,
                height: 1.0,
                letterSpacing: -0.3,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );

    if (!isMatched || size.badgeSize == 0) {
      return sphere;
    }

    return SizedBox(
      width: d + 4,
      height: d + 4,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          sphere,
          Positioned(
            top: -1,
            right: -1,
            child: Container(
              width: size.badgeSize,
              height: size.badgeSize,
              decoration: BoxDecoration(
                color: matchRingColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.surfaceContainerLowest,
                  width: 1.4,
                ),
              ),
              child: Icon(
                Icons.check_rounded,
                size: size.badgeSize * 0.68,
                color: isDark ? const Color(0xFF042F2E) : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Color _bestInkFor(Color background) {
    return background.computeLuminance() > 0.56
        ? const Color(0xFF1F1600)
        : Colors.white;
  }
}

/// Renders a row/wrap of main [LotteryBall]s plus an optional divider and bonus balls.
class LotteryBallRow extends StatelessWidget {
  const LotteryBallRow({
    super.key,
    required this.mainNumbers,
    this.bonusNumbers = const [],
    this.bonusLabel = '',
    this.accentColor,
    this.bonusColor,
    this.matchedMain = const {},
    this.matchedBonus = const {},
    this.dimUnmatched = false,
    this.size = LotteryBallSize.normal,
    this.spacing = 6,
    this.onDarkSurface = false,
  });

  final List<int> mainNumbers;
  final List<int> bonusNumbers;
  final String bonusLabel;
  final Color? accentColor;
  final Color? bonusColor;
  final Set<int> matchedMain;
  final Set<int> matchedBonus;
  final bool dimUnmatched;
  final LotteryBallSize size;
  final double spacing;
  final bool onDarkSurface;

  @override
  Widget build(BuildContext context) {
    final isDark = onDarkSurface || Theme.of(context).brightness == Brightness.dark;
    final items = <Widget>[];

    for (final num in mainNumbers) {
      final matched = matchedMain.contains(num);
      items.add(
        LotteryBall(
          number: num,
          size: size,
          accentColor: accentColor,
          isMatched: matched,
          isDimmed: dimUnmatched && !matched,
        ),
      );
    }

    if (bonusNumbers.isNotEmpty) {
      items.add(
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: EdgeInsets.symmetric(
            horizontal: bonusLabel.isNotEmpty ? 5 : 1,
            vertical: 2,
          ),
          decoration: bonusLabel.isNotEmpty
              ? BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.12)
                      : Colors.black.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(999),
                )
              : null,
          child: bonusLabel.isNotEmpty
              ? Text(
                  bonusLabel,
                  style: TextStyle(
                    fontSize: size == LotteryBallSize.compact ? 9.5 : 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.80)
                        : const Color(0xFF475569),
                  ),
                )
              : Container(
                  width: 1.5,
                  height: size.diameter * 0.54,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.20)
                        : Colors.black.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
        ),
      );

      for (final num in bonusNumbers) {
        final matched = matchedBonus.contains(num);
        items.add(
          LotteryBall(
            number: num,
            isBonus: true,
            size: size,
            accentColor: accentColor,
            bonusColor: bonusColor,
            isMatched: matched,
            isDimmed: dimUnmatched && !matched,
          ),
        );
      }
    }

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: items,
    );
  }
}
