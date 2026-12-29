import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

import '../core/widget_keys.dart';
import '../models/lottery_models.dart';
import 'lottery_api_service.dart';
import 'lottery_seed_data.dart';
import 'storage_service.dart';

/// Top-level background callback invoked by `home_widget` when the user taps
/// the native widget refresh button (`lottopulse://widget/refresh`).
@pragma('vm:entry-point')
Future<void> lotteryWidgetBackgroundCallback(Uri? uri) async {
  if (uri == null) return;
  final isRefresh = uri.toString() == WidgetKeys.refreshUri ||
      (uri.scheme == WidgetKeys.uriScheme &&
          uri.host == 'widget' &&
          uri.path == '/refresh');
  if (!isRefresh) return;

  final storage = StorageService();
  final api = LotteryApiService();
  final widgetSync = WidgetSyncService();

  try {
    final pinnedGameId =
        await storage.loadPinnedWidgetGameId() ?? 'powerball';
    final cachedDraws = await storage.loadCachedDraws();
    final tickets = await storage.loadTickets() ?? LotterySeedData.initialTickets();

    final result = await api.fetchLatest(cachedDraws: cachedDraws);
    final now = DateTime.now();

    await storage.saveCachedDraws(result.draws);
    await storage.saveLastRefreshAt(now);

    final game = result.games.firstWhere(
      (g) => g.id == pinnedGameId,
      orElse: () => result.games.first,
    );
    final history = result.draws[game.id] ?? const [];
    final latestDraw = history.isNotEmpty ? history.first : null;
    final gameTickets = tickets.where((t) => t.gameId == game.id).toList();

    final payload = WidgetSyncService.composePayload(
      game: game,
      latestDraw: latestDraw,
      gameTickets: gameTickets,
      lastUpdated: WidgetSyncService.formatUpdatedLabel(now),
    );
    await widgetSync.syncPayload(payload);
  } catch (e) {
    debugPrint('lotteryWidgetBackgroundCallback failed: $e');
  }
}

/// Bridges Flutter state with the native Android home-screen widget via
/// `package:home_widget`. All platform calls are safely guarded for tests and
/// non-mobile environments.
class WidgetSyncService {
  const WidgetSyncService();

  bool get _isMobilePlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Parses a game ID from a widget deep-link URI such as
  /// `lottopulse://app/game/powerball`.
  static String? parseGameIdFromUri(Uri? uri) {
    if (uri == null) return null;
    if (uri.scheme.toLowerCase() != WidgetKeys.uriScheme) return null;
    if (uri.host.toLowerCase() != 'app') return null;
    final segments = uri.pathSegments;
    if (segments.length >= 2 && segments[0] == 'game') {
      final id = segments[1].trim();
      return id.isEmpty ? null : id;
    }
    return null;
  }

  /// Formats a refresh timestamp for the widget footer.
  static String formatUpdatedLabel(DateTime? timestamp) {
    if (timestamp == null) return 'Not synced yet';
    final diff = DateTime.now().difference(timestamp);
    if (diff.inSeconds.abs() < 60) {
      return 'Just now';
    }
    return 'Updated ${DateFormat('h:mm a').format(timestamp)}';
  }

  /// Builds a consistent [WidgetSyncPayload] shared between the app store and
  /// background refresh isolate.
  static WidgetSyncPayload composePayload({
    required LotteryGame game,
    required DrawResult? latestDraw,
    required List<LotteryTicket> gameTickets,
    required String lastUpdated,
  }) {
    String padList(List<int> nums) =>
        nums.map((n) => n.toString().padLeft(2, '0')).join(',');

    final numbersCsv =
        latestDraw != null ? padList(latestDraw.mainNumbers) : '';
    final bonusNumbersCsv =
        latestDraw != null ? padList(latestDraw.bonusNumbers) : '';
    final drawDate =
        latestDraw != null ? latestDraw.formattedDrawDate : 'Pending';
    final nextDraw = DateFormat('EEE, MMM d · h:mm a').format(game.nextDrawAt);

    var hasWin = false;
    var ticketMatches = 'No saved tickets';
    if (gameTickets.isNotEmpty && latestDraw != null) {
      MatchResult? best;
      var winCount = 0;
      for (final ticket in gameTickets) {
        final match = LotteryApiService.evaluateTicket(ticket, latestDraw, game);
        if (match.isWinner) winCount++;
        if (best == null || match.rankScore > best.rankScore) {
          best = match;
        }
      }
      if (winCount > 0 && best != null) {
        hasWin = true;
        ticketMatches = winCount == 1
            ? '1 winning ticket (${best.prizeTier})'
            : '$winCount winning tickets · Best: ${best.prizeTier}';
      } else {
        final count = gameTickets.length;
        ticketMatches = count == 1
            ? '1 ticket checked · No match'
            : '$count tickets checked · No match';
      }
    } else if (gameTickets.isNotEmpty) {
      final count = gameTickets.length;
      ticketMatches = count == 1 ? '1 saved ticket' : '$count saved tickets';
    }

    return WidgetSyncPayload(
      gameId: game.id,
      gameName: game.name,
      region: game.region,
      accentHex: game.accentHex,
      jackpot: game.formattedJackpot,
      drawDate: drawDate,
      nextDraw: nextDraw,
      numbersCsv: numbersCsv,
      bonusNumbersCsv: bonusNumbersCsv,
      bonusLabel: game.bonusLabel,
      lastUpdated: lastUpdated,
      ticketMatches: ticketMatches,
      hasWin: hasWin,
    );
  }

