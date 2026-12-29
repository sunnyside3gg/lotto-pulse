import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/lottery_models.dart';
import '../services/lottery_api_service.dart';
import '../services/lottery_seed_data.dart';
import '../services/storage_service.dart';
import '../services/widget_sync_service.dart';

/// Central application state managing lottery games, draw histories, saved
/// tickets, analytics, user preferences, deep links, and home-screen widget sync.
class LotteryStore extends ChangeNotifier {
  LotteryStore({
    LotteryApiService? apiService,
    StorageService? storageService,
    WidgetSyncService? widgetSyncService,
  })  : _apiService = apiService ?? LotteryApiService(),
        _storageService = storageService ?? StorageService(),
        _widgetSyncService = widgetSyncService ?? const WidgetSyncService(),
        _games = LotterySeedData.initialGames(),
        _draws = LotterySeedData.initialDraws(),
        _tickets = const [];

  final LotteryApiService _apiService;
  final StorageService _storageService;
  final WidgetSyncService _widgetSyncService;

  bool _disposed = false;
  bool _isInitialized = false;
  bool _isRefreshing = false;
  String? _lastError;
  DataSourceMode _dataSourceMode = DataSourceMode.simulated;
  DateTime? _lastRefreshedAt;
  List<LotteryGame> _games;
  Map<String, List<DrawResult>> _draws;
  Set<String> _favoriteGameIds = {'powerball', 'pcso_658'};
  List<LotteryTicket> _tickets;
  String _pinnedWidgetGameId = 'powerball';
  bool _isWidgetPinSupported = false;
  bool _darkModeEnabled = true;
  bool _notificationsEnabled = true;
  String? _pendingDeepLinkGameId;
  StreamSubscription<String?>? _widgetClickSub;

  // --- State Getters ---

  bool get isInitialized => _isInitialized;
  bool get isRefreshing => _isRefreshing;
  String? get lastError => _lastError;
  DataSourceMode get dataSourceMode => _dataSourceMode;
  DateTime? get lastRefreshedAt => _lastRefreshedAt;
  List<LotteryGame> get games => List<LotteryGame>.unmodifiable(_games);
  Set<String> get favoriteGameIds =>
      Set<String>.unmodifiable(_favoriteGameIds);
  List<LotteryTicket> get tickets =>
      List<LotteryTicket>.unmodifiable(_tickets);
  String get pinnedWidgetGameId => _pinnedWidgetGameId;
  bool get isWidgetPinSupported => _isWidgetPinSupported;
  bool get darkModeEnabled => _darkModeEnabled;
  bool get notificationsEnabled => _notificationsEnabled;
  String? get pendingDeepLinkGameId => _pendingDeepLinkGameId;

  int get winningTicketsCount {
    var count = 0;
    for (final ticket in _tickets) {
      final best = getBestMatchForTicket(ticket);
      if (best != null && best.isWinner) count++;
    }
    return count;
  }

  String get formattedLastRefreshed =>
      WidgetSyncService.formatUpdatedLabel(_lastRefreshedAt);

  // --- Lifecycle ---

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      final loadedTickets = await _storageService.loadTickets();
      final loadedFavorites = await _storageService.loadFavoriteGameIds();
      final loadedPinned = await _storageService.loadPinnedWidgetGameId();
      final loadedDraws = await _storageService.loadCachedDraws();
      final loadedRefresh = await _storageService.loadLastRefreshAt();
      final loadedDark = await _storageService.loadDarkModeEnabled();
      final loadedNotif = await _storageService.loadNotificationsEnabled();

      _games = LotterySeedData.initialGames();

      if (loadedDraws != null && loadedDraws.isNotEmpty) {
        final seedDraws = LotterySeedData.initialDraws();
        _draws = {
          for (final game in _games)
            game.id: _sortDrawsNewestFirst(
              loadedDraws[game.id] ?? seedDraws[game.id] ?? const [],
            ),
        };
        _dataSourceMode = DataSourceMode.cached;
      } else {
        _draws = LotterySeedData.initialDraws();
        _dataSourceMode = DataSourceMode.simulated;
      }

      if (loadedTickets != null) {
        _tickets = List<LotteryTicket>.from(loadedTickets);
      } else {
        _tickets = LotterySeedData.initialTickets();
        await _storageService.saveTickets(_tickets);
      }

      if (loadedFavorites != null) {
        _favoriteGameIds = loadedFavorites;
      }
      if (loadedPinned != null && gameById(loadedPinned) != null) {
        _pinnedWidgetGameId = loadedPinned;
      }
      if (loadedRefresh != null) {
        _lastRefreshedAt = loadedRefresh;
      }
      if (loadedDark != null) {
        _darkModeEnabled = loadedDark;
      }
      if (loadedNotif != null) {
        _notificationsEnabled = loadedNotif;
      }

      _isWidgetPinSupported =
          await _widgetSyncService.isRequestPinWidgetSupported();
      await _widgetSyncService.registerBackgroundCallback();

