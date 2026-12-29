import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../models/lottery_models.dart';
import 'lottery_seed_data.dart';

/// Fetches live lottery results from public endpoints with graceful offline
/// fallback, and provides pure ticket-evaluation, analytics, and quick-pick
/// helpers.
class LotteryApiService {
  LotteryApiService({
    http.Client? client,
    this.requestTimeout = const Duration(seconds: 5),
  }) : _client = client ?? http.Client();

  static const String powerballEndpoint =
      'https://data.ny.gov/resource/d6yy-54nr.json?\$limit=12';
  static const String megaMillionsEndpoint =
      'https://data.ny.gov/resource/5xaw-6ayf.json?\$limit=12';

  final http.Client _client;
  final Duration requestTimeout;

  /// Attempts to refresh games and draw histories from live public APIs,
  /// merging with [cachedDraws] (or seed data) and returning the effective
  /// [DataSourceMode]. Never throws.
  Future<({
    List<LotteryGame> games,
    Map<String, List<DrawResult>> draws,
    DataSourceMode mode,
  })> fetchLatest({
    List<LotteryGame>? existingGames,
    Map<String, List<DrawResult>>? cachedDraws,
  }) async {
    final seedGames = existingGames != null && existingGames.isNotEmpty
        ? existingGames
        : LotterySeedData.initialGames();
    final seedDraws = LotterySeedData.initialDraws();

    final mergedDraws = <String, List<DrawResult>>{};
    for (final game in seedGames) {
      final cached = cachedDraws?[game.id];
      if (cached != null && cached.isNotEmpty) {
        mergedDraws[game.id] = _sortDrawsNewestFirst(cached);
      } else {
        mergedDraws[game.id] =
            _sortDrawsNewestFirst(seedDraws[game.id] ?? const []);
      }
    }

    var liveSucceeded = false;
    final gamesById = {for (final g in seedGames) g.id: g};

    try {
      final pbDraws = await _fetchPowerballDraws(
        fallbackJackpot: gamesById['powerball']?.estimatedJackpotMillions ?? 412,
      );
      if (pbDraws.isNotEmpty) {
        mergedDraws['powerball'] = _mergeDraws(
          live: pbDraws,
          existing: mergedDraws['powerball'] ?? const [],
        );
        liveSucceeded = true;
      }
    } catch (_) {
      // Silently fall back to cached/seed data for Powerball.
    }

    try {
      final mmDraws = await _fetchMegaMillionsDraws(
        fallbackJackpot:
            gamesById['mega_millions']?.estimatedJackpotMillions ?? 285,
      );
      if (mmDraws.isNotEmpty) {
        mergedDraws['mega_millions'] = _mergeDraws(
          live: mmDraws,
          existing: mergedDraws['mega_millions'] ?? const [],
        );
        liveSucceeded = true;
      }
    } catch (_) {
      // Silently fall back to cached/seed data for Mega Millions.
    }

    final updatedGames = seedGames.map((game) {
      final history = mergedDraws[game.id];
      if (history == null || history.isEmpty) return game;
      final latestJackpot = history.first.jackpotMillions;
      return latestJackpot > 0 && latestJackpot != game.estimatedJackpotMillions
          ? game.copyWith(estimatedJackpotMillions: latestJackpot)
          : game;
    }).toList();

    final DataSourceMode mode;
    if (liveSucceeded) {
      mode = DataSourceMode.live;
    } else if (cachedDraws != null && cachedDraws.isNotEmpty) {
      mode = DataSourceMode.cached;
    } else {
      mode = DataSourceMode.simulated;
    }

    return (
      games: updatedGames,
      draws: mergedDraws,
      mode: mode,
    );
  }

