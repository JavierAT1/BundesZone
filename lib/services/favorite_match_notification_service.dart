import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import '../models/league_match.dart';
import 'openliga_db_service.dart';

abstract interface class MatchNotificationGateway {
  Future<void> initialize();
  Future<bool> requestPermission();
  Future<Set<int>> pendingIds();
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  });
  Future<void> show({
    required int id,
    required String title,
    required String body,
  });
  Future<void> cancel(int id);
}

class FlutterLocalMatchNotificationGateway implements MatchNotificationGateway {
  FlutterLocalMatchNotificationGateway({
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  @override
  Future<void> initialize() async {
    timezone_data.initializeTimeZones();
    try {
      final local = await FlutterTimezone.getLocalTimezone();
      timezone.setLocalLocation(timezone.getLocation(local.identifier));
    } on Object {
      timezone.setLocalLocation(timezone.getLocation('Etc/UTC'));
    }
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
  }

  @override
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? true;
  }

  @override
  Future<Set<int>> pendingIds() async =>
      (await _plugin.pendingNotificationRequests())
          .map((request) => request.id)
          .toSet();

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) => _plugin.zonedSchedule(
    id,
    title,
    body,
    timezone.TZDateTime.from(at.toLocal(), timezone.local),
    _details,
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
  );

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) => _plugin.show(id, title, body, _details);

  @override
  Future<void> cancel(int id) => _plugin.cancel(id);

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'bundeszone_favorite_matches',
      'Partidos favoritos',
      channelDescription:
          'Recordatorios de inicio y resultados de equipos favoritos.',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );
}

class FavoriteMatchNotificationService {
  FavoriteMatchNotificationService({
    required this.api,
    MatchNotificationGateway? gateway,
    Future<SharedPreferences> Function()? preferencesProvider,
    DateTime Function()? clock,
  }) : _gateway = gateway ?? FlutterLocalMatchNotificationGateway(),
       _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance,
       _clock = clock ?? DateTime.now;

  static const enabledKey = 'bundeszone.match_notifications.enabled';
  static const favoritesKey = 'bundeszone.favorite.team.names';
  static const _handledResultsKey =
      'bundeszone.match_notifications.handled_results';
  static const _reminderMinutes = 30;

  final OpenLigaDbService api;
  final MatchNotificationGateway _gateway;
  final Future<SharedPreferences> Function() _preferencesProvider;
  final DateTime Function() _clock;
  bool _initialized = false;
  bool _enabled = false;
  int _generation = 0;

  bool get isEnabled => _enabled;

  Future<void> initialize() async {
    if (_initialized) return;
    await _gateway.initialize();
    final preferences = await _preferencesProvider();
    _enabled = preferences.getBool(enabledKey) ?? false;
    _initialized = true;
    if (_enabled) await refresh();
  }

  Future<bool> setEnabled(bool enabled) async {
    await initialize();
    final preferences = await _preferencesProvider();
    if (!enabled) {
      _enabled = false;
      await preferences.setBool(enabledKey, false);
      for (final id in await _gateway.pendingIds()) {
        await _gateway.cancel(id);
      }
      return true;
    }

    if (!await _gateway.requestPermission()) return false;
    _enabled = true;
    await preferences.setBool(enabledKey, true);
    await refresh();
    return true;
  }

  Future<void> favoritesChanged() async {
    await initialize();
    if (_enabled) await refresh();
  }

  Future<void> resetUserData() async {
    final preferences = await _preferencesProvider();
    _enabled = false;
    _generation++;
    await preferences.remove(enabledKey);
    await preferences.remove(favoritesKey);
    await preferences.remove(_handledResultsKey);

    await _gateway.initialize();
    for (final id in await _gateway.pendingIds()) {
      await _gateway.cancel(id);
    }
    _initialized = true;
  }

  Future<void> refresh() async {
    if (!_enabled) return;
    final generation = _generation;
    try {
      final preferences = await _preferencesProvider();
      final favorites =
          (preferences.getStringList(favoritesKey) ?? const <String>[])
              .map(_normalizeName)
              .toSet();
      final matches = await api.fetchMatches();
      if (!_enabled || generation != _generation) return;
      final now = _clock();

      final pending = await _gateway.pendingIds();
      final reminderMatches = <LeagueMatch, DateTime>{};
      for (final match in matches) {
        if (!_isFavoriteMatch(match, favorites) ||
            match.isFinished ||
            !match.kickoff.isAfter(now)) {
          continue;
        }
        final reminderTime = match.kickoff.subtract(
          const Duration(minutes: _reminderMinutes),
        );
        if (reminderTime.isAfter(now)) {
          reminderMatches[match] = reminderTime;
        }
      }

      final desiredReminderIds = reminderMatches.keys
          .map((match) => _reminderId(match.id))
          .toSet();
      for (final id in pending.where((id) => id.isEven)) {
        if (!_enabled || generation != _generation) return;
        if (!desiredReminderIds.contains(id)) await _gateway.cancel(id);
      }
      for (final entry in reminderMatches.entries) {
        if (!_enabled || generation != _generation) return;
        final match = entry.key;
        await _gateway.schedule(
          id: _reminderId(match.id),
          at: entry.value,
          title: 'Partido de tu equipo favorito',
          body:
              '${match.homeTeam.name} vs. ${match.awayTeam.name} comienza en 30 minutos.',
        );
      }

      if (!_enabled || generation != _generation) return;
      await _notifyNewResults(matches, favorites, preferences);
    } on Object {
      // Network or scheduler errors leave existing alarms intact for a later retry.
    }
  }

  Future<void> _notifyNewResults(
    List<LeagueMatch> matches,
    Set<String> favorites,
    SharedPreferences preferences,
  ) async {
    final stored = preferences.getStringList(_handledResultsKey);
    final handled = stored?.toSet() ?? <String>{};
    if (stored == null) {
      handled.addAll(
        matches
            .where((match) => match.isFinished)
            .map((match) => '${match.id}'),
      );
      await preferences.setStringList(_handledResultsKey, handled.toList());
      return;
    }

    var changed = false;
    for (final match in matches.where((item) => item.isFinished)) {
      final key = '${match.id}';
      if (handled.contains(key)) continue;
      if (!_isFavoriteMatch(match, favorites)) {
        handled.add(key);
        changed = true;
        continue;
      }
      final result = match.finalResult;
      if (result?.homeScore == null || result?.awayScore == null) continue;
      await _gateway.show(
        id: _resultId(match.id),
        title: 'Resultado final',
        body:
            '${match.homeTeam.name} ${result!.homeScore} – ${result.awayScore} ${match.awayTeam.name}',
      );
      handled.add(key);
      changed = true;
    }
    if (changed) {
      await preferences.setStringList(_handledResultsKey, handled.toList());
    }
  }

  static int reminderId(int matchId) => _reminderId(matchId);
  static int resultId(int matchId) => _resultId(matchId);

  static int _reminderId(int matchId) => matchId * 2;
  static int _resultId(int matchId) => matchId * 2 + 1;

  static bool _isFavoriteMatch(LeagueMatch match, Set<String> favorites) =>
      favorites.contains(_normalizeName(match.homeTeam.name)) ||
      favorites.contains(_normalizeName(match.awayTeam.name));

  static String _normalizeName(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}
