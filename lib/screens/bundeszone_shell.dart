import 'package:flutter/material.dart';

import '../services/openliga_db_service.dart';
import '../services/profile_photo_store.dart';
import '../services/image_capture_service.dart';
import '../services/favorite_match_notification_service.dart';
import 'favorites_settings_page.dart';
import 'home_page.dart';
import 'matches_page.dart';
import 'standings_page.dart';

class BundesZoneShell extends StatefulWidget {
  const BundesZoneShell({
    this.service,
    this.cameraService,
    this.photoStore,
    this.notificationService,
    super.key,
  });

  final OpenLigaDbService? service;
  final ImageCaptureService? cameraService;
  final ProfilePhotoStore? photoStore;
  final FavoriteMatchNotificationService? notificationService;

  @override
  State<BundesZoneShell> createState() => _BundesZoneShellState();
}

class _BundesZoneShellState extends State<BundesZoneShell> {
  late final OpenLigaDbService _api = widget.service ?? OpenLigaDbService();
  late final bool _ownsApi = widget.service == null;
  late final ImageCaptureService _camera =
      widget.cameraService ?? DeviceImageCaptureService();
  late final ProfilePhotoStore _photoStore =
      widget.photoStore ?? LocalProfilePhotoStore();
  late final FavoriteMatchNotificationService _notificationService =
      widget.notificationService ?? FavoriteMatchNotificationService(api: _api);
  int _selectedIndex = 0;

  @override
  void dispose() {
    if (_ownsApi) _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomePage(
        service: _api,
        onOpenMatches: () => _select(1),
        onOpenStandings: () => _select(2),
      ),
      MatchesPage(service: _api),
      StandingsPage(service: _api),
      FavoritesSettingsPage(
        service: _api,
        cameraService: _camera,
        photoStore: _photoStore,
        notificationService: _notificationService,
      ),
    ];
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.sports_soccer_outlined),
            selectedIcon: Icon(Icons.sports_soccer),
            label: 'Partidos',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events),
            label: 'Clasificación',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Favoritos',
          ),
        ],
      ),
    );
  }

  void _select(int index) => setState(() => _selectedIndex = index);
}