  Future<List<DrawResult>> _fetchPowerballDraws({
    required int fallbackJackpot,
  }) async {
    final response = await _client
        .get(Uri.parse(powerballEndpoint))
        .timeout(requestTimeout);
    if (response.statusCode != 200) {
      throw http.ClientException('Powerball HTTP ${response.statusCode}');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! List) return const [];

    final results = <DrawResult>[];
    for (final raw in decoded) {
      if (raw is! Map) continue;
      final dateStr = raw['draw_date'] as String?;
      final numsStr = raw['winning_numbers'] as String?;
      if (dateStr == null || numsStr == null) continue;

      final drawDate = DateTime.tryParse(dateStr);
      if (drawDate == null) continue;

      final tokens = numsStr
          .trim()
          .split(RegExp(r'\s+'))
          .map(int.tryParse)
          .whereType<int>()
          .toList();
      if (tokens.length < 6) continue;

      final mainNumbers = tokens.sublist(0, 5)..sort();
      final bonusNumbers = [tokens[5]];
      if (mainNumbers.any((n) => n < 1 || n > 69) ||
          bonusNumbers.first < 1 ||
          bonusNumbers.first > 26) {
        continue;
      }

      final multRaw = raw['multiplier']?.toString().trim();
      final multiplier = (multRaw != null && multRaw.isNotEmpty)
          ? (multRaw.toLowerCase().endsWith('x') ? multRaw : '${multRaw}x')
          : null;

      final idDate =
          '${drawDate.year}${drawDate.month.toString().padLeft(2, '0')}${drawDate.day.toString().padLeft(2, '0')}';

      results.add(
        DrawResult(
          id: 'pb_live_$idDate',
          gameId: 'powerball',
          drawDate: DateTime(drawDate.year, drawDate.month, drawDate.day, 22, 59),
          mainNumbers: mainNumbers,
          bonusNumbers: bonusNumbers,
          jackpotMillions: fallbackJackpot,
          winnersCount: 0,
          multiplier: multiplier,
        ),
      );
    }

    return _sortDrawsNewestFirst(results);
  }

  Future<List<DrawResult>> _fetchMegaMillionsDraws({
    required int fallbackJackpot,
  }) async {
    final response = await _client
        .get(Uri.parse(megaMillionsEndpoint))
        .timeout(requestTimeout);
    if (response.statusCode != 200) {
      throw http.ClientException('Mega Millions HTTP ${response.statusCode}');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! List) return const [];

    final results = <DrawResult>[];
    for (final raw in decoded) {
      if (raw is! Map) continue;
      final dateStr = raw['draw_date'] as String?;
      final numsStr = raw['winning_numbers'] as String?;
      final megaStr = raw['mega_ball']?.toString().trim();
      if (dateStr == null || numsStr == null) continue;

      final drawDate = DateTime.tryParse(dateStr);
      if (drawDate == null) continue;

      final tokens = numsStr
          .trim()
          .split(RegExp(r'\s+'))
          .map(int.tryParse)
          .whereType<int>()
          .toList();
      if (tokens.length < 5) continue;

      final mainNumbers = tokens.sublist(0, 5)..sort();
      final megaBall = megaStr != null
          ? int.tryParse(megaStr)
          : (tokens.length >= 6 ? tokens[5] : null);
      if (megaBall == null) continue;
      if (mainNumbers.any((n) => n < 1 || n > 70) ||
          megaBall < 1 ||
          megaBall > 25) {
        continue;
      }

      final multRaw = raw['multiplier']?.toString().trim();
      final multiplier = (multRaw != null && multRaw.isNotEmpty)
          ? (multRaw.toLowerCase().endsWith('x') ? multRaw : '${multRaw}x')
          : null;

      final idDate =
          '${drawDate.year}${drawDate.month.toString().padLeft(2, '0')}${drawDate.day.toString().padLeft(2, '0')}';

      results.add(
        DrawResult(
          id: 'mm_live_$idDate',
          gameId: 'mega_millions',
          drawDate: DateTime(drawDate.year, drawDate.month, drawDate.day, 23, 0),
          mainNumbers: mainNumbers,
          bonusNumbers: [megaBall],
          jackpotMillions: fallbackJackpot,
          winnersCount: 0,
          multiplier: multiplier,
        ),
      );
    }

    return _sortDrawsNewestFirst(results);
  }

