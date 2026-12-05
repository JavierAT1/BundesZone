import 'package:flutter/material.dart';

import '../models/league_match.dart';
import '../models/team_crest_catalog.dart';
import '../widgets/match_card.dart' show formatMatchDate;
import '../widgets/team_crest.dart';

class MatchDetailPage extends StatelessWidget {
  const MatchDetailPage({
    required this.match,
    this.crestCatalog = TeamCrestCatalog.empty,
    super.key,
  });

  final LeagueMatch match;
  final TeamCrestCatalog crestCatalog;

  @override
  Widget build(BuildContext context) {
    final result = match.finalResult;
    final status = match.isFinished
        ? 'Finalizado'
        : match.isLive
        ? 'En curso'
        : 'Próximo';
    final info = <(String, String, IconData)>[
      ('Fecha y hora', formatMatchDate(match.kickoff), Icons.schedule),
      ('Competición', match.leagueName, Icons.emoji_events_outlined),
      if (match.season != null)
        ('Temporada', match.season.toString(), Icons.calendar_month_outlined),
      if (match.roundName != null)
        ('Jornada', match.roundName!, Icons.sports_soccer_outlined),
      ('Estado', status, Icons.info_outline),
      if (match.location != null)
        ('Estadio', match.location!, Icons.stadium_outlined),
      if (match.lastUpdated != null)
        (
          'Última actualización',
          formatMatchDate(match.lastUpdated!),
          Icons.update,
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del partido')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              children: [
                _MatchScoreHeader(
                  match: match,
                  crestCatalog: crestCatalog,
                  result: result,
                  status: status,
                ),
                const SizedBox(height: 20),
                Text(
                  'Información del encuentro',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: Color(0xFF2A3946)),
                  ),
                  child: Column(
                    children: [
                      for (var index = 0; index < info.length; index++) ...[
                        _MatchInfoRow(
                          label: info[index].$1,
                          value: info[index].$2,
                          icon: info[index].$3,
                        ),
                        if (index != info.length - 1)
                          const Divider(height: 1, indent: 54),
                      ],
                    ],
                  ),
                ),
                if (match.results.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Resultados parciales',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: Color(0xFF2A3946)),
                    ),
                    child: Column(
                      children: [
                        for (
                          var index = 0;
                          index < match.results.length;
                          index++
                        ) ...[
                          _ResultRow(result: match.results[index]),
                          if (index != match.results.length - 1)
                            const Divider(height: 1, indent: 16),
                        ],
                      ],
                    ),
                  ),
                ],
                if (match.goals.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Goles registrados',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: Color(0xFF2A3946)),
                    ),
                    child: Column(
                      children: [
                        for (
                          var index = 0;
                          index < match.goals.length;
                          index++
                        ) ...[
                          _GoalRow(goal: match.goals[index]),
                          if (index != match.goals.length - 1)
                            const Divider(height: 1, indent: 16),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MatchScoreHeader extends StatelessWidget {
  const _MatchScoreHeader({
    required this.match,
    required this.crestCatalog,
    required this.result,
    required this.status,
  });

  final LeagueMatch match;
  final TeamCrestCatalog crestCatalog;
  final MatchResult? result;
  final String status;

  @override
  Widget build(BuildContext context) {
    final score = result?.homeScore != null && result?.awayScore != null
        ? '${result!.homeScore} : ${result!.awayScore}'
        : 'VS';
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFF2A3946)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              match.roundName ?? match.leagueName,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: const Color(0xFFA9B7C2),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _DetailTeam(
                    team: match.homeTeam,
                    catalog: crestCatalog,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    children: [
                      Text(
                        score,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        status,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: match.isLive
                                  ? const Color(0xFFFF5A64)
                                  : const Color(0xFFA9B7C2),
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _DetailTeam(
                    team: match.awayTeam,
                    catalog: crestCatalog,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              formatMatchDate(match.kickoff),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: const Color(0xFFA9B7C2)),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailTeam extends StatelessWidget {
  const _DetailTeam({required this.team, required this.catalog});

  final LeagueTeam team;
  final TeamCrestCatalog catalog;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TeamCrest(team: team, catalog: catalog, size: 58),
        const SizedBox(height: 10),
        Text(
          team.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _MatchInfoRow extends StatelessWidget {
  const _MatchInfoRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFFFF5A64)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: const Color(0xFFA9B7C2)),
                ),
                const SizedBox(height: 3),
                Text(value, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.result});

  final MatchResult result;

  @override
  Widget build(BuildContext context) {
    final score = result.homeScore != null && result.awayScore != null
        ? '${result.homeScore} – ${result.awayScore}'
        : 'Sin marcador';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Expanded(child: Text(result.name)),
          Text(score, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.goal});

  final MatchGoal goal;

  @override
  Widget build(BuildContext context) {
    final notes = [
      if (goal.isPenalty) 'penal',
      if (goal.isOwnGoal) 'autogol',
      if (goal.comment != null && goal.comment!.isNotEmpty) goal.comment!,
    ];
    final details = [
      if (goal.minute != null) "${goal.minute}'",
      if (notes.isNotEmpty) notes.join(' · '),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          const Icon(Icons.sports_soccer, size: 18, color: Color(0xFFFF5A64)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(goal.playerName ?? 'Anotación'),
                if (details.isNotEmpty)
                  Text(
                    details,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: const Color(0xFFA9B7C2)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
