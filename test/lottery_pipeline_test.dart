import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lotto_pulse/src/models/lottery_models.dart';
import 'package:lotto_pulse/src/services/lottery_api_service.dart';
import 'package:lotto_pulse/src/services/lottery_seed_data.dart';
import 'package:lotto_pulse/src/services/storage_service.dart';
import 'package:lotto_pulse/src/services/widget_sync_service.dart';
import 'package:lotto_pulse/src/state/lottery_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeWidgetSyncService extends WidgetSyncService {
  _FakeWidgetSyncService({
    required this.pinSupported,
    this.initialGameId,
  });

  final bool pinSupported;
  final String? initialGameId;
  final List<WidgetSyncPayload> syncedPayloads = [];
  bool pinRequested = false;
  bool callbackRegistered = false;
  final StreamController<String?> clickController =
      StreamController<String?>.broadcast();

  @override
  Future<bool> syncPayload(WidgetSyncPayload payload) async {
    syncedPayloads.add(payload);
    return true;
  }

  @override
  Future<bool> isRequestPinWidgetSupported() async => pinSupported;

  @override
  Future<bool> requestPinWidget() async {
    pinRequested = true;
    return pinSupported;
  }

  @override
  Future<void> registerBackgroundCallback() async {
    callbackRegistered = true;
  }

  @override
  Future<String?> getInitialGameIdFromWidget() async => initialGameId;

  @override
  Stream<String?> get gameIdClicks => clickController.stream;

  Future<void> dispose() => clickController.close();
}

class _FakeLotteryApiService extends LotteryApiService {
  _FakeLotteryApiService({
    this.mode = DataSourceMode.live,
  }) : super(client: MockClient((_) async => http.Response('[]', 200)));

  final DataSourceMode mode;
  int fetchCalls = 0;