  static List<DrawResult> _sortDrawsNewestFirst(List<DrawResult> draws) {
    final copy = List<DrawResult>.from(draws);
    copy.sort((a, b) => b.drawDate.compareTo(a.drawDate));
    return copy;
  }

  static List<DrawResult> _mergeDraws({
    required List<DrawResult> live,
    required List<DrawResult> existing,
  }) {
    if (live.isEmpty) return _sortDrawsNewestFirst(existing);
    final byDate = <String, DrawResult>{};
    for (final draw in existing) {
      final key =
          '${draw.drawDate.year}-${draw.drawDate.month}-${draw.drawDate.day}';
      byDate[key] = draw;
    }
    for (final draw in live) {
      final key =
          '${draw.drawDate.year}-${draw.drawDate.month}-${draw.drawDate.day}';
      byDate[key] = draw;
    }
    return _sortDrawsNewestFirst(byDate.values.toList()).take(12).toList();
  }

  /// Evaluates [ticket] against a single [draw] using the rules of [game].
  static MatchResult evaluateTicket(
    LotteryTicket ticket,
    DrawResult draw,
    LotteryGame game,
  ) {
    final drawMainSet = draw.mainNumbers.toSet();
    final drawBonusSet = draw.bonusNumbers.toSet();

    final matchedMain = ticket.mainNumbers.toSet().where(drawMainSet.contains).toList()
      ..sort();
    final matchedBonus =
        ticket.bonusNumbers.toSet().where(drawBonusSet.contains).toList()..sort();

    final mainHits = matchedMain.length;
    final bonusHits = matchedBonus.length;
    final isJackpot = mainHits == game.mainCount && bonusHits == game.bonusCount;

    final bool isWinner;
    final String prizeTier;
    final int rankScore;

    if (isJackpot) {
      isWinner = true;
      prizeTier = 'JACKPOT!';
      rankScore = 1000;
    } else if (game.bonusCount == 0) {
      isWinner = mainHits >= 3;
      prizeTier = isWinner ? 'Match $mainHits' : 'No Match';
      rankScore = mainHits * 100;
    } else if (game.bonusCount == 1) {
      // Standard single-bonus games (Powerball, Mega Millions).
      isWinner = mainHits >= 3 || bonusHits >= 1;
      rankScore = mainHits * 100 + bonusHits * 20;
      if (!isWinner) {
        prizeTier = 'No Match';
      } else if (mainHits == 0) {
        prizeTier = 'Match ${game.bonusLabel}';
      } else if (bonusHits > 0) {
        prizeTier = 'Match $mainHits + ${game.bonusLabel}';
      } else {
        prizeTier = 'Match $mainHits';
      }
    } else {
      // Multi-bonus games (EuroMillions: 5/50 + 2/12).
      isWinner = mainHits >= 2 || (mainHits >= 1 && bonusHits >= 2);
      rankScore = mainHits * 100 + bonusHits * 20;
      if (!isWinner) {
        prizeTier = 'No Match';
      } else if (bonusHits > 0) {
        prizeTier = 'Match $mainHits + $bonusHits ${game.bonusLabel}';
      } else {
        prizeTier = 'Match $mainHits';
      }
    }

    return MatchResult(
      ticketId: ticket.id,
      drawId: draw.id,
      drawDate: draw.drawDate,
      matchedMain: List<int>.unmodifiable(matchedMain),
      matchedBonus: List<int>.unmodifiable(matchedBonus),
      prizeTier: prizeTier,
      isWinner: isWinner,
      rankScore: rankScore,
    );
  }

