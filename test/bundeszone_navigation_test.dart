import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bundeszone/screens/bundeszone_shell.dart';
import 'package:bundeszone/services/image_capture_service.dart';
import 'package:bundeszone/services/favorite_match_notification_service.dart';
import 'package:bundeszone/services/openliga_db_service.dart';
import 'package:bundeszone/services/profile_photo_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('navega por Inicio, Partidos, Clasificación y Favoritos', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var standingsRequests = 0;
    final service = OpenLigaDbService(
      client: MockClient((request) async {
        if (request.url == OpenLigaDbService.standingsEndpoint) {
          standingsRequests++;
          return http.Response(
            jsonEncode([_standing]),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response(
          jsonEncode([_match]),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: BundesZoneShell(
          service: service,
          cameraService: _CameraStub(),
          photoStore: _PhotoStoreStub(),
          notificationService: FavoriteMatchNotificationService(
            api: service,
            gateway: _NotificationStub(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Fútbol alemán,\nen un solo lugar'), findsOneWidget);

    await tester.tap(find.text('Partidos').last);
    await tester.pumpAndSettle();
    expect(find.text('EXPLORADOR DE PARTIDOS'), findsOneWidget);

    await tester.tap(find.text('Clasificación').last);
    await tester.pumpAndSettle();
    expect(find.text('Clasificación'), findsWidgets);
    expect(find.text('FC Bayern München'), findsOneWidget);
    expect(standingsRequests, 1);

    await tester.tap(find.text('Favoritos').last);
    await tester.pumpAndSettle();
    expect(find.text('Fotografía de perfil'), findsOneWidget);
    expect(find.text('Equipos favoritos'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Eduardo');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(
      (await SharedPreferences.getInstance()).getString(
        'bundeszone.profile.user.name',
      ),
      'Eduardo',
    );

    await tester.scrollUntilVisible(
      find.text('FC Bayern München'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('FC Bayern München'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getStringList(
        FavoriteMatchNotificationService.favoritesKey,
      ),
      ['FC Bayern München'],
    );
  });

  testWidgets('perfil explica la denegación y mantiene la pantalla activa', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = OpenLigaDbService(
      client: MockClient((_) async => http.Response('[]', 200)),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: BundesZoneShell(
          service: service,
          cameraService: _CameraStub(permission: CameraPermissionResult.denied),
          photoStore: _PhotoStoreStub(),
          notificationService: FavoriteMatchNotificationService(
            api: service,
            gateway: _NotificationStub(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favoritos').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Se denegó el permiso'), findsOneWidget);
    expect(find.text('Equipos favoritos'), findsOneWidget);
  });

  testWidgets('restablecer perfil cancela sin cambios o limpia los datos', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'bundeszone.profile.user.name': 'Ana',
      'bundeszone.profile.photo.path': '/private/profile/profile_old.jpg',
      FavoriteMatchNotificationService.favoritesKey: ['FC Bayern München'],
      FavoriteMatchNotificationService.enabledKey: true,
      'bundeszone.match_notifications.handled_results': ['777'],
    });
    final service = OpenLigaDbService(
      client: MockClient((request) async {
        if (request.url == OpenLigaDbService.standingsEndpoint) {
          return http.Response(jsonEncode([_standing]), 200);
        }
        return http.Response('[]', 200);
      }),
    );
    final photoStore = _PhotoStoreStub();
    final notificationGateway = _NotificationStub();
    final notificationService = FavoriteMatchNotificationService(
      api: service,
      gateway: notificationGateway,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: BundesZoneShell(
          service: service,
          cameraService: _CameraStub(),
          photoStore: photoStore,
          notificationService: notificationService,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favoritos').last);
    await tester.pumpAndSettle();
    notificationGateway.pending.add(92);
    await tester.scrollUntilVisible(
      find.text('Restablecer perfil'),
      250,
      scrollable: find.byType(Scrollable).first,
    );

    final preferences = await SharedPreferences.getInstance();
    await tester.tap(find.text('Restablecer perfil'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        '¿Deseas restablecer tu perfil? Se eliminarán tu nombre, fotografía y equipos favoritos.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(preferences.getString('bundeszone.profile.user.name'), 'Ana');
    expect(
      preferences.getString('bundeszone.profile.photo.path'),
      '/private/profile/profile_old.jpg',
    );
    expect(
      preferences.getStringList(FavoriteMatchNotificationService.favoritesKey),
      ['FC Bayern München'],
    );
    expect(
      preferences.getBool(FavoriteMatchNotificationService.enabledKey),
      isTrue,
    );
    expect(
      preferences.getStringList(
        'bundeszone.match_notifications.handled_results',
      ),
      ['777'],
    );
    expect(photoStore.clearCalls, 0);
    expect(notificationGateway.cancelled, isEmpty);

    await tester.tap(find.text('Restablecer perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restablecer'));
    await tester.pumpAndSettle();

    expect(find.text('Perfil restablecido correctamente'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Tu perfil'),
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tu perfil'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
    await tester.scrollUntilVisible(
      find.text('Equipos favoritos'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byIcon(Icons.check), findsNothing);
    await tester.scrollUntilVisible(
      find.byType(SwitchListTile),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile).first).value,
      isFalse,
    );
    expect(preferences.containsKey('bundeszone.profile.user.name'), isFalse);
    expect(preferences.containsKey('bundeszone.profile.photo.path'), isFalse);
    expect(
      preferences.containsKey(FavoriteMatchNotificationService.favoritesKey),
      isFalse,
    );
    expect(
      preferences.containsKey(FavoriteMatchNotificationService.enabledKey),
      isFalse,
    );
    expect(
      preferences.containsKey('bundeszone.match_notifications.handled_results'),
      isFalse,
    );
    expect(photoStore.clearCalls, 1);
    expect(notificationGateway.cancelled, contains(92));
    service.dispose();
  });
}

final _standing = <String, dynamic>{
  'teamInfoId': 40,
  'teamName': 'FC Bayern München',
  'teamIconUrl': '',
  'points': 26,
  'opponentGoals': 10,
  'goals': 31,
  'matches': 12,
  'won': 7,
  'lost': 0,
  'draw': 5,
  'goalDiff': 21,
};

final _match = <String, dynamic>{
  'matchID': 1234,
  'matchDateTimeUTC': '2030-01-01T16:30:00Z',
  'leagueName': '1. Fußball-Bundesliga 2026/2027',
  'leagueSeason': 2026,
  'matchIsFinished': false,
  'group': {'groupName': '1. Spieltag'},
  'team1': {
    'teamId': 40,
    'teamName': 'FC Bayern München',
    'shortName': 'Bayern',
  },
  'team2': {
    'teamId': 6,
    'teamName': 'Bayer 04 Leverkusen',
    'shortName': 'Leverkusen',
  },
  'matchResults': [],
};

class _CameraStub implements ImageCaptureService {
  _CameraStub({this.permission = CameraPermissionResult.granted});
  final CameraPermissionResult permission;
  @override
  Future<CameraPermissionResult> requestCameraPermission() async => permission;
  @override
  Future<XFile?> takePhoto() async => null;
  @override
  Future<XFile?> pickFromGallery() async => null;
  @override
  Future<XFile?> retrieveLostImage() async => null;
  @override
  Future<bool> openApplicationSettings() async => true;
}

class _PhotoStoreStub implements ProfilePhotoStore {
  int clearCalls = 0;

  @override
  Future<File?> load() async => null;
  @override
  Future<File> save(XFile photo) async => File(photo.path);

  @override
  Future<void> clear() async {
    clearCalls++;
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('bundeszone.profile.photo.path');
  }
}

class _NotificationStub implements MatchNotificationGateway {
  final pending = <int>{};
  final cancelled = <int>[];

  @override
  Future<void> initialize() async {}
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<Set<int>> pendingIds() async => {...pending};
  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) async {}
  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {}
  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    pending.remove(id);
  }
}
