import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/lottery_models.dart';

/// Persists tickets, user preferences, favorites, pinned widget game, and
/// cached draw histories via [SharedPreferences].
class StorageService {
  static const String _ticketsKey = 'lottopulse_tickets_v1';
  static const String _favoritesKey = 'lottopulse_favorites_v1';
  static const String _pinnedWidgetGameKey = 'lottopulse_pinned_widget_game_v1';
  static const String _cachedDrawsKey = 'lottopulse_cached_draws_v1';
  static const String _lastRefreshKey = 'lottopulse_last_refresh_v1';
  static const String _darkModeKey = 'lottopulse_dark_mode_v1';
  static const String _notificationsKey = 'lottopulse_notifications_v1';

  Future<SharedPreferences> _prefs() => SharedPreferences.getInstance();

  Future<List<LotteryTicket>?> loadTickets() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_ticketsKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(LotteryTicket.fromJson)
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveTickets(List<LotteryTicket> tickets) async {
    final prefs = await _prefs();
    final encoded = jsonEncode(tickets.map((t) => t.toJson()).toList());
    await prefs.setString(_ticketsKey, encoded);
  }

  Future<Set<String>?> loadFavoriteGameIds() async {
    final prefs = await _prefs();
    final list = prefs.getStringList(_favoritesKey);
    if (list == null) return null;
    return list.toSet();
  }

  Future<void> saveFavoriteGameIds(Set<String> favoriteIds) async {
    final prefs = await _prefs();
    await prefs.setStringList(_favoritesKey, favoriteIds.toList()..sort());
  }

  Future<String?> loadPinnedWidgetGameId() async {
    final prefs = await _prefs();
    return prefs.getString(_pinnedWidgetGameKey);
  }

  Future<void> savePinnedWidgetGameId(String gameId) async {
    final prefs = await _prefs();
    await prefs.setString(_pinnedWidgetGameKey, gameId);
  }

  Future<Map<String, List<DrawResult>>?> loadCachedDraws() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_cachedDrawsKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final result = <String, List<DrawResult>>{};
      for (final entry in decoded.entries) {
        final list = entry.value;
        if (list is! List) continue;
        result[entry.key] = list
            .whereType<Map<String, dynamic>>()
            .map(DrawResult.fromJson)
            .toList();
      }
      return result.isEmpty ? null : result;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCachedDraws(Map<String, List<DrawResult>> draws) async {
    final prefs = await _prefs();
    final map = <String, dynamic>{
      for (final entry in draws.entries)
        entry.key: entry.value.map((d) => d.toJson()).toList(),
    };
    await prefs.setString(_cachedDrawsKey, jsonEncode(map));
  }

  Future<DateTime?> loadLastRefreshAt() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_lastRefreshKey);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> saveLastRefreshAt(DateTime timestamp) async {
    final prefs = await _prefs();
    await prefs.setString(_lastRefreshKey, timestamp.toIso8601String());
  }

  Future<bool?> loadDarkModeEnabled() async {
    final prefs = await _prefs();
    return prefs.getBool(_darkModeKey);
  }

  Future<void> saveDarkModeEnabled(bool enabled) async {
    final prefs = await _prefs();
    await prefs.setBool(_darkModeKey, enabled);
  }

  Future<bool?> loadNotificationsEnabled() async {
    final prefs = await _prefs();
    return prefs.getBool(_notificationsKey);
  }

  Future<void> saveNotificationsEnabled(bool enabled) async {
    final prefs = await _prefs();
    await prefs.setBool(_notificationsKey, enabled);
  }
}
