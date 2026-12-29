import 'package:intl/intl.dart';

/// Indicates where the current lottery draw data originated.
enum DataSourceMode { live, cached, simulated }

/// Filter categories for the game list on the results screen.
enum LotteryRegionFilter { all, favorites, international, philippines }

String _formatJackpotAmount(String currency, int millions) {
  if (millions >= 1000) {
    final billions = millions / 1000.0;
    final formatted = billions == billions.roundToDouble()
        ? billions.toStringAsFixed(0)
        : billions.toStringAsFixed(1);
    return '$currency${formatted}B';
  }
  return '$currency${millions}M';
}

List<int> _sortedIntList(Iterable<dynamic> raw) {
  final list = raw.map((e) => (e as num).toInt()).toList()..sort();
  return List<int>.unmodifiable(list);
}

/// Metadata and current jackpot info for a tracked lottery game.
class LotteryGame {
  const LotteryGame({
    required this.id,
    required this.name,
    required this.shortName,
    required this.region,
    required this.operatorName,
    required this.currencySymbol,
    required this.mainCount,
    required this.mainMax,
    required this.bonusCount,
    required this.bonusMax,
    required this.bonusLabel,
    required this.accentHex,
    required this.bonusHex,
    required this.drawSchedule,
    required this.estimatedJackpotMillions,
    required this.nextDrawAt,
    required this.ticketPrice,
    required this.jackpotOdds,
  });

  final String id;
  final String name;
  final String shortName;
  final String region;
  final String operatorName;
  final String currencySymbol;
  final int mainCount;
  final int mainMax;
  final int bonusCount;
  final int bonusMax;
  final String bonusLabel;
  final String accentHex;
  final String bonusHex;
  final String drawSchedule;
  final int estimatedJackpotMillions;
  final DateTime nextDrawAt;
  final double ticketPrice;
  final String jackpotOdds;

  String get formattedJackpot =>
      _formatJackpotAmount(currencySymbol, estimatedJackpotMillions);

  bool get isPhilippines => region == 'PH';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'shortName': shortName,
        'region': region,
        'operatorName': operatorName,
        'currencySymbol': currencySymbol,
        'mainCount': mainCount,
        'mainMax': mainMax,
        'bonusCount': bonusCount,
        'bonusMax': bonusMax,
        'bonusLabel': bonusLabel,
        'accentHex': accentHex,
        'bonusHex': bonusHex,
        'drawSchedule': drawSchedule,
        'estimatedJackpotMillions': estimatedJackpotMillions,
        'nextDrawAt': nextDrawAt.toIso8601String(),
        'ticketPrice': ticketPrice,
        'jackpotOdds': jackpotOdds,
      };

  factory LotteryGame.fromJson(Map<String, dynamic> json) {
    return LotteryGame(
      id: json['id'] as String,
      name: json['name'] as String,
      shortName: json['shortName'] as String,
      region: json['region'] as String,
      operatorName: json['operatorName'] as String,
      currencySymbol: json['currencySymbol'] as String,
      mainCount: (json['mainCount'] as num).toInt(),
      mainMax: (json['mainMax'] as num).toInt(),
      bonusCount: (json['bonusCount'] as num).toInt(),
      bonusMax: (json['bonusMax'] as num).toInt(),
      bonusLabel: json['bonusLabel'] as String? ?? '',
      accentHex: json['accentHex'] as String,
      bonusHex: json['bonusHex'] as String,
      drawSchedule: json['drawSchedule'] as String,
      estimatedJackpotMillions:
          (json['estimatedJackpotMillions'] as num).toInt(),
      nextDrawAt: DateTime.parse(json['nextDrawAt'] as String),
      ticketPrice: (json['ticketPrice'] as num).toDouble(),
      jackpotOdds: json['jackpotOdds'] as String,
    );
  }

  LotteryGame copyWith({
    String? id,
    String? name,
    String? shortName,
    String? region,
    String? operatorName,
    String? currencySymbol,
    int? mainCount,
    int? mainMax,
    int? bonusCount,
    int? bonusMax,
    String? bonusLabel,
    String? accentHex,
    String? bonusHex,
    String? drawSchedule,
    int? estimatedJackpotMillions,
    DateTime? nextDrawAt,
    double? ticketPrice,
    String? jackpotOdds,
  }) {
    return LotteryGame(
      id: id ?? this.id,
      name: name ?? this.name,
      shortName: shortName ?? this.shortName,
      region: region ?? this.region,
      operatorName: operatorName ?? this.operatorName,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      mainCount: mainCount ?? this.mainCount,
      mainMax: mainMax ?? this.mainMax,
      bonusCount: bonusCount ?? this.bonusCount,
      bonusMax: bonusMax ?? this.bonusMax,
      bonusLabel: bonusLabel ?? this.bonusLabel,
      accentHex: accentHex ?? this.accentHex,
      bonusHex: bonusHex ?? this.bonusHex,
      drawSchedule: drawSchedule ?? this.drawSchedule,
      estimatedJackpotMillions:
          estimatedJackpotMillions ?? this.estimatedJackpotMillions,
      nextDrawAt: nextDrawAt ?? this.nextDrawAt,
      ticketPrice: ticketPrice ?? this.ticketPrice,
      jackpotOdds: jackpotOdds ?? this.jackpotOdds,
    );
  }
}

/// A single historical draw outcome for a lottery game.
class DrawResult {
  DrawResult({
    required this.id,
    required this.gameId,
    required this.drawDate,
    required List<int> mainNumbers,
    required List<int> bonusNumbers,
    required this.jackpotMillions,
    required this.winnersCount,
    this.multiplier,
  })  : mainNumbers = List<int>.unmodifiable(List<int>.from(mainNumbers)..sort()),
        bonusNumbers =
            List<int>.unmodifiable(List<int>.from(bonusNumbers)..sort());

