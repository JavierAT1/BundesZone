import 'dart:async';

import 'package:flutter/material.dart';

import '../models/league_match.dart';
import '../models/team_crest_catalog.dart';
import '../services/openliga_db_service.dart';
import '../widgets/match_card.dart';
import '../widgets/match_error_state.dart';
import 'match_detail_page.dart';

class MatchesPage extends StatefulWidget {
  const MatchesPage({this.service, super.key});

  final OpenLigaDbService? service;

  @override
  State<MatchesPage> createState() => _MatchesPageState();
}

class _MatchesPageState extends State<MatchesPage> {
  late final OpenLigaDbService _service;
  late final bool _ownsService;
  final TextEditingController _searchController = TextEditingController();
  List<LeagueMatch> _matches = const [];
  TeamCrestCatalog _crestCatalog = TeamCrestCatalog.empty;
  bool _isLoading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _ownsService = widget.service == null;
    _service = widget.service ?? OpenLigaDbService();
    unawaited(_loadMatches());
  }

  Future<void> _loadMatches() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final matches = await _service.fetchMatches();
      if (!mounted) return;
      setState(() {
        _matches = matches;
        _isLoading = false;
      });
      unawaited(_loadCrestCatalog());
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is MatchApiException ? error.message : 'Ocurrió un error inesperado. Comprueba tu conexión e inténtalo de nuevo.';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadCrestCatalog() async {
    final catalog = await _service.fetchTeamCrestCatalog();
    if (!mounted || catalog.byId.isEmpty && catalog.byName.isEmpty) return;
    setState(() => _crestCatalog = catalog);
  }

  List<LeagueMatch> get _filteredMatches {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return _matches;
    return _matches
        .where((match) {
          return match.homeTeam.name.toLowerCase().contains(query) ||
              match.awayTeam.name.toLowerCase().contains(query) ||
              (match.homeTeam.shortName?.toLowerCase().contains(query) ??
                  false) ||
              (match.awayTeam.shortName?.toLowerCase().contains(query) ??
                  false);
        })
        .toList(growable: false);
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsService) _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleMatches = _filteredMatches;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFFE30613),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.sports_soccer, size: 21),
            ),
            const SizedBox(width: 10),
            const Text(
              'BundesZone',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar partidos',
            onPressed: _isLoading ? null : () => unawaited(_loadMatches()),
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'EXPLORADOR DE PARTIDOS',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: const Color(0xFFFF5A64),
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Bundesliga 2026/27',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Buscar por nombre de equipo',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Limpiar búsqueda',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isLoading && _matches.isNotEmpty)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: Color(0xFFE30613),
                  ),
                if (_error != null && _matches.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: _InlineError(
                      message: _error!,
                      onRetry: () => unawaited(_loadMatches()),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Text(
                    _query.trim().isEmpty
                        ? '${_matches.length} partidos descargados'
                        : '${visibleMatches.length} de ${_matches.length} partidos',
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: const Color(0xFFA9B7C2)),
                  ),
                ),
                Expanded(child: _buildMatchContent(visibleMatches)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMatchContent(List<LeagueMatch> visibleMatches) {
    if (_isLoading && _matches.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Color(0xFFE30613)),
            SizedBox(height: 16),
            Text('Consultando OpenLigaDB…'),
          ],
        ),
      );
    }

    if (_error != null && _matches.isEmpty) {
      return MatchErrorState(
        message: _error!,
        onRetry: () => unawaited(_loadMatches()),
      );
    }

    if (visibleMatches.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            _matches.isEmpty
                ? 'OpenLigaDB no devolvió partidos para esta temporada.'
                : 'No hay partidos que coincidan con la búsqueda.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: const Color(0xFFE30613),
      onRefresh: _loadMatches,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
        itemCount: visibleMatches.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final match = visibleMatches[index];
          return MatchCard(
            match: match,
            crestCatalog: _crestCatalog,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) =>
                    MatchDetailPage(match: match, crestCatalog: _crestCatalog),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF4A2026),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, color: Color(0xFFFF7A82)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
