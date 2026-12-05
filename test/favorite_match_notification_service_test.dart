import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bundeszone/services/favorite_match_notification_service.dart';
import 'package:bundeszone/services/openliga_db_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DateTime now;
  late _Gateway gateway;
  late List<Map<String, dynamic>> matches;
  late OpenLigaDbService api;

  setUp(() {
    now = DateTime(2026, 12, 5, 12);
    gateway = _Gateway();
    matches = [];
    SharedPreferences.setMockInitialValues({
      FavoriteMatchNotificationService.enabledKey: true,
      FavoriteMatchNotificationService.favoritesKey: ['FC Bayern München'],
    });
    api = OpenLigaDbService(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode(matches),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );
  });

  tearDown(() => api.dispose());

  test('schedules only reminders that are still 30 minutes ahead', () async {
    matches = [
      _fixture(101, now.add(const Duration(hours: 2))),
      _fixture(102, now.add(const Duration(minutes: 20))),
      _fixture(103, now.subtract(const Duration(minutes: 5))),
      _fixture(104, now.subtract(const Duration(hours: 3)), finished: true),
    ];
    final service = FavoriteMatchNotificationService(
      api: api,
      gateway: gateway,
      clock: () => now,
    );

    await service.initialize();

    expect(gateway.scheduled.keys, {
      FavoriteMatchNotificationService.reminderId(101),
    });
    expect(
      gateway.scheduled.values.single.at,
      now.add(const Duration(minutes: 90)),
    );
    expect(gateway.scheduled.values.single.body, contains('FC Bayern München'));
    expect(
      gateway.scheduled.values.single.body,
      contains('Bayer 04 Leverkusen'),
    );
  });

  test(
    'shows a new final result once and suppresses duplicate refreshes',
    () async {
      matches = [
        _fixture(201, now.subtract(const Duration(hours: 2)), finished: true),
      ];
      SharedPreferences.setMockInitialValues({
        FavoriteMatchNotificationService.enabledKey: true,
        FavoriteMatchNotificationService.favoritesKey: ['FC Bayern München'],
        'bundeszone.match_notifications.handled_results': <String>[],
      });
      final service = FavoriteMatchNotificationService(
        api: api,
        gateway: gateway,
        clock: () => now,
      );

      await service.initialize();
      await service.refresh();

      expect(gateway.shown, hasLength(1));
      expect(
        gateway.shown.single.id,
        FavoriteMatchNotificationService.resultId(201),
      );
      expect(gateway.shown.single.body, contains('4 – 2'));
    },
  );

  test(
    'disabling notifications cancels pending alarms and persists the switch',
    () async {
      final service = FavoriteMatchNotificationService(
        api: api,
        gateway: gateway,
        clock: () => now,
      );
      await service.initialize();
      gateway.pending.add(44);
      gateway.pending.add(45);

      await service.setEnabled(false);

      expect(gateway.scheduled, isEmpty);
      expect(gateway.pending, isEmpty);
      expect(service.isEnabled, isFalse);
      expect(
        (await SharedPreferences.getInstance()).getBool(
          FavoriteMatchNotificationService.enabledKey,
        ),
        isFalse,
      );
    },
  );

  test(
    'resetting profile cancels alarms and removes notification records',
    () async {
      SharedPreferences.setMockInitialValues({
        FavoriteMatchNotificationService.enabledKey: true,
        FavoriteMatchNotificationService.favoritesKey: ['FC Bayern München'],
        'bundeszone.match_notifications.handled_results': ['201'],
      });
      final service = FavoriteMatchNotificationService(
        api: api,
        gateway: gateway,
        clock: () => now,
      );
      await service.initialize();
      gateway.pending.addAll([42, 43]);

      await service.resetUserData();

      final preferences = await SharedPreferences.getInstance();
      expect(service.isEnabled, isFalse);
      expect(gateway.pending, isEmpty);
      expect(
        preferences.containsKey(FavoriteMatchNotificationService.enabledKey),
        isFalse,
      );
      expect(
        preferences.containsKey(FavoriteMatchNotificationService.favoritesKey),
        isFalse,
      );
      expect(
        preferences.containsKey(
          'bundeszone.match_notifications.handled_results',
        ),
        isFalse,
      );
    },
  );
}

Map<String, dynamic> _fixture(
  int id,
  DateTime kickoff, {
  bool finished = false,
}) => {
  'matchID': id,
  'matchDateTimeUTC': kickoff.toUtc().toIso8601String(),
  'leagueName': 'Bundesliga',
  'leagueSeason': 2026,
  'matchIsFinished': finished,
  'team1': {'teamId': 40, 'teamName': 'FC Bayern München'},
  'team2': {'teamId': 6, 'teamName': 'Bayer 04 Leverkusen'},
  'matchResults': finished
      ? [
          {
            'resultName': 'Final',
            'pointsTeam1': 4,
            'pointsTeam2': 2,
            'resultOrderID': 1,
            'resultTypeKind': 'After90Minutes',
          },
        ]
      : [],
};

class _Scheduled {
  const _Scheduled(this.at, this.body);
  final DateTime at;
  final String body;
}

class _Shown {
  const _Shown(this.id, this.body);
  final int id;
  final String body;
}

class _Gateway implements MatchNotificationGateway {
  final scheduled = <int, _Scheduled>{};
  final shown = <_Shown>[];
  final pending = <int>{};

  @override
  Future<void> initialize() async {}
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<Set<int>> pendingIds() async => {...pending, ...scheduled.keys};
  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) async {
    scheduled[id] = _Scheduled(at, body);
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {
    shown.add(_Shown(id, body));
  }

  @override
  Future<void> cancel(int id) async {
    pending.remove(id);
    scheduled.remove(id);
  }
}