  final String id;
  final String gameId;
  final DateTime drawDate;
  final List<int> mainNumbers;
  final List<int> bonusNumbers;
  final int jackpotMillions;
  final int winnersCount;
  final String? multiplier;

  String get formattedDrawDate => DateFormat('EEE, MMM d').format(drawDate);

  String formattedJackpot(String currency) =>
      _formatJackpotAmount(currency, jackpotMillions);

  Map<String, dynamic> toJson() => {
        'id': id,
        'gameId': gameId,
        'drawDate': drawDate.toIso8601String(),
        'mainNumbers': mainNumbers,
        'bonusNumbers': bonusNumbers,
        'jackpotMillions': jackpotMillions,
        'winnersCount': winnersCount,
        'multiplier': multiplier,
      };

  factory DrawResult.fromJson(Map<String, dynamic> json) {
    return DrawResult(
      id: json['id'] as String,
      gameId: json['gameId'] as String,
      drawDate: DateTime.parse(json['drawDate'] as String),
      mainNumbers: _sortedIntList(json['mainNumbers'] as List<dynamic>),
      bonusNumbers: _sortedIntList(
        (json['bonusNumbers'] as List<dynamic>?) ?? const [],
      ),
      jackpotMillions: (json['jackpotMillions'] as num).toInt(),
      winnersCount: (json['winnersCount'] as num).toInt(),
      multiplier: json['multiplier'] as String?,
    );
  }
}

/// A user-saved lottery ticket for tracking against historical draws.
class LotteryTicket {
  LotteryTicket({
    required this.id,
    required this.gameId,
    required List<int> mainNumbers,
    required List<int> bonusNumbers,
    required this.label,
    required this.createdAt,
    required this.isQuickPick,
  })  : mainNumbers = List<int>.unmodifiable(List<int>.from(mainNumbers)..sort()),
        bonusNumbers =
            List<int>.unmodifiable(List<int>.from(bonusNumbers)..sort());

  final String id;
  final String gameId;
  final List<int> mainNumbers;
  final List<int> bonusNumbers;
  final String label;
  final DateTime createdAt;
  final bool isQuickPick;

  Map<String, dynamic> toJson() => {
        'id': id,
        'gameId': gameId,
        'mainNumbers': mainNumbers,
        'bonusNumbers': bonusNumbers,
        'label': label,
        'createdAt': createdAt.toIso8601String(),
        'isQuickPick': isQuickPick,
      };

  factory LotteryTicket.fromJson(Map<String, dynamic> json) {
    return LotteryTicket(
      id: json['id'] as String,
      gameId: json['gameId'] as String,
      mainNumbers: _sortedIntList(json['mainNumbers'] as List<dynamic>),
      bonusNumbers: _sortedIntList(
        (json['bonusNumbers'] as List<dynamic>?) ?? const [],
      ),
      label: json['label'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      isQuickPick: json['isQuickPick'] as bool? ?? false,
    );
  }

  LotteryTicket copyWith({
    String? id,
    String? gameId,
    List<int>? mainNumbers,
    List<int>? bonusNumbers,
    String? label,
    DateTime? createdAt,
    bool? isQuickPick,
  }) {
    return LotteryTicket(
      id: id ?? this.id,
      gameId: gameId ?? this.gameId,
      mainNumbers: mainNumbers ?? this.mainNumbers,
      bonusNumbers: bonusNumbers ?? this.bonusNumbers,
      label: label ?? this.label,
      createdAt: createdAt ?? this.createdAt,
      isQuickPick: isQuickPick ?? this.isQuickPick,
    );
  }
}

/// Evaluation of a [LotteryTicket] against a single [DrawResult].
class MatchResult {
  const MatchResult({
    required this.ticketId,
    required this.drawId,
    required this.drawDate,
    required this.matchedMain,
    required this.matchedBonus,
    required this.prizeTier,
    required this.isWinner,
    required this.rankScore,
  });

  final String ticketId;
  final String drawId;
  final DateTime drawDate;
  final List<int> matchedMain;
  final List<int> matchedBonus;
  final String prizeTier;
  final bool isWinner;
  final int rankScore;
}

/// Frequency and recency statistics for a single ball number.
class NumberStat {
  const NumberStat({
    required this.number,
    required this.frequency,
    required this.drawsSinceLastSeen,
    required this.isBonus,
  });

  final int number;
  final int frequency;
  final int drawsSinceLastSeen;
  final bool isBonus;
}

/// Aggregate analytics computed from a game's historical draw results.
class GameAnalytics {
  const GameAnalytics({
    required this.gameId,
    required this.totalDrawsAnalyzed,
    required this.hotNumbers,
    required this.coldNumbers,
    required this.overdueNumbers,
    required this.oddRatio,
    required this.highRatio,
  });

  final String gameId;
  final int totalDrawsAnalyzed;
  final List<NumberStat> hotNumbers;
  final List<NumberStat> coldNumbers;
  final List<NumberStat> overdueNumbers;
  final double oddRatio;
  final double highRatio;
}

/// Snapshot payload pushed to the native Android home-screen widget.
class WidgetSyncPayload {
  const WidgetSyncPayload({
    required this.gameId,
    required this.gameName,
    required this.region,
    required this.accentHex,
    required this.jackpot,
    required this.drawDate,
    required this.nextDraw,
    required this.numbersCsv,
    required this.bonusNumbersCsv,
    required this.bonusLabel,
    required this.lastUpdated,
    required this.ticketMatches,
    required this.hasWin,
  });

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
