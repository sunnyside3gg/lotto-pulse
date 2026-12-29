# LottoPulse Architecture & Shared Contracts

Flutter 3.50.0 / Dart 3.14.0 mobile lottery tracking app (`com.lottopulse.lotto_pulse`).
**Important:** This Flutter template uses `package:material_ui/material_ui.dart` for Material Design widgets.

## Packages Installed
- `material_ui: ^1.1.0`
- `provider: ^6.1.6`
- `shared_preferences: ^2.5.6`
- `intl: ^0.20.3`
- `http: ^1.7.0`
- `home_widget: ^0.11.0`

## File Ownership
- **Shared (coordinator):**
  - `lib/src/core/widget_keys.dart`
  - `lib/main.dart` (wired during integration)
- **Agent 1 (Data Pipeline & State):**
  - `lib/src/models/lottery_models.dart`
  - `lib/src/services/lottery_seed_data.dart`
  - `lib/src/services/lottery_api_service.dart`
  - `lib/src/services/storage_service.dart`
  - `lib/src/services/widget_sync_service.dart`
  - `lib/src/state/lottery_store.dart`
  - `test/lottery_pipeline_test.dart`
- **Agent 2 (App UI):**
  - `lib/src/theme/app_theme.dart`
  - `lib/src/widgets/lottery_ball.dart`
  - `lib/src/widgets/jackpot_card.dart`
  - `lib/src/widgets/home_widget_preview.dart`
  - `lib/src/screens/home_shell.dart`
  - `lib/src/screens/results_screen.dart`
  - `lib/src/screens/game_detail_screen.dart`
  - `lib/src/screens/tickets_screen.dart`
  - `lib/src/screens/stats_screen.dart`
  - `lib/src/screens/widget_settings_screen.dart`
  - `test/app_ui_test.dart`
- **Agent 3 (Native Android Widget):**
  - `android/app/src/main/kotlin/com/lottopulse/lotto_pulse/LottoWidgetProvider.kt`
  - `android/app/src/main/kotlin/com/lottopulse/lotto_pulse/MainActivity.kt`
  - `android/app/src/main/AndroidManifest.xml`
  - `android/app/src/main/res/layout/lotto_widget_layout.xml`
  - `android/app/src/main/res/xml/lotto_widget_info.xml`
  - `android/app/src/main/res/drawable/widget_*.xml`, `ic_widget_refresh.xml`
  - `android/app/src/main/res/values/strings.xml`, `colors.xml`

## Exact Dart Contract (`lib/src/models/lottery_models.dart`)

```dart
enum DataSourceMode { live, cached, simulated }

enum LotteryRegionFilter { all, favorites, international, philippines }

class LotteryGame {
  final String id;              // "powerball", "mega_millions", "euromillions", "pcso_658", "pcso_655", "pcso_649"
  final String name;            // e.g. "Powerball"
  final String shortName;       // e.g. "PB"
  final String region;          // "US", "EU", "PH"
  final String operatorName;    // e.g. "Multi-State Lottery", "PCSO"
  final String currencySymbol;  // "$", "€", "₱"
  final int mainCount;          // e.g. 5 or 6
  final int mainMax;            // e.g. 69, 70, 50, 58, 55, 49
  final int bonusCount;         // 0, 1, or 2
  final int bonusMax;           // 0, 26, 25, or 12
  final String bonusLabel;      // "PB", "MB", "★", or ""
  final String accentHex;       // e.g. "#E53935"
  final String bonusHex;        // e.g. "#FFB300"
  final String drawSchedule;    // e.g. "Mon, Wed, Sat · 10:59 PM EST"
  final int estimatedJackpotMillions; // e.g. 412
  final String formattedJackpot;      // getter: e.g. "$412M" or "₱185M"
  final DateTime nextDrawAt;
  final double ticketPrice;
  final String jackpotOdds;     // e.g. "1 in 292.2M"
  final bool get isPhilippines; // region == 'PH'
  // toJson / fromJson / copyWith
}

class DrawResult {
  final String id;
  final String gameId;
  final DateTime drawDate;
  final List<int> mainNumbers;   // sorted ascending
  final List<int> bonusNumbers;  // sorted ascending, empty if none
  final int jackpotMillions;
  final int winnersCount;
  final String? multiplier;      // e.g. "2x", "3x", null
  // toJson / fromJson / formattedDrawDate / formattedJackpot(String currency)
}

class LotteryTicket {
  final String id;
  final String gameId;
  final List<int> mainNumbers;   // sorted ascending
  final List<int> bonusNumbers;  // sorted ascending
  final String label;            // e.g. "Birthday Picks", "Quick Pick #1"
  final DateTime createdAt;
  final bool isQuickPick;
  // toJson / fromJson / copyWith
}

class MatchResult {
  final String ticketId;
  final String drawId;
  final DateTime drawDate;
  final List<int> matchedMain;
  final List<int> matchedBonus;
  final String prizeTier;        // e.g. "JACKPOT!", "Match 4 + PB", "Match 3", "No Match"
  final bool isWinner;
  final int rankScore;           // higher is better (for best-match comparisons)
}

class NumberStat {
  final int number;
  final int frequency;
  final int drawsSinceLastSeen;
  final bool isBonus;
}

class GameAnalytics {
  final String gameId;
  final int totalDrawsAnalyzed;
  final List<NumberStat> hotNumbers;     // top 8 by frequency
  final List<NumberStat> coldNumbers;    // bottom 8 by frequency
  final List<NumberStat> overdueNumbers; // top 6 by drawsSinceLastSeen
  final double oddRatio;                 // 0.0..1.0
  final double highRatio;                // 0.0..1.0 (> mainMax ~/ 2)
}

class WidgetSyncPayload {
  final String gameId;
  final String gameName;
  final String region;
  final String accentHex;
  final String jackpot;
  final String drawDate;
  final String nextDraw;
  final String numbersCsv;
  final String bonusNumbersCsv;
  final String bonusLabel;
  final String lastUpdated;
  final String ticketMatches;
  final bool hasWin;
}
```