  /// Writes all 13 shared keys and requests a native widget redraw.
  Future<bool> syncPayload(WidgetSyncPayload payload) async {
    if (!_isMobilePlatform) return false;
    try {
      await Future.wait([
        HomeWidget.saveWidgetData<String>(WidgetKeys.gameId, payload.gameId),
        HomeWidget.saveWidgetData<String>(
          WidgetKeys.gameName,
          payload.gameName,
        ),
        HomeWidget.saveWidgetData<String>(WidgetKeys.region, payload.region),
        HomeWidget.saveWidgetData<String>(
          WidgetKeys.accentColor,
          payload.accentHex,
        ),
        HomeWidget.saveWidgetData<String>(WidgetKeys.jackpot, payload.jackpot),
        HomeWidget.saveWidgetData<String>(
          WidgetKeys.drawDate,
          payload.drawDate,
        ),
        HomeWidget.saveWidgetData<String>(
          WidgetKeys.nextDraw,
          payload.nextDraw,
        ),
        HomeWidget.saveWidgetData<String>(
          WidgetKeys.numbers,
          payload.numbersCsv,
        ),
        HomeWidget.saveWidgetData<String>(
          WidgetKeys.bonusNumbers,
          payload.bonusNumbersCsv,
        ),
        HomeWidget.saveWidgetData<String>(
          WidgetKeys.bonusLabel,
          payload.bonusLabel,
        ),
        HomeWidget.saveWidgetData<String>(
          WidgetKeys.lastUpdated,
          payload.lastUpdated,
        ),
        HomeWidget.saveWidgetData<String>(
          WidgetKeys.ticketMatches,
          payload.ticketMatches,
        ),
        HomeWidget.saveWidgetData<bool>(WidgetKeys.hasWin, payload.hasWin),
      ]);

      final updated = await HomeWidget.updateWidget(
        name: WidgetKeys.androidProviderName,
        androidName: WidgetKeys.androidProviderName,
        qualifiedAndroidName: WidgetKeys.qualifiedAndroidProviderName,
      );
      return updated ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Whether the current launcher supports pinning widgets directly.
  Future<bool> isRequestPinWidgetSupported() async {
    if (!_isMobilePlatform) return false;
    try {
      return await HomeWidget.isRequestPinWidgetSupported() ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Requests the OS launcher to pin the LottoPulse widget to the home screen.
  Future<bool> requestPinWidget() async {
    if (!_isMobilePlatform) return false;
    try {
      await HomeWidget.requestPinWidget(
        name: WidgetKeys.androidProviderName,
        androidName: WidgetKeys.androidProviderName,
        qualifiedAndroidName: WidgetKeys.qualifiedAndroidProviderName,
      );
      return true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Registers the top-level background interactivity callback.
  Future<void> registerBackgroundCallback() async {
    if (!_isMobilePlatform) return;
    try {
      await HomeWidget.registerInteractivityCallback(
        lotteryWidgetBackgroundCallback,
      );
    } on MissingPluginException {
      // Safe no-op in non-plugin environments.
    } on PlatformException {
      // Safe no-op when unsupported by host platform.
    } catch (_) {
      // Safe no-op.
    }
  }

  /// Reads the deep-link game ID if the app was launched from the widget.
  Future<String?> getInitialGameIdFromWidget() async {
    if (!_isMobilePlatform) return null;
    try {
      final uri = await HomeWidget.initiallyLaunchedFromHomeWidget();
      return parseGameIdFromUri(uri);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Stream of game IDs emitted when the user taps the home-screen widget
  /// while the app is running.
  Stream<String?> get gameIdClicks {
    if (!_isMobilePlatform) return const Stream<String?>.empty();
    try {
      return HomeWidget.widgetClicked
          .map(parseGameIdFromUri)
          .handleError((_) {});
    } catch (_) {
      return const Stream<String?>.empty();
    }
  }
}
