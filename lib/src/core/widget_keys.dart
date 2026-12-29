/// Shared keys and identifiers connecting the Flutter data pipeline, UI,
/// and the native Android home-screen widget (`LottoWidgetProvider`).
abstract final class WidgetKeys {
  /// Android AppWidgetProvider class name (unqualified).
  static const String androidProviderName = 'LottoWidgetProvider';

  /// Fully qualified Android AppWidgetProvider class name.
  static const String qualifiedAndroidProviderName =
      'com.lottopulse.lotto_pulse.LottoWidgetProvider';

  /// Deep-link scheme used for widget -> app navigation & background refresh.
  static const String uriScheme = 'lottopulse';

  /// Background refresh URI triggered from the widget refresh button.
  static const String refreshUri = 'lottopulse://widget/refresh';

  /// Base URI prefix for opening a specific game detail view from the widget.
  static const String openGameUriPrefix = 'lottopulse://app/game/';

  /// SharedPreferences key holding the game identifier (e.g. "powerball").
  static const String gameId = 'widget_game_id';

  /// SharedPreferences key holding the display name (e.g. "Powerball").
  static const String gameName = 'widget_game_name';

  /// SharedPreferences key holding the region code (e.g. "US", "EU", "PH").
  static const String region = 'widget_region';

  /// SharedPreferences key holding the accent hex color (e.g. "#E53935").
  static const String accentColor = 'widget_accent_color';

  /// SharedPreferences key holding the formatted jackpot (e.g. "$412M").
  static const String jackpot = 'widget_jackpot';

  /// SharedPreferences key holding the latest draw date label (e.g. "Mon, Dec 21").
  static const String drawDate = 'widget_draw_date';

  /// SharedPreferences key holding the next draw label (e.g. "Wed, Dec 23 · 10:59 PM").
  static const String nextDraw = 'widget_next_draw';

  /// SharedPreferences key holding comma-separated main numbers (e.g. "07,14,23,41,62").
  static const String numbers = 'widget_numbers';

  /// SharedPreferences key holding comma-separated bonus numbers (e.g. "18" or "").
  static const String bonusNumbers = 'widget_bonus_numbers';

  /// SharedPreferences key holding the bonus label (e.g. "PB", "MB", "★", or "").
  static const String bonusLabel = 'widget_bonus_label';

  /// SharedPreferences key holding the last updated label (e.g. "Updated 7:15 AM").
  static const String lastUpdated = 'widget_last_updated';

  /// SharedPreferences key holding the ticket match summary text.
  static const String ticketMatches = 'widget_ticket_matches';

  /// SharedPreferences key holding whether a winning ticket match exists (bool).
  static const String hasWin = 'widget_has_win';

  /// Helper returning the deep-link URI for opening [gameId].
  static Uri openGameUri(String id) => Uri.parse('$openGameUriPrefix$id');
}