## Exact `LotteryStore` Contract (`lib/src/state/lottery_store.dart`)

`class LotteryStore extends ChangeNotifier`:
- Constructor: `LotteryStore({LotteryApiService? apiService, StorageService? storageService, WidgetSyncService? widgetSyncService})`
- Lifecycle: `Future<void> initialize()`
- State getters:
  - `bool get isInitialized`
  - `bool get isRefreshing`
  - `String? get lastError`
  - `DataSourceMode get dataSourceMode`
  - `DateTime? get lastRefreshedAt`
  - `List<LotteryGame> get games`
  - `Set<String> get favoriteGameIds`
  - `List<LotteryTicket> get tickets`
  - `String get pinnedWidgetGameId`
  - `bool get isWidgetPinSupported`
  - `bool get darkModeEnabled`
  - `bool get notificationsEnabled`
  - `String? get pendingDeepLinkGameId`
  - `int get winningTicketsCount`
  - `String get formattedLastRefreshed`
- Query helpers:
  - `LotteryGame? gameById(String id)`
  - `List<LotteryGame> filteredGames(LotteryRegionFilter filter)`
  - `DrawResult? getLatestDraw(String gameId)`
  - `List<DrawResult> getDrawHistory(String gameId)`
  - `List<LotteryTicket> ticketsForGame(String gameId)`
  - `MatchResult? getBestMatchForTicket(LotteryTicket ticket)`
  - `MatchResult? getLatestMatchForTicket(LotteryTicket ticket)`
  - `List<MatchResult> getMatchesForTicket(LotteryTicket ticket)`
  - `GameAnalytics getAnalytics(String gameId)`
  - `WidgetSyncPayload buildWidgetPayload({String? gameId})`
  - `({List<int> main, List<int> bonus}) generateQuickPick(String gameId)`
- Actions:
  - `Future<void> refreshAll()`
  - `Future<void> refreshGame(String gameId)`
  - `Future<LotteryTicket> addTicket({required String gameId, required List<int> mainNumbers, required List<int> bonusNumbers, String label = '', bool isQuickPick = false})`
  - `Future<void> restoreTicket(LotteryTicket ticket)`
  - `Future<void> deleteTicket(String ticketId)`
  - `Future<void> toggleFavoriteGame(String gameId)`
  - `Future<void> setPinnedWidgetGame(String gameId)`
  - `Future<bool> syncWidgetNow()`
  - `Future<bool> pinWidgetToHomeScreen()`
  - `Future<void> setDarkMode(bool enabled)`
  - `Future<void> setNotificationsEnabled(bool enabled)`
  - `void consumeDeepLink()`
  - `void clearError()`

## Shared Home-Screen Widget Keys (`lib/src/core/widget_keys.dart`)
- Provider: `com.lottopulse.lotto_pulse.LottoWidgetProvider`
- Refresh URI: `lottopulse://widget/refresh`
- Open game URI: `lottopulse://app/game/<gameId>`
- Keys:
  - `widget_game_id` (String)
  - `widget_game_name` (String)
  - `widget_region` (String)
  - `widget_accent_color` (String)
  - `widget_jackpot` (String)
  - `widget_draw_date` (String)
  - `widget_next_draw` (String)
  - `widget_numbers` (String, CSV e.g. `"07,14,23,41,62"`)
  - `widget_bonus_numbers` (String, CSV e.g. `"18"` or `""`)
  - `widget_bonus_label` (String, e.g. `"PB"`, `"MB"`, `"★"`, or `""`)
  - `widget_last_updated` (String, e.g. `"Updated 7:15 AM"`)
  - `widget_ticket_matches` (String)
  - `widget_has_win` (Boolean)
