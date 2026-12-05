import 'league_match.dart';

class TeamCrestCatalog {
  const TeamCrestCatalog({this.byId = const {}, this.byName = const {}});

  static const empty = TeamCrestCatalog();

  static const _knownById = <int, String>{
    100: 'https://upload.wikimedia.org/wikipedia/commons/f/f7/Hamburger_SV_logo.svg',
  };
  static const _knownByName = <String, String>{
    'hamburger sv': 'https://upload.wikimedia.org/wikipedia/commons/f/f7/Hamburger_SV_logo.svg',
  };

  final Map<int, String> byId;
  final Map<String, String> byName;

  factory TeamCrestCatalog.fromStandings(List<dynamic> standings) {
    final byId = <int, String>{};
    final byName = <String, String>{};

    for (final entry in standings.whereType<Map>()) {
      final row = Map<String, dynamic>.from(entry);
      final url = normalizeCrestUrl(row['teamIconUrl'] as String?);
      if (url == null) continue;

      final ids = [
        row['teamInfoId'],
        row['teamId'],
      ].whereType<num>().map((id) => id.toInt()).toSet();
      for (final id in ids) {
        byId[id] = url;
      }

      final name = row['teamName'] as String?;
      if (name != null && name.trim().isNotEmpty) {
        byName[_normalizeTeamName(name)] = url;
      }
    }

    return TeamCrestCatalog(
      byId: Map.unmodifiable(byId),
      byName: Map.unmodifiable(byName),
    );
  }

  String? resolve(LeagueTeam team) {
    final catalogUrl =
        (team.id == null ? null : _knownById[team.id]) ??
        _knownByName[_normalizeTeamName(team.name)] ??
        (team.id == null ? null : byId[team.id]) ??
        byName[_normalizeTeamName(team.name)];
    return normalizeCrestUrl(catalogUrl) ?? normalizeCrestUrl(team.iconUrl);
  }
}

String? normalizeCrestUrl(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;

  final uri = Uri.tryParse(trimmed);
  if (uri == null || uri.host.isEmpty) return null;
  if (uri.scheme == 'https') return uri.toString();
  if (uri.scheme == 'http') return uri.replace(scheme: 'https').toString();
  return null;
}

String _normalizeTeamName(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
