import 'package:flutter_test/flutter_test.dart';
import 'package:bundeszone/models/league_match.dart';
import 'package:bundeszone/models/team_crest_catalog.dart';

void main() {
  test('relates table crests by team id and upgrades HTTP URLs', () {
    final catalog = TeamCrestCatalog.fromStandings([
      {
        'teamInfoId': 40,
        'teamId': 40,
        'teamName': 'FC Bayern München',
        'teamIconUrl': ' http://images.example/bayern.svg ',
      },
    ]);
    const team = LeagueTeam(
      id: 40,
      name: 'FC Bayern München',
      iconUrl: 'https://fallback.example/bayern.png',
    );

    expect(catalog.resolve(team), 'https://images.example/bayern.svg');
  });

  test('falls back to normalized team name and then match image URL', () {
    final catalog = TeamCrestCatalog.fromStandings([
      {
        'teamName': ' RB Leipzig ',
        'teamIconUrl': 'https://images.example/leipzig.png',
      },
    ]);
    const nameMatchedTeam = LeagueTeam(id: 999, name: 'RB   Leipzig');
    const matchUrlTeam = LeagueTeam(
      name: 'Eintracht Frankfurt',
      iconUrl: 'http://images.example/frankfurt.png',
    );
    const noImageTeam = LeagueTeam(name: 'Unknown team');

    expect(
      catalog.resolve(nameMatchedTeam),
      'https://images.example/leipzig.png',
    );
    expect(
      catalog.resolve(matchUrlTeam),
      'https://images.example/frankfurt.png',
    );
    expect(catalog.resolve(noImageTeam), isNull);
  });
}
