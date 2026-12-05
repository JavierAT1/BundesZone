import 'dart:async';

import 'package:flutter/material.dart';

import '../models/league_match.dart';
import '../models/league_standing.dart';
import '../services/openliga_db_service.dart';
import '../widgets/team_crest.dart';

class StandingsPage extends StatefulWidget {
  const StandingsPage({required this.service, super.key});
  final OpenLigaDbService service;

  @override
  State<StandingsPage> createState() => _StandingsPageState();
}

class _StandingsPageState extends State<StandingsPage> {
  List<LeagueStanding> _table = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load({bool refresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final table = await widget.service.fetchStandings(refresh: refresh);
      if (mounted) {
        setState(() {
          _table = table;
          _loading = false;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _error = error is MatchApiException
              ? error.message
              : 'No se pudo cargar la clasificación.';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Clasificación')),
    body: SafeArea(
      top: false,
      child: _loading && _table.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _table.isEmpty
          ? _ErrorPanel(message: _error!, retry: _load)
          : _table.isEmpty
          ? const Center(
              child: Text(
                'OpenLigaDB no devolvió posiciones para esta temporada.',
              ),
            )
          : RefreshIndicator(
              color: const Color(0xFFE30613),
              onRefresh: () => _load(refresh: true),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  Text(
                    'Bundesliga 2026/27',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  const Text('Datos de clasificación obtenidos de OpenLigaDB.'),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        children: [
                          const _TableHead(),
                          for (final row in _table) _StandingRow(standing: row),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    ),
  );
}

class _TableHead extends StatelessWidget {
  const _TableHead();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(12, 4, 12, 10),
    child: Row(
      children: [
        SizedBox(width: 25),
        Expanded(child: Text('EQUIPO')),
        SizedBox(width: 30, child: Text('PJ')),
        SizedBox(width: 48, child: Text('V-E-D')),
        SizedBox(width: 32, child: Text('DG')),
        SizedBox(width: 34, child: Text('PTS')),
      ],
    ),
  );
}

class _StandingRow extends StatelessWidget {
  const _StandingRow({required this.standing});
  final LeagueStanding standing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Row(
      children: [
        SizedBox(
          width: 25,
          child: Text(
            '${standing.place}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        Expanded(
          child: Row(
            children: [
              TeamCrest(team: _team, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  standing.teamName,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: 30, child: Text('${standing.matches}')),
        SizedBox(
          width: 48,
          child: Text('${standing.won}-${standing.drawn}-${standing.lost}'),
        ),
        SizedBox(width: 32, child: Text('${standing.goalDifference}')),
        SizedBox(
          width: 34,
          child: Text(
            '${standing.points}',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ],
    ),
  );

  // TeamCrest only needs a team identity and supports an optional resolved URL.
  LeagueTeam get _team => LeagueTeam(
    name: standing.teamName,
    id: standing.teamId,
    iconUrl: standing.iconUrl,
  );
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.retry});
  final String message;
  final Future<void> Function() retry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 44),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          FilledButton(onPressed: retry, child: const Text('Reintentar')),
        ],
      ),
    ),
  );
}
