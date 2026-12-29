import 'package:material_ui/material_ui.dart';

/// Semantic color extension for LottoPulse's fintech-meets-lottery aesthetic.
@immutable
class LottoPalette extends ThemeExtension<LottoPalette> {
  const LottoPalette({
    required this.gold,
    required this.goldStrong,
    required this.goldContainer,
    required this.onGoldContainer,
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.cardBorder,
    required this.subtleSurface,
    required this.mutedText,
    required this.heroStart,
    required this.heroEnd,
  });

  final Color gold;
  final Color goldStrong;
  final Color goldContainer;
  final Color onGoldContainer;
  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color cardBorder;
  final Color subtleSurface;
  final Color mutedText;
  final Color heroStart;
  final Color heroEnd;

  static const LottoPalette light = LottoPalette(
    gold: Color(0xFFD99B00),
    goldStrong: Color(0xFFF5B700),
    goldContainer: Color(0xFFFFF4D2),
    onGoldContainer: Color(0xFF6B4800),
    success: Color(0xFF0B6E4F),
    successContainer: Color(0xFFD9F5EA),
    onSuccessContainer: Color(0xFF064E3B),
    cardBorder: Color(0xFFE2E8F0),
    subtleSurface: Color(0xFFEDF1F7),
    mutedText: Color(0xFF5B6779),
    heroStart: Color(0xFF0A3D31),
    heroEnd: Color(0xFF0B6E4F),
  );

  static const LottoPalette dark = LottoPalette(
    gold: Color(0xFFFBBF24),
    goldStrong: Color(0xFFFCD34D),
    goldContainer: Color(0xFF3A2B05),
    onGoldContainer: Color(0xFFFDE68A),
    success: Color(0xFF2DD4BF),
    successContainer: Color(0xFF0D3330),
    onSuccessContainer: Color(0xFF99F6E4),
    cardBorder: Color(0xFF22304A),
    subtleSurface: Color(0xFF1A2840),
    mutedText: Color(0xFF94A3B8),
    heroStart: Color(0xFF0F2537),
    heroEnd: Color(0xFF0E4D45),
  );

  @override
  LottoPalette copyWith({
    Color? gold,
    Color? goldStrong,
    Color? goldContainer,
    Color? onGoldContainer,
    Color? success,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? cardBorder,
    Color? subtleSurface,
    Color? mutedText,
    Color? heroStart,
    Color? heroEnd,
  }) {
    return LottoPalette(
      gold: gold ?? this.gold,
      goldStrong: goldStrong ?? this.goldStrong,
      goldContainer: goldContainer ?? this.goldContainer,
      onGoldContainer: onGoldContainer ?? this.onGoldContainer,
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      cardBorder: cardBorder ?? this.cardBorder,
      subtleSurface: subtleSurface ?? this.subtleSurface,
      mutedText: mutedText ?? this.mutedText,
      heroStart: heroStart ?? this.heroStart,
      heroEnd: heroEnd ?? this.heroEnd,
    );
  }

  @override
  LottoPalette lerp(ThemeExtension<LottoPalette>? other, double t) {
    if (other is! LottoPalette) return this;
    return LottoPalette(
      gold: Color.lerp(gold, other.gold, t) ?? gold,
      goldStrong: Color.lerp(goldStrong, other.goldStrong, t) ?? goldStrong,
      goldContainer:
          Color.lerp(goldContainer, other.goldContainer, t) ?? goldContainer,
      onGoldContainer:
          Color.lerp(onGoldContainer, other.onGoldContainer, t) ??
          onGoldContainer,
      success: Color.lerp(success, other.success, t) ?? success,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t) ??
          successContainer,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t) ??
          onSuccessContainer,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t) ?? cardBorder,
      subtleSurface:
          Color.lerp(subtleSurface, other.subtleSurface, t) ?? subtleSurface,
      mutedText: Color.lerp(mutedText, other.mutedText, t) ?? mutedText,
      heroStart: Color.lerp(heroStart, other.heroStart, t) ?? heroStart,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t) ?? heroEnd,
    );
  }
}

extension LottoPaletteContext on BuildContext {
  LottoPalette get lottoPalette {
    final ext = Theme.of(this).extension<LottoPalette>();
    if (ext != null) return ext;
    return Theme.of(this).brightness == Brightness.dark
        ? LottoPalette.dark
        : LottoPalette.light;
  }
}

/// Design system and Material 3 themes for LottoPulse.
abstract final class AppTheme {
  static const Color lightCanvas = Color(0xFFF4F6F9);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightPrimary = Color(0xFF0B6E4F);
  static const Color lightInk = Color(0xFF111827);
  static const Color goldLight = Color(0xFFD99B00);
  static const Color goldAccent = Color(0xFFF5B700);

  static const Color darkCanvas = Color(0xFF0B1220);
  static const Color darkCard = Color(0xFF131E31);
  static const Color darkPrimary = Color(0xFF2DD4BF);
  static const Color darkEmerald = Color(0xFF10B981);
  static const Color goldDark = Color(0xFFFBBF24);
  static const Color darkInk = Color(0xFFF1F5F9);

