import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bundeszone/screens/matches_page.dart';
import 'package:bundeszone/services/openliga_db_service.dart';
import 'package:bundeszone/screens/match_detail_page.dart';
import 'package:bundeszone/models/league_match.dart';
import 'package:bundeszone/models/team_crest_catalog.dart';
import 'package:bundeszone/screens/standings_page.dart';
import 'package:bundeszone/widgets/team_crest.dart';

void main() {
  testWidgets('muestra iniciales cuando un equipo no tiene escudo', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TeamCrest(team: LeagueTeam(name: 'Eintracht Frankfurt')),
        ),
      ),
    );

    expect(find.text('EF'), findsOneWidget);
  });

  test('resuelve el escudo de Hamburger SV desde el catálogo compartido', () {
    const team = LeagueTeam(name: 'Hamburger SV', id: 100);
    expect(
      TeamCrestCatalog.empty.resolve(team),
      'https://upload.wikimedia.org/wikipedia/commons/f/f7/Hamburger_SV_logo.svg',
    );
  });

  testWidgets('la clasificación conserva posiciones sin mostrar #', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StandingsPage(service: _service((_) async => _response([]))),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('#'), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('muestra estado de carga mientras espera la API', (tester) async {
    final response = Completer<http.Response>();
    final service = _service((_) => response.future);

    await tester.pumpWidget(_app(service));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    response.complete(_response(_fixtures(1)));
    await tester.pumpAndSettle();
    expect(find.text('1 partidos descargados'), findsOneWidget);
  });

  testWidgets('muestra los partidos recibidos de la API', (tester) async {
    final service = _service((_) async => _response(_fixtures(25)));

    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();

    expect(find.text('25 partidos descargados'), findsOneWidget);
    expect(find.text('FC Bayern München'), findsOneWidget);
    expect(find.text('1. Spieltag'), findsNothing);
    final crest = tester.widget<TeamCrest>(find.byType(TeamCrest).first);
    expect(
      crest.catalog.resolve(crest.team),
      'https://crests.example/bayern.svg',
    );
  });

  testWidgets('filtra localmente por nombre de equipo', (tester) async {
    var requests = 0;
    final service = _service((_) async {
      requests++;
      return _response(_fixtures(25));
    });

    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Leipzig');
    await tester.pumpAndSettle();

    expect(find.text('1 de 25 partidos'), findsOneWidget);
    expect(find.text('RB Leipzig'), findsOneWidget);
    expect(find.text('Heimteam 1'), findsNothing);
    expect(requests, 1);
  });

  testWidgets('navega al detalle con los datos del partido', (tester) async {
    final service = _service((_) async => _response(_fixtures(1)));

    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();

    expect(find.byType(MatchDetailPage), findsOneWidget);
    expect(find.text('Detalle del partido'), findsOneWidget);
    expect(find.text('Allianz Arena · München'), findsOneWidget);
    final detailCrest = tester.widget<TeamCrest>(find.byType(TeamCrest).first);
    expect(
      detailCrest.catalog.resolve(detailCrest.team),
      'https://crests.example/bayern.svg',
    );
    await tester.scrollUntilVisible(
      find.text('Descanso'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Descanso'), findsOneWidget);
    expect(find.text('Final'), findsOneWidget);
  });

  testWidgets('presenta error offline y reintenta la petición', (tester) async {
    var requests = 0;
    final service = _service((_) async {
      requests++;
      if (requests == 1) throw const SocketException('Sin conexión');
      return _response(_fixtures(20));
    });

    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();

    expect(find.text('No se pudieron cargar los partidos'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(requests, 2);
    expect(find.text('20 partidos descargados'), findsOneWidget);
  });
}

Widget _app(OpenLigaDbService service) {
  return MaterialApp(
    theme: ThemeData.dark(useMaterial3: true),
    home: MatchesPage(service: service),
  );
}

OpenLigaDbService _service(
  Future<http.Response> Function(http.Request) handler,
) {
  return OpenLigaDbService(
    client: MockClient((request) {
      if (request.url == OpenLigaDbService.standingsEndpoint) {
        return Future.value(_response(_standingsFixtures()));
      }
      return handler(request);
    }),
  );
}

http.Response _response(List<Map<String, dynamic>> matches) => http.Response(
  jsonEncode(matches),
  200,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

List<Map<String, dynamic>> _fixtures(int count) {
  return List.generate(count, (index) {
    final homeName = index == 0 ? 'FC Bayern München' : 'Heimteam $index';
    final awayName = index == 0 ? 'RB Leipzig' : 'Gastteam $index';
    return {
      'matchID': 90000 + index,
      'matchDateTimeUTC': '2030-01-01T16:30:00Z',
      'leagueName': '1. Fußball-Bundesliga 2026/2027',
      'leagueSeason': 2026,
      'matchIsFinished': true,
      'group': {'groupName': '1. Spieltag'},
      'team1': {
        'teamId': index == 0 ? 40 : 1000 + index,
        'teamName': homeName,
        'shortName': homeName,
      },
      'team2': {
        'teamId': index == 0 ? 1635 : 2000 + index,
        'teamName': awayName,
        'shortName': awayName,
      },
      'location': {
        'locationStadium': 'Allianz Arena',
        'locationCity': 'München',
      },
      'lastUpdateDateTime': '2030-01-01T18:30:00',
      'matchResults': [
        {
          'resultName': 'Descanso',
          'pointsTeam1': 1,
          'pointsTeam2': 0,
          'resultOrderID': 1,
          'resultTypeKind': 'HalfTime',
        },
        {
          'resultName': 'Final',
          'pointsTeam1': 2,
          'pointsTeam2': 1,
          'resultOrderID': 2,
          'resultTypeKind': 'After90Minutes',
        },
      ],
      'goals': [
        {
          'goalGetterName': 'Jugador de prueba',
          'matchMinute': 45,
          'isPenalty': false,
          'isOwnGoal': false,
        },
      ],
    };
  });
}

List<Map<String, dynamic>> _standingsFixtures() => [
  {
    'teamInfoId': 40,
    'teamId': 40,
    'teamName': 'FC Bayern München',
    'teamIconUrl': 'http://crests.example/bayern.svg',
  },
  {
    'teamInfoId': 1635,
    'teamId': 1635,
    'teamName': 'RB Leipzig',
    'teamIconUrl': 'https://crests.example/leipzig.png',
  },
];