      final initialGameId = await _widgetSyncService.getInitialGameIdFromWidget();
      if (initialGameId != null && gameById(initialGameId) != null) {
        _pendingDeepLinkGameId = initialGameId;
      }

      _widgetClickSub?.cancel();
      _widgetClickSub = _widgetSyncService.gameIdClicks.listen((gameId) {
        if (gameId != null && gameById(gameId) != null) {
          _pendingDeepLinkGameId = gameId;
          _safeNotify();
        }
      });

      _isInitialized = true;
      _safeNotify();

      unawaited(syncWidgetNow());
    } catch (e) {
      _lastError = 'Failed to initialize LottoPulse data: $e';
      _isInitialized = true;
      _safeNotify();
    }
  }

  // --- Query Helpers ---

  LotteryGame? gameById(String id) {
    for (final game in _games) {
      if (game.id == id) return game;
    }
    return null;
  }

  List<LotteryGame> filteredGames(LotteryRegionFilter filter) {
    switch (filter) {
      case LotteryRegionFilter.all:
        return games;
      case LotteryRegionFilter.favorites:
        return _games
            .where((g) => _favoriteGameIds.contains(g.id))
            .toList(growable: false);
      case LotteryRegionFilter.international:
        return _games.where((g) => !g.isPhilippines).toList(growable: false);
      case LotteryRegionFilter.philippines:
        return _games.where((g) => g.isPhilippines).toList(growable: false);
    }
  }

  DrawResult? getLatestDraw(String gameId) {
    final history = _draws[gameId];
    if (history == null || history.isEmpty) return null;
    return history.first;
  }

  List<DrawResult> getDrawHistory(String gameId) {
    final history = _draws[gameId];
    if (history == null || history.isEmpty) return const [];
    return List<DrawResult>.unmodifiable(history);
  }

  List<LotteryTicket> ticketsForGame(String gameId) {
    return _tickets
        .where((t) => t.gameId == gameId)
        .toList(growable: false);
  }

  List<MatchResult> getMatchesForTicket(LotteryTicket ticket) {
    final game = gameById(ticket.gameId);
    final history = _draws[ticket.gameId];
    if (game == null || history == null || history.isEmpty) return const [];
    return history
        .map((draw) => LotteryApiService.evaluateTicket(ticket, draw, game))
        .toList(growable: false);
  }

  MatchResult? getLatestMatchForTicket(LotteryTicket ticket) {
    final game = gameById(ticket.gameId);
    final latest = getLatestDraw(ticket.gameId);
    if (game == null || latest == null) return null;
    return LotteryApiService.evaluateTicket(ticket, latest, game);
  }

  MatchResult? getBestMatchForTicket(LotteryTicket ticket) {
    final matches = getMatchesForTicket(ticket);
    if (matches.isEmpty) return null;
    var best = matches.first;
    for (final match in matches.skip(1)) {
      if (match.rankScore > best.rankScore ||
          (match.rankScore == best.rankScore &&
              match.drawDate.isAfter(best.drawDate))) {
        best = match;
      }
    }
    return best;
  }

  GameAnalytics getAnalytics(String gameId) {
    final game = gameById(gameId);
    if (game == null) {
      return GameAnalytics(
        gameId: gameId,
        totalDrawsAnalyzed: 0,
        hotNumbers: const [],
        coldNumbers: const [],
        overdueNumbers: const [],
        oddRatio: 0.0,
        highRatio: 0.0,
      );
    }
    return LotteryApiService.computeAnalytics(
      game,
      _draws[gameId] ?? const [],
    );
  }

  WidgetSyncPayload buildWidgetPayload({String? gameId}) {
    final targetId = gameId ?? _pinnedWidgetGameId;
    final game = gameById(targetId) ?? _games.first;
    final latestDraw = getLatestDraw(game.id);
    final gameTickets = ticketsForGame(game.id);
    return WidgetSyncService.composePayload(
      game: game,
      latestDraw: latestDraw,
      gameTickets: gameTickets,
      lastUpdated: formattedLastRefreshed,
    );
  }

  ({List<int> main, List<int> bonus}) generateQuickPick(String gameId) {
    final game = gameById(gameId);
    if (game == null) {
      return (main: const <int>[], bonus: const <int>[]);
    }
    return LotteryApiService.generateQuickPick(game);
  }

  // --- Actions ---

  Future<void> refreshAll() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    _lastError = null;
    _safeNotify();

    try {
      final result = await _apiService.fetchLatest(
        existingGames: _games,
        cachedDraws: _draws,
      );
      _games = result.games;
      _draws = {
        for (final entry in result.draws.entries)
          entry.key: _sortDrawsNewestFirst(entry.value),
      };
      _dataSourceMode = result.mode;
      _lastRefreshedAt = DateTime.now();

      await _storageService.saveCachedDraws(_draws);
      await _storageService.saveLastRefreshAt(_lastRefreshedAt!);
      await syncWidgetNow();
    } catch (e) {
      _lastError = 'Refresh failed: $e';
    } finally {
      _isRefreshing = false;
      _safeNotify();
    }
  }

  Future<void> refreshGame(String gameId) async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    _lastError = null;
    _safeNotify();

    try {
      final result = await _apiService.fetchLatest(
        existingGames: _games,
        cachedDraws: _draws,
      );
      final updatedHistory = result.draws[gameId];
      if (updatedHistory != null && updatedHistory.isNotEmpty) {
        _draws = Map<String, List<DrawResult>>.from(_draws)
          ..[gameId] = _sortDrawsNewestFirst(updatedHistory);
      }
      final updatedGame = result.games.where((g) => g.id == gameId).firstOrNull;
      if (updatedGame != null) {
        _games = _games
            .map((g) => g.id == gameId ? updatedGame : g)
            .toList(growable: false);
      }
      _dataSourceMode = result.mode;
      _lastRefreshedAt = DateTime.now();

      await _storageService.saveCachedDraws(_draws);
      await _storageService.saveLastRefreshAt(_lastRefreshedAt!);
      if (gameId == _pinnedWidgetGameId) {
        await syncWidgetNow();
      }
    } catch (e) {
      _lastError = 'Refresh failed: $e';
    } finally {
      _isRefreshing = false;
      _safeNotify();
    }
  }

  Future<LotteryTicket> addTicket({
    required String gameId,
    required List<int> mainNumbers,
    required List<int> bonusNumbers,
    String label = '',
    bool isQuickPick = false,
  }) async {
    final cleanLabel = label.trim().isEmpty
        ? (isQuickPick
            ? 'Quick Pick #${ticketsForGame(gameId).length + 1}'
            : 'My Ticket #${ticketsForGame(gameId).length + 1}')
        : label.trim();

    final ticket = LotteryTicket(
      id: 'ticket_${DateTime.now().microsecondsSinceEpoch}',
      gameId: gameId,
      mainNumbers: mainNumbers,
      bonusNumbers: bonusNumbers,
      label: cleanLabel,
      createdAt: DateTime.now(),
      isQuickPick: isQuickPick,
    );

    _tickets = [ticket, ..._tickets];
    await _storageService.saveTickets(_tickets);
    _safeNotify();

    if (gameId == _pinnedWidgetGameId) {
      unawaited(syncWidgetNow());
    }
    return ticket;
  }

  Future<void> restoreTicket(LotteryTicket ticket) async {
    if (_tickets.any((t) => t.id == ticket.id)) return;
    _tickets = [ticket, ..._tickets];
    await _storageService.saveTickets(_tickets);
    _safeNotify();

    if (ticket.gameId == _pinnedWidgetGameId) {
      unawaited(syncWidgetNow());
    }
  }

  Future<void> deleteTicket(String ticketId) async {
    final removed = _tickets.where((t) => t.id == ticketId).firstOrNull;
    if (removed == null) return;
    _tickets = _tickets.where((t) => t.id != ticketId).toList();
    await _storageService.saveTickets(_tickets);
    _safeNotify();

    if (removed.gameId == _pinnedWidgetGameId) {
      unawaited(syncWidgetNow());
    }
  }

  Future<void> toggleFavoriteGame(String gameId) async {
    final next = Set<String>.from(_favoriteGameIds);
    if (next.contains(gameId)) {
      next.remove(gameId);
    } else {
      next.add(gameId);
    }
    _favoriteGameIds = next;
    await _storageService.saveFavoriteGameIds(_favoriteGameIds);
    _safeNotify();
  }

  Future<void> setPinnedWidgetGame(String gameId) async {
    if (gameById(gameId) == null) return;
    _pinnedWidgetGameId = gameId;
    await _storageService.savePinnedWidgetGameId(gameId);
    _safeNotify();
    await syncWidgetNow();
  }

  Future<bool> syncWidgetNow() async {
    final payload = buildWidgetPayload();
    return _widgetSyncService.syncPayload(payload);
  }

  Future<bool> pinWidgetToHomeScreen() async {
    await syncWidgetNow();
    return _widgetSyncService.requestPinWidget();
  }

  Future<void> setDarkMode(bool enabled) async {
    _darkModeEnabled = enabled;
    await _storageService.saveDarkModeEnabled(enabled);
    _safeNotify();
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    await _storageService.saveNotificationsEnabled(enabled);
    _safeNotify();
  }

  void consumeDeepLink() {
    if (_pendingDeepLinkGameId == null) return;
    _pendingDeepLinkGameId = null;
    _safeNotify();
  }

  void clearError() {
    if (_lastError == null) return;
    _lastError = null;
    _safeNotify();
  }

  @override
  void dispose() {
    _disposed = true;
    _widgetClickSub?.cancel();
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  static List<DrawResult> _sortDrawsNewestFirst(List<DrawResult> draws) {
    final copy = List<DrawResult>.from(draws);
    copy.sort((a, b) => b.drawDate.compareTo(a.drawDate));
    return copy;
  }
}
