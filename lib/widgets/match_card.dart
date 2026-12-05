import 'package:flutter/material.dart';

import '../models/league_match.dart';
import '../models/team_crest_catalog.dart';
import 'team_crest.dart';

class MatchCard extends StatelessWidget {
  const MatchCard({
    required this.match,
    required this.onTap,
    this.crestCatalog = TeamCrestCatalog.empty,
    super.key,
  });

  final LeagueMatch match;
  final VoidCallback onTap;
  final TeamCrestCatalog crestCatalog;

  @override
  Widget build(BuildContext context) {
    final result = match.finalResult;
    final status = match.isFinished
        ? 'Finalizado'
        : match.isLive
        ? 'En curso'
        : 'Próximo';
    final statusColor = match.isFinished || !match.isLive
        ? const Color(0xFF91A2AF)
        : const Color(0xFFFF5A64);

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF2A3946)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      match.roundName ?? match.leagueName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: const Color(0xFFA9B7C2),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    formatMatchDate(match.kickoff),
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: const Color(0xFFA9B7C2)),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _TeamSide(
                      team: match.homeTeam,
                      catalog: crestCatalog,
                    ),
                  ),
                  SizedBox(
                    width: 82,
                    child: Column(
                      children: [
                        Text(
                          result?.homeScore != null && result?.awayScore != null
                              ? '${result!.homeScore}  –  ${result.awayScore}'
                              : 'VS',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: result == null
                                    ? const Color(0xFF8D9DA9)
                                    : Colors.white,
                              ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            status,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: statusColor,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _TeamSide(
                      team: match.awayTeam,
                      catalog: crestCatalog,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamSide extends StatelessWidget {
  const _TeamSide({required this.team, required this.catalog});

  final LeagueTeam team;
  final TeamCrestCatalog catalog;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TeamCrest(team: team, catalog: catalog),
        const SizedBox(height: 9),
        Text(
          team.shortName ?? team.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

String formatMatchDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$day/$month/${date.year} · $hour:$minute';
}