  @override
  Future<({
    List<LotteryGame> games,
    Map<String, List<DrawResult>> draws,
    DataSourceMode mode,
  })> fetchLatest({
    List<LotteryGame>? existingGames,
    Map<String, List<DrawResult>>? cachedDraws,
  }) async {
    fetchCalls++;
    final games = List<LotteryGame>.from(
      existingGames ?? LotterySeedData.initialGames(),
    );
    final draws = {
      for (final entry in (cachedDraws ?? LotterySeedData.initialDraws()).entries)
        entry.key: List<DrawResult>.from(entry.value),
    };
    return (games: games, draws: draws, mode: mode);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Models JSON & formatting', () {
    test('LotteryGame roundtrip and getters', () {
      final game = LotterySeedData.initialGames().firstWhere(
        (g) => g.id == 'pcso_658',
      );
      expect(game.isPhilippines, isTrue);
      expect(game.formattedJackpot, '₱185M');

      final json = game.toJson();
      final decoded = LotteryGame.fromJson(json);
      expect(decoded.id, game.id);
      expect(decoded.name, game.name);
      expect(decoded.mainCount, game.mainCount);
      expect(decoded.estimatedJackpotMillions, game.estimatedJackpotMillions);
      expect(decoded.nextDrawAt, game.nextDrawAt);
      expect(decoded.copyWith(estimatedJackpotMillions: 1200).formattedJackpot,
          '₱1.2B');
    });

    test('DrawResult sorts numbers and roundtrips JSON', () {
      final draw = DrawResult(
        id: 'd1',
        gameId: 'powerball',
        drawDate: DateTime(2026, 12, 21, 22, 59),
        mainNumbers: [62, 7, 41, 14, 23],
        bonusNumbers: [18],
        jackpotMillions: 412,
        winnersCount: 2,
        multiplier: '3x',
      );
      expect(draw.mainNumbers, [7, 14, 23, 41, 62]);
      expect(draw.formattedDrawDate, 'Mon, Dec 21');
      expect(draw.formattedJackpot(r'$'), r'$412M');

      final decoded = DrawResult.fromJson(draw.toJson());
      expect(decoded.id, draw.id);
      expect(decoded.mainNumbers, [7, 14, 23, 41, 62]);
      expect(decoded.bonusNumbers, [18]);
      expect(decoded.multiplier, '3x');
    });

    test('LotteryTicket sorts numbers and roundtrips JSON', () {
      final ticket = LotteryTicket(
        id: 't1',
        gameId: 'euromillions',
        mainNumbers: [49, 5, 27, 16, 38],
        bonusNumbers: [11, 3],
        label: 'Test Ticket',
        createdAt: DateTime(2026, 12, 20, 12, 0),
        isQuickPick: true,
      );
      expect(ticket.mainNumbers, [5, 16, 27, 38, 49]);
      expect(ticket.bonusNumbers, [3, 11]);

      final decoded = LotteryTicket.fromJson(ticket.toJson());
      expect(decoded.label, 'Test Ticket');
      expect(decoded.isQuickPick, isTrue);
      expect(decoded.copyWith(label: 'Renamed').label, 'Renamed');
    });
  });

  group('LotterySeedData invariants', () {
    test('contains 6 games with 12 valid historical draws each', () {
      final games = LotterySeedData.initialGames();
      final draws = LotterySeedData.initialDraws();
      expect(games.length, 6);

      for (final game in games) {
        final history = draws[game.id];
        expect(history, isNotNull, reason: 'Missing draws for ${game.id}');
        expect(history!.length, 12, reason: 'Expected 12 draws for ${game.id}');
        for (final draw in history) {
          expect(draw.mainNumbers.length, game.mainCount);
          expect(draw.mainNumbers.toSet().length, game.mainCount);
          expect(
            draw.mainNumbers.every((n) => n >= 1 && n <= game.mainMax),
            isTrue,
          );
          expect(draw.bonusNumbers.length, game.bonusCount);
          if (game.bonusCount > 0) {
            expect(
              draw.bonusNumbers.every((n) => n >= 1 && n <= game.bonusMax),
              isTrue,
            );
          }
        }
      }
    });

    test('includes 4 initial tickets with at least 2 winning matches', () {
      final games = {for (final g in LotterySeedData.initialGames()) g.id: g};
      final draws = LotterySeedData.initialDraws();
      final tickets = LotterySeedData.initialTickets();
      expect(tickets.length, 4);

      final winners = tickets.where((t) {
        final game = games[t.gameId]!;
        final latest = draws[t.gameId]!.first;
        return LotteryApiService.evaluateTicket(t, latest, game).isWinner;
      }).toList();
      expect(winners.length, greaterThanOrEqualTo(2));
    });
  });

  group('LotteryApiService.evaluateTicket', () {
    final games = {for (final g in LotterySeedData.initialGames()) g.id: g};

    test('detects jackpot, partial + bonus, bonus-only, and non-winning', () {
      final pb = games['powerball']!;
      final draw = DrawResult(
        id: 'd_pb',
        gameId: 'powerball',
        drawDate: DateTime(2026, 12, 21),
        mainNumbers: [62, 7, 41, 14, 23],
        bonusNumbers: [18],
        jackpotMillions: 412,
        winnersCount: 0,
      );

      final jackpot = LotteryApiService.evaluateTicket(
        LotteryTicket(
          id: 't_jp',
          gameId: 'powerball',
          mainNumbers: [41, 7, 62, 23, 14],
          bonusNumbers: [18],
          label: 'JP',
          createdAt: DateTime(2026, 12, 20),
          isQuickPick: false,
        ),
        draw,
        pb,
      );
      expect(jackpot.isWinner, isTrue);
      expect(jackpot.prizeTier, 'JACKPOT!');
      expect(jackpot.rankScore, 1000);

      final partial = LotteryApiService.evaluateTicket(
        LotteryTicket(
          id: 't_3pb',
          gameId: 'powerball',
          mainNumbers: [7, 19, 23, 41, 58],
          bonusNumbers: [18],
          label: '3+PB',
          createdAt: DateTime(2026, 12, 20),
          isQuickPick: false,
        ),
        draw,
        pb,
      );
      expect(partial.isWinner, isTrue);
      expect(partial.prizeTier, 'Match 3 + PB');
      expect(partial.matchedMain, [7, 23, 41]);
      expect(partial.matchedBonus, [18]);

      final bonusOnly = LotteryApiService.evaluateTicket(
        LotteryTicket(
          id: 't_pb',
          gameId: 'powerball',
          mainNumbers: [1, 2, 3, 4, 5],
          bonusNumbers: [18],
          label: 'PB only',
          createdAt: DateTime(2026, 12, 20),
          isQuickPick: false,
        ),
        draw,
        pb,
      );
      expect(bonusOnly.isWinner, isTrue);
      expect(bonusOnly.prizeTier, 'Match PB');

      final miss = LotteryApiService.evaluateTicket(
        LotteryTicket(
          id: 't_miss',
          gameId: 'powerball',
          mainNumbers: [1, 2, 3, 4, 5],
          bonusNumbers: [9],
          label: 'Miss',
          createdAt: DateTime(2026, 12, 20),
          isQuickPick: false,
        ),
        draw,
        pb,
      );
      expect(miss.isWinner, isFalse);
      expect(miss.prizeTier, 'No Match');

      expect(jackpot.rankScore, greaterThan(partial.rankScore));
      expect(partial.rankScore, greaterThan(bonusOnly.rankScore));
      expect(bonusOnly.rankScore, greaterThan(miss.rankScore));
    });

    test('evaluates EuroMillions multi-bonus and PCSO no-bonus games', () {
      final em = games['euromillions']!;
      final emDraw = LotterySeedData.initialDraws()['euromillions']!.first;
      final emMatch = LotteryApiService.evaluateTicket(
        LotteryTicket(
          id: 't_em',
          gameId: 'euromillions',
          mainNumbers: [5, 16, 1, 2, 4],
          bonusNumbers: [3, 11],
          label: 'EM',
          createdAt: DateTime(2026, 12, 17),
          isQuickPick: false,
        ),
        emDraw,
        em,
      );
      expect(emMatch.isWinner, isTrue);
      expect(emMatch.prizeTier, 'Match 2 + 2 ★');

      final pcso = games['pcso_658']!;
      final pcsoDraw = LotterySeedData.initialDraws()['pcso_658']!.first;
      final pcsoMatch = LotteryApiService.evaluateTicket(
        LotteryTicket(
          id: 't_658',
          gameId: 'pcso_658',
          mainNumbers: [4, 15, 22, 39, 47, 51],
          bonusNumbers: [],
          label: 'PCSO',
          createdAt: DateTime(2026, 12, 19),
          isQuickPick: false,
        ),
        pcsoDraw,
        pcso,
      );
      expect(pcsoMatch.isWinner, isTrue);
      expect(pcsoMatch.prizeTier, 'Match 4');
      expect(pcsoMatch.matchedMain, [4, 15, 22, 47]);
    });
  });

  group('LotteryApiService analytics & quick pick', () {
    final pb = LotterySeedData.initialGames().first;

    test('computeAnalytics handles populated and empty draws safely', () {
      final empty = LotteryApiService.computeAnalytics(pb, const []);
      expect(empty.totalDrawsAnalyzed, 0);
      expect(empty.hotNumbers, isEmpty);
      expect(empty.coldNumbers, isEmpty);
      expect(empty.overdueNumbers, isEmpty);
      expect(empty.oddRatio, 0.0);
      expect(empty.highRatio, 0.0);

      final draws = LotterySeedData.initialDraws()['powerball']!;
      final analytics = LotteryApiService.computeAnalytics(pb, draws);
      expect(analytics.totalDrawsAnalyzed, 12);
      expect(analytics.hotNumbers.length, 8);
      expect(analytics.coldNumbers.length, 8);
      expect(analytics.overdueNumbers.length, 6);
      expect(analytics.oddRatio, inInclusiveRange(0.0, 1.0));
      expect(analytics.highRatio, inInclusiveRange(0.0, 1.0));
      expect(
        analytics.hotNumbers.first.frequency,
        greaterThanOrEqualTo(analytics.hotNumbers.last.frequency),
      );
      expect(
        analytics.overdueNumbers.first.drawsSinceLastSeen,
        greaterThanOrEqualTo(analytics.overdueNumbers.last.drawsSinceLastSeen),
      );
    });

    test('generateQuickPick produces unique sorted numbers in range', () {
      final rng = math.Random(42);
      for (final game in LotterySeedData.initialGames()) {
        final pick = LotteryApiService.generateQuickPick(game, random: rng);
        expect(pick.main.length, game.mainCount);
        expect(pick.main.toSet().length, game.mainCount);
        expect(pick.main.every((n) => n >= 1 && n <= game.mainMax), isTrue);
        final sortedMain = List<int>.from(pick.main)..sort();
        expect(pick.main, sortedMain);

        expect(pick.bonus.length, game.bonusCount);
        if (game.bonusCount > 0) {
          expect(pick.bonus.toSet().length, game.bonusCount);
          expect(
            pick.bonus.every((n) => n >= 1 && n <= game.bonusMax),
            isTrue,
          );
          final sortedBonus = List<int>.from(pick.bonus)..sort();
          expect(pick.bonus, sortedBonus);
        }
      }
    });
  });

  group('LotteryApiService.fetchLatest', () {
    test('parses live NY Open Data responses', () async {
      final client = MockClient((request) async {
        if (request.url.path.contains('d6yy-54nr')) {
          return http.Response(
            jsonEncode([
              {
                'draw_date': '2026-12-21T00:00:00.000',
                'winning_numbers': '05 14 28 49 67 12',
                'multiplier': '3',
              },
            ]),
            200,
          );
        }
        return http.Response(
          jsonEncode([
            {
              'draw_date': '2026-12-18T00:00:00.000',
              'winning_numbers': '02 18 33 44 69',
              'mega_ball': '15',
              'multiplier': '4',
            },
          ]),
          200,
        );
      });

      final service = LotteryApiService(client: client);
      final result = await service.fetchLatest();
      expect(result.mode, DataSourceMode.live);
      expect(
        result.draws['powerball']!.first.mainNumbers,
        [5, 14, 28, 49, 67],
      );
      expect(result.draws['powerball']!.first.bonusNumbers, [12]);
      expect(result.draws['powerball']!.first.multiplier, '3x');
      expect(
        result.draws['mega_millions']!.first.bonusNumbers,
        [15],
      );
    });

    test('falls back cleanly when network fails', () async {
      final client = MockClient((_) async => http.Response('err', 500));
      final service = LotteryApiService(client: client);

      final simulated = await service.fetchLatest();
      expect(simulated.mode, DataSourceMode.simulated);
      expect(simulated.games.length, 6);

      final cached = await service.fetchLatest(
        cachedDraws: LotterySeedData.initialDraws(),
      );
      expect(cached.mode, DataSourceMode.cached);
      expect(cached.draws['powerball']!.length, 12);
    });
  });

  group('WidgetSyncService helpers', () {
    test('parseGameIdFromUri parses valid and rejects invalid URIs', () {
      expect(
        WidgetSyncService.parseGameIdFromUri(
          Uri.parse('lottopulse://app/game/powerball'),
        ),
        'powerball',
      );
      expect(
        WidgetSyncService.parseGameIdFromUri(
          Uri.parse('lottopulse://widget/refresh'),
        ),
        isNull,
      );
      expect(
        WidgetSyncService.parseGameIdFromUri(
          Uri.parse('https://example.com/game/powerball'),
        ),
        isNull,
      );
      expect(WidgetSyncService.parseGameIdFromUri(null), isNull);
    });

    test('composePayload formats zero-padded CSV and win state', () {
      final pb = LotterySeedData.initialGames().first;
      final draw = LotterySeedData.initialDraws()['powerball']!.first;
      final ticket = LotterySeedData.initialTickets().first;

      final payload = WidgetSyncService.composePayload(
        game: pb,
        latestDraw: draw,
        gameTickets: [ticket],
        lastUpdated: 'Just now',
      );
      expect(payload.numbersCsv, '07,14,23,41,62');
      expect(payload.bonusNumbersCsv, '18');
      expect(payload.hasWin, isTrue);
      expect(payload.ticketMatches, contains('Match 3 + PB'));
    });
  });

  group('StorageService', () {
    test('persists and loads preferences and handles corrupted JSON', () async {
      final storage = StorageService();
      final tickets = LotterySeedData.initialTickets();
      final draws = LotterySeedData.initialDraws();
      final now = DateTime(2026, 12, 22, 7, 15);

      await storage.saveTickets(tickets);
      await storage.saveFavoriteGameIds({'powerball', 'pcso_658'});
      await storage.savePinnedWidgetGameId('pcso_658');
      await storage.saveCachedDraws(draws);
      await storage.saveLastRefreshAt(now);
      await storage.saveDarkModeEnabled(false);
      await storage.saveNotificationsEnabled(false);

      expect((await storage.loadTickets())!.length, 4);
      expect(await storage.loadFavoriteGameIds(), {'powerball', 'pcso_658'});
      expect(await storage.loadPinnedWidgetGameId(), 'pcso_658');
      expect((await storage.loadCachedDraws())!['powerball']!.length, 12);
      expect(await storage.loadLastRefreshAt(), now);
      expect(await storage.loadDarkModeEnabled(), isFalse);
      expect(await storage.loadNotificationsEnabled(), isFalse);

      SharedPreferences.setMockInitialValues({
        'lottopulse_tickets_v1': '{broken json',
        'lottopulse_cached_draws_v1': '[not a map]',
      });
      expect(await storage.loadTickets(), isNull);
      expect(await storage.loadCachedDraws(), isNull);
    });
  });

  group('LotteryStore', () {
    test('initializes, filters, mutates tickets, toggles prefs, syncs widget',
        () async {
      final fakeWidget = _FakeWidgetSyncService(
        pinSupported: true,
        initialGameId: 'pcso_658',
      );
      final fakeApi = _FakeLotteryApiService(mode: DataSourceMode.live);
      final store = LotteryStore(
        apiService: fakeApi,
        storageService: StorageService(),
        widgetSyncService: fakeWidget,
      );

      await store.initialize();
      expect(store.isInitialized, isTrue);
      expect(store.games.length, 6);
      expect(store.tickets.length, 4);
      expect(store.winningTicketsCount, greaterThanOrEqualTo(2));
      expect(store.isWidgetPinSupported, isTrue);
      expect(fakeWidget.callbackRegistered, isTrue);
      expect(store.pendingDeepLinkGameId, 'pcso_658');
      expect(fakeWidget.syncedPayloads, isNotEmpty);

      store.consumeDeepLink();
      expect(store.pendingDeepLinkGameId, isNull);

      fakeWidget.clickController.add('mega_millions');
      await Future<void>.delayed(Duration.zero);
      expect(store.pendingDeepLinkGameId, 'mega_millions');

      expect(store.filteredGames(LotteryRegionFilter.philippines).length, 3);
      expect(store.filteredGames(LotteryRegionFilter.international).length, 3);

      await store.toggleFavoriteGame('euromillions');
      expect(store.favoriteGameIds.contains('euromillions'), isTrue);

      final added = await store.addTicket(
        gameId: 'powerball',
        mainNumbers: [1, 2, 3, 4, 5],
        bonusNumbers: [6],
        label: 'Added Test',
      );
      expect(store.tickets.any((t) => t.id == added.id), isTrue);

      await store.deleteTicket(added.id);
      expect(store.tickets.any((t) => t.id == added.id), isFalse);

      await store.restoreTicket(added);
      expect(store.tickets.any((t) => t.id == added.id), isTrue);

      await store.setPinnedWidgetGame('pcso_649');
      expect(store.pinnedWidgetGameId, 'pcso_649');
      expect(store.buildWidgetPayload().gameId, 'pcso_649');

      await store.setDarkMode(false);
      expect(store.darkModeEnabled, isFalse);

      await store.setNotificationsEnabled(false);
      expect(store.notificationsEnabled, isFalse);

      await store.refreshAll();
      expect(fakeApi.fetchCalls, 1);
      expect(store.dataSourceMode, DataSourceMode.live);
      expect(store.formattedLastRefreshed, 'Just now');

      await store.refreshGame('powerball');
      expect(fakeApi.fetchCalls, 2);

      final pinned = await store.pinWidgetToHomeScreen();
      expect(pinned, isTrue);
      expect(fakeWidget.pinRequested, isTrue);

      store.dispose();
      await fakeWidget.dispose();
    });
  });
}