  /// Applies tabular numeral figures so jackpots, ball numbers, and stats align.
  static TextStyle tabular(TextStyle? style) {
    return (style ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Parses a hex string like "#E53935", "E53935", or "#FFE53935".
  static Color parseHexColor(
    String hex, {
    Color fallback = lightPrimary,
  }) {
    final cleaned = hex.trim().replaceFirst('#', '');
    if (cleaned.length == 6) {
      final parsed = int.tryParse('FF$cleaned', radix: 16);
      if (parsed != null) return Color(parsed);
    } else if (cleaned.length == 8) {
      final parsed = int.tryParse(cleaned, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return fallback;
  }

  /// Formats an integer lottery ball number zero-padded to 2 digits.
  static String formatBallNumber(int value) => value.toString().padLeft(2, '0');

  static ThemeData get lightTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: lightPrimary,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFD3F1E6),
      onPrimaryContainer: Color(0xFF043B29),
      secondary: goldLight,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFFFF4D2),
      onSecondaryContainer: Color(0xFF5C3D00),
      tertiary: Color(0xFF0F766E),
      onTertiary: Colors.white,
      tertiaryContainer: Color(0xFFCCFBF1),
      onTertiaryContainer: Color(0xFF134E4A),
      error: Color(0xFFDC2626),
      onError: Colors.white,
      errorContainer: Color(0xFFFEE2E2),
      onErrorContainer: Color(0xFF7F1D1D),
      surface: lightCanvas,
      onSurface: lightInk,
      onSurfaceVariant: Color(0xFF5B6779),
      outline: Color(0xFFCBD5E1),
      outlineVariant: Color(0xFFE2E8F0),
      surfaceContainerLowest: lightCard,
      surfaceContainerLow: Color(0xFFF8FAFC),
      surfaceContainer: Color(0xFFEDF1F7),
      surfaceContainerHigh: Color(0xFFE6ECF4),
      surfaceContainerHighest: Color(0xFFDCE4EE),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      palette: LottoPalette.light,
      scaffoldBackground: lightCanvas,
      cardColor: lightCard,
    );
  }

  static ThemeData get darkTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: darkPrimary,
      onPrimary: Color(0xFF042F2E),
      primaryContainer: Color(0xFF0F3D39),
      onPrimaryContainer: Color(0xFF99F6E4),
      secondary: goldDark,
      onSecondary: Color(0xFF3A2800),
      secondaryContainer: Color(0xFF3A2B05),
      onSecondaryContainer: Color(0xFFFDE68A),
      tertiary: darkEmerald,
      onTertiary: Color(0xFF052E16),
      tertiaryContainer: Color(0xFF0C3B2B),
      onTertiaryContainer: Color(0xFFA7F3D0),
      error: Color(0xFFF87171),
      onError: Color(0xFF450A0A),
      errorContainer: Color(0xFF4C1414),
      onErrorContainer: Color(0xFFFECACA),
      surface: darkCanvas,
      onSurface: darkInk,
      onSurfaceVariant: Color(0xFF94A3B8),
      outline: Color(0xFF334155),
      outlineVariant: Color(0xFF22304A),
      surfaceContainerLowest: Color(0xFF090F1B),
      surfaceContainerLow: darkCard,
      surfaceContainer: Color(0xFF18253C),
      surfaceContainerHigh: Color(0xFF1F2E49),
      surfaceContainerHighest: Color(0xFF283956),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      palette: LottoPalette.dark,
      scaffoldBackground: darkCanvas,
      cardColor: darkCard,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required LottoPalette palette,
    required Color scaffoldBackground,
    required Color cardColor,
  }) {
    final isDark = colorScheme.brightness == Brightness.dark;
    final baseText =
        (isDark ? Typography.material2021().white : Typography.material2021().black)
            .apply(
              bodyColor: colorScheme.onSurface,
              displayColor: colorScheme.onSurface,
            );

    final textTheme = baseText.copyWith(
      displaySmall: baseText.displaySmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineSmall: baseText.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      titleSmall: baseText.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: baseText.bodyLarge?.copyWith(
        height: 1.4,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        height: 1.4,
      ),
      labelLarge: baseText.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelMedium: baseText.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      labelSmall: baseText.labelSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackground,
      textTheme: textTheme,
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackground,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.cardBorder),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF0E1728) : Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: isDark
            ? colorScheme.primary.withValues(alpha: 0.18)
            : colorScheme.primary.withValues(alpha: 0.12),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
            size: 23,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium!.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark ? const Color(0xFF162238) : Colors.white,
        selectedColor: isDark
            ? colorScheme.primary.withValues(alpha: 0.22)
            : colorScheme.primary.withValues(alpha: 0.13),
        side: BorderSide(color: palette.cardBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        labelStyle: textTheme.labelLarge!.copyWith(
          color: colorScheme.onSurface,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          side: BorderSide(color: palette.cardBorder, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF1E2D45) : const Color(0xFF111827),
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.cardBorder,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.subtleSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        indicatorColor: colorScheme.primary,
      ),
    );
  }
}
