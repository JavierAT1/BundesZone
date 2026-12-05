import 'dart:async';

import 'package:flutter/material.dart';

import '../models/league_match.dart';
import '../models/team_crest_catalog.dart';
import '../services/openliga_db_service.dart';
import '../widgets/match_card.dart';
import 'match_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    required this.service,
    required this.onOpenMatches,
    required this.onOpenStandings,
    super.key,
  });

  final OpenLigaDbService service;
  final VoidCallback onOpenMatches;
  final VoidCallback onOpenStandings;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<LeagueMatch>? _matches;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final matches = await widget.service.fetchMatches();
      if (mounted) {
        setState(() {
          _matches = matches;
          _error = null;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(
          () => _error = error is MatchApiException
              ? error.message
              : 'No se pudieron cargar los partidos.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches ?? const <LeagueMatch>[];
    final upcoming = matches.where((match) => !match.isFinished).toList()
      ..sort((a, b) => a.kickoff.compareTo(b.kickoff));
    final recent = matches.where((match) => match.isFinished).toList()
      ..sort((a, b) => b.kickoff.compareTo(a.kickoff));
    final featured = [
      ...upcoming.take(2),
      ...recent.take(upcoming.isEmpty ? 2 : 1),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'BundesZone',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: const Color(0xFFE30613),
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8F101A), Color(0xFF35171F)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BUNDESLIGA · TEMPORADA 2026/27',
                      style: TextStyle(
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w800,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Fútbol alemán,\nen un solo lugar',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.tonal(
                      onPressed: widget.onOpenMatches,
                      child: const Text('Explorar partidos'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Jornada y resultados',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  TextButton(
                    onPressed: widget.onOpenMatches,
                    child: const Text('Ver todos'),
                  ),
                ],
              ),
              if (_matches == null && _error == null)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(_error!),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (featured.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'OpenLigaDB no devolvió partidos para mostrar.',
                    ),
                  ),
                )
              else
                for (final match in featured)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: MatchCard(
                      match: match,
                      crestCatalog: TeamCrestCatalog.empty,
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => MatchDetailPage(match: match),
                        ),
                      ),
                    ),
                  ),
              const SizedBox(height: 14),
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.emoji_events_outlined,
                    color: Color(0xFFFF5A64),
                  ),
                  title: const Text('Clasificación actualizada'),
                  subtitle: const Text(
                    'Consulta posiciones y estadísticas de la tabla.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.onOpenStandings,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
