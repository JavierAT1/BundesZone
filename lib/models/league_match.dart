class LeagueTeam {
  const LeagueTeam({required this.name, this.id, this.shortName, this.iconUrl});

  final int? id;
  final String name;
  final String? shortName;
  final String? iconUrl;

  factory LeagueTeam.fromJson(dynamic value, {required String fallbackName}) {
    final json = _asMap(value);
    return LeagueTeam(
      id: _asInt(json?['teamId']),
      name: json?['teamName'] as String? ?? fallbackName,
      shortName: json?['shortName'] as String?,
      iconUrl: json?['teamIconUrl'] as String?,
    );
  }
}

class MatchResult {
  const MatchResult({
    required this.name,
    required this.homeScore,
    required this.awayScore,
    this.order,
    this.kind,
  });

  final String name;
  final int? homeScore;
  final int? awayScore;
  final int? order;
  final String? kind;

  factory MatchResult.fromJson(Map<String, dynamic> json) => MatchResult(
    name: json['resultName'] as String? ?? 'Resultado',
    homeScore: _asInt(json['pointsTeam1']),
    awayScore: _asInt(json['pointsTeam2']),
    order: _asInt(json['resultOrderID']),
    kind: json['resultTypeKind'] as String?,
  );
}

class MatchGoal {
  const MatchGoal({
    required this.playerName,
    required this.minute,
    this.comment,
    this.isPenalty = false,
    this.isOwnGoal = false,
  });

  final String? playerName;
  final int? minute;
  final String? comment;
  final bool isPenalty;
  final bool isOwnGoal;

  factory MatchGoal.fromJson(Map<String, dynamic> json) => MatchGoal(
    playerName: json['goalGetterName'] as String?,
    minute: _asInt(json['matchMinute']),
    comment: json['comment'] as String?,
    isPenalty: json['isPenalty'] as bool? ?? false,
    isOwnGoal: json['isOwnGoal'] as bool? ?? false,
  );
}

class LeagueMatch {
  const LeagueMatch({
    required this.id,
    required this.homeTeam,
    required this.awayTeam,
    required this.kickoff,
    required this.isFinished,
    required this.leagueName,
    required this.season,
    this.roundName,
    this.location,
    this.lastUpdated,
    this.results = const [],
    this.goals = const [],
  });

  final int id;
  final LeagueTeam homeTeam;
  final LeagueTeam awayTeam;
  final DateTime kickoff;
  final bool isFinished;
  final String leagueName;
  final int? season;
  final String? roundName;
  final String? location;
  final DateTime? lastUpdated;
  final List<MatchResult> results;
  final List<MatchGoal> goals;

  MatchResult? get finalResult {
    for (final result in results) {
      if (result.kind == 'After90Minutes') return result;
    }
    if (results.isEmpty) return null;
    return results.reduce(
      (current, next) =>
          (next.order ?? 0) > (current.order ?? 0) ? next : current,
    );
  }

  MatchResult? get halfTimeResult {
    for (final result in results) {
      if (result.kind == 'HalfTime') return result;
    }
    return null;
  }

  bool get isLive => !isFinished && !kickoff.isAfter(DateTime.now());

  factory LeagueMatch.fromJson(Map<String, dynamic> json) {
    final dateValue = json['matchDateTimeUTC'] ?? json['matchDateTime'];
    if (dateValue is! String) {
      throw const FormatException('El partido no contiene una fecha válida.');
    }

    final parsedDate = DateTime.tryParse(dateValue);
    if (parsedDate == null) {
      throw const FormatException('El partido contiene una fecha inválida.');
    }

    final resultJson = json['matchResults'];
    final goalJson = json['goals'];
    final locationJson = _asMap(json['location']);
    final groupJson = _asMap(json['group']);

    return LeagueMatch(
      id: _asInt(json['matchID']) ?? 0,
      homeTeam: LeagueTeam.fromJson(
        json['team1'],
        fallbackName: 'Equipo local',
      ),
      awayTeam: LeagueTeam.fromJson(
        json['team2'],
        fallbackName: 'Equipo visitante',
      ),
      kickoff: parsedDate.toLocal(),
      isFinished: json['matchIsFinished'] as bool? ?? false,
      leagueName: json['leagueName'] as String? ?? 'Bundesliga',
      season: _asInt(json['leagueSeason']),
      roundName: groupJson?['groupName'] as String?,
      location: _locationName(locationJson),
      lastUpdated: DateTime.tryParse(
        json['lastUpdateDateTime'] as String? ?? '',
      )?.toLocal(),
      results: resultJson is List
          ? resultJson
                .whereType<Map>()
                .map(
                  (item) =>
                      MatchResult.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList(growable: false)
          : const [],
      goals: goalJson is List
          ? goalJson
                .whereType<Map>()
                .map(
                  (item) => MatchGoal.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList(growable: false)
          : const [],
    );
  }
}

Map<String, dynamic>? _asMap(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return null;
}

String? _locationName(Map<String, dynamic>? location) {
  if (location == null) return null;
  final stadium = location['locationStadium'] as String?;
  final city = location['locationCity'] as String?;
  final name = location['locationName'] as String?;
  final parts = [
    stadium,
    city,
  ].whereType<String>().where((value) => value.isNotEmpty);
  final joined = parts.join(' · ');
  if (joined.isNotEmpty) return joined;
  return name?.isNotEmpty == true ? name : null;
}
