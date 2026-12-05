import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/league_match.dart';
import '../models/league_standing.dart';
import '../models/team_crest_catalog.dart';

class MatchApiException implements Exception {
  const MatchApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class OpenLigaDbService {
  OpenLigaDbService({http.Client? client}) : _client = client ?? http.Client();

  static final Uri endpoint = Uri.parse(
    'https://api.openligadb.de/getmatchdata/bl1/2026',
  );
  static final Uri standingsEndpoint = Uri.parse(
    'https://api.openligadb.de/getbltable/bl1/2026',
  );

  final http.Client _client;
  Future<TeamCrestCatalog>? _crestCatalogRequest;
  Future<List<dynamic>>? _standingsJsonRequest;

  Future<List<LeagueMatch>> fetchMatches() async {
    late final http.Response response;
    try {
      response = await _client
          .get(endpoint, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const MatchApiException(
        'La consulta tardó demasiado. Comprueba tu conexión e inténtalo de nuevo.',
      );
    } on SocketException {
      throw const MatchApiException(
        'No hay conexión con OpenLigaDB. Revisa internet e inténtalo de nuevo.',
      );
    } on http.ClientException {
      throw const MatchApiException(
        'No se pudo conectar con OpenLigaDB. Inténtalo de nuevo.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw MatchApiException(
        'OpenLigaDB respondió con el código ${response.statusCode}. Inténtalo de nuevo.',
      );
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List) {
        throw const FormatException('La respuesta no contiene una lista.');
      }
      return decoded
          .whereType<Map>()
          .map((item) => LeagueMatch.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false);
    } on FormatException {
      throw const MatchApiException(
        'Los datos recibidos no tienen el formato esperado. Inténtalo de nuevo.',
      );
    } on TypeError {
      throw const MatchApiException(
        'No se pudieron interpretar los datos de OpenLigaDB.',
      );
    }
  }

  Future<TeamCrestCatalog> fetchTeamCrestCatalog() {
    return _crestCatalogRequest ??= _requestTeamCrestCatalog();
  }

  Future<List<LeagueStanding>> fetchStandings({bool refresh = false}) async {
    if (refresh) {
      _standingsJsonRequest = null;
      _crestCatalogRequest = null;
    }
    try {
      final decoded = await _getStandingsJson();
      return [
        for (var i = 0; i < decoded.length; i++)
          if (decoded[i] is Map)
            LeagueStanding.fromJson(
              Map<String, dynamic>.from(decoded[i] as Map),
              i,
            ),
      ];
    } on FormatException {
      throw const MatchApiException(
        'La clasificación recibida no tiene el formato esperado.',
      );
    } on TypeError {
      throw const MatchApiException(
        'No se pudo interpretar la clasificación de OpenLigaDB.',
      );
    }
  }

  Future<TeamCrestCatalog> _requestTeamCrestCatalog() async {
    try {
      final decoded = await _getStandingsJson();
      final catalog = TeamCrestCatalog.fromStandings(decoded);
      if (catalog.byId.isEmpty && catalog.byName.isEmpty) {
        _crestCatalogRequest = null;
      }
      return catalog;
    } on Object {
      // Crest data is optional; the match endpoint still provides a fallback URL.
      _crestCatalogRequest = null;
      return TeamCrestCatalog.empty;
    }
  }

  Future<List<dynamic>> _getStandingsJson() async {
    final request = _standingsJsonRequest ??= _requestStandingsJson();
    try {
      return await request;
    } on Object {
      if (identical(_standingsJsonRequest, request)) {
        _standingsJsonRequest = null;
      }
      rethrow;
    }
  }

  Future<List<dynamic>> _requestStandingsJson() async {
    late final http.Response response;
    try {
      response = await _client
          .get(standingsEndpoint, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const MatchApiException(
        'La consulta de clasificación tardó demasiado.',
      );
    } on SocketException {
      throw const MatchApiException(
        'No hay conexión para consultar la clasificación.',
      );
    } on http.ClientException {
      throw const MatchApiException('No se pudo conectar con OpenLigaDB.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw MatchApiException(
        'OpenLigaDB respondió con el código ${response.statusCode}.',
      );
    }
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List) {
        throw const FormatException('La respuesta no es una lista.');
      }
      return decoded;
    } on FormatException {
      throw const MatchApiException(
        'La clasificación recibida no tiene el formato esperado.',
      );
    }
  }

  void dispose() => _client.close();
}