  /// Computes hot, cold, overdue, odd/even, and high/low statistics across [draws].
  static GameAnalytics computeAnalytics(
    LotteryGame game,
    List<DrawResult> draws,
  ) {
    if (draws.isEmpty) {
      return GameAnalytics(
        gameId: game.id,
        totalDrawsAnalyzed: 0,
        hotNumbers: const [],
        coldNumbers: const [],
        overdueNumbers: const [],
        oddRatio: 0.0,
        highRatio: 0.0,
      );
    }

    final sortedDraws = _sortDrawsNewestFirst(draws);
    final frequency = <int, int>{
      for (var n = 1; n <= game.mainMax; n++) n: 0,
    };
    final lastSeenIndex = <int, int>{};

    var totalNumbers = 0;
    var oddNumbers = 0;
    var highNumbers = 0;
    final highThreshold = game.mainMax ~/ 2;

    for (var i = 0; i < sortedDraws.length; i++) {
      final draw = sortedDraws[i];
      for (final numVal in draw.mainNumbers) {
        if (numVal < 1 || numVal > game.mainMax) continue;
        frequency[numVal] = (frequency[numVal] ?? 0) + 1;
        lastSeenIndex.putIfAbsent(numVal, () => i);
        totalNumbers++;
        if (numVal.isOdd) oddNumbers++;
        if (numVal > highThreshold) highNumbers++;
      }
    }

    final stats = <NumberStat>[
      for (var n = 1; n <= game.mainMax; n++)
        NumberStat(
          number: n,
          frequency: frequency[n] ?? 0,
          drawsSinceLastSeen: lastSeenIndex[n] ?? sortedDraws.length,
          isBonus: false,
        ),
    ];

    final hotSorted = List<NumberStat>.from(stats)
      ..sort((a, b) {
        final byFreq = b.frequency.compareTo(a.frequency);
        if (byFreq != 0) return byFreq;
        final byRecency = a.drawsSinceLastSeen.compareTo(b.drawsSinceLastSeen);
        if (byRecency != 0) return byRecency;
        return a.number.compareTo(b.number);
      });

    final coldSorted = List<NumberStat>.from(stats)
      ..sort((a, b) {
        final byFreq = a.frequency.compareTo(b.frequency);
        if (byFreq != 0) return byFreq;
        final byRecency = b.drawsSinceLastSeen.compareTo(a.drawsSinceLastSeen);
        if (byRecency != 0) return byRecency;
        return a.number.compareTo(b.number);
      });

    final overdueSorted = List<NumberStat>.from(stats)
      ..sort((a, b) {
        final byGap = b.drawsSinceLastSeen.compareTo(a.drawsSinceLastSeen);
        if (byGap != 0) return byGap;
        final byFreq = a.frequency.compareTo(b.frequency);
        if (byFreq != 0) return byFreq;
        return a.number.compareTo(b.number);
      });

    return GameAnalytics(
      gameId: game.id,
      totalDrawsAnalyzed: sortedDraws.length,
      hotNumbers: List<NumberStat>.unmodifiable(hotSorted.take(8)),
      coldNumbers: List<NumberStat>.unmodifiable(coldSorted.take(8)),
      overdueNumbers: List<NumberStat>.unmodifiable(overdueSorted.take(6)),
      oddRatio: totalNumbers == 0 ? 0.0 : oddNumbers / totalNumbers,
      highRatio: totalNumbers == 0 ? 0.0 : highNumbers / totalNumbers,
    );
  }

  /// Generates unique, sorted quick-pick numbers within [game]'s legal ranges.
  static ({List<int> main, List<int> bonus}) generateQuickPick(
    LotteryGame game, {
    math.Random? random,
  }) {
    final rng = random ?? math.Random();
    final main = _pickUniqueSorted(game.mainCount, game.mainMax, rng);
    final bonus = (game.bonusCount > 0 && game.bonusMax > 0)
        ? _pickUniqueSorted(game.bonusCount, game.bonusMax, rng)
        : <int>[];
    return (main: main, bonus: bonus);
  }

  static List<int> _pickUniqueSorted(int count, int maxVal, math.Random rng) {
    final picked = <int>{};
    while (picked.length < count && picked.length < maxVal) {
      picked.add(rng.nextInt(maxVal) + 1);
    }
    return picked.toList()..sort();
  }
}
