class LeagueStanding {
  const LeagueStanding({
    required this.place,
    required this.teamId,
    required this.teamName,
    required this.points,
    required this.matches,
    required this.won,
    required this.drawn,
    required this.lost,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.goalDifference,
    this.iconUrl,
  });

  final int place;
  final int teamId;
  final String teamName;
  final int points;
  final int matches;
  final int won;
  final int drawn;
  final int lost;
  final int goalsFor;
  final int goalsAgainst;
  final int goalDifference;
  final String? iconUrl;

  factory LeagueStanding.fromJson(Map<String, dynamic> json, int index) {
    int number(String key) => (json[key] as num?)?.toInt() ?? 0;
    return LeagueStanding(
      place: number('place') == 0 ? index + 1 : number('place'),
      teamId: number('teamInfoId') == 0
          ? number('teamId')
          : number('teamInfoId'),
      teamName: json['teamName'] as String? ?? 'Equipo',
      points: number('points'),
      matches: number('matches'),
      won: number('won'),
      drawn: number('draw'),
      lost: number('lost'),
      goalsFor: number('goals'),
      goalsAgainst: number('opponentGoals'),
      goalDifference: number('goalDiff'),
      iconUrl: json['teamIconUrl'] as String?,
    );
  }
}
