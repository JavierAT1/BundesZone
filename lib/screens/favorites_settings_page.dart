import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/image_capture_service.dart';
import '../services/openliga_db_service.dart';
import '../services/profile_photo_store.dart';

class FavoritesSettingsPage extends StatefulWidget {
  const FavoritesSettingsPage({
    required this.service,
    required this.cameraService,
    required this.photoStore,
    super.key,
  });

  final OpenLigaDbService service;
  final ImageCaptureService cameraService;
  final ProfilePhotoStore photoStore;

  @override
  State<FavoritesSettingsPage> createState() => _FavoritesSettingsPageState();
}

class _FavoritesSettingsPageState extends State<FavoritesSettingsPage> {
  static const _favoritesKey = 'bundeszone.favorite.team.names';
  List<String> _teams = const [];
  Set<String> _favorites = {};
  File? _photo;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _photoMessage;
  bool _showAppSettings = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    unawaited(_restorePhoto());
  }

  Future<void> _restorePhoto() async {
    try {
      var saved = await widget.photoStore.load();
      final interruptedPick = await widget.cameraService.retrieveLostImage();
      if (interruptedPick != null) {
        saved = await widget.photoStore.save(interruptedPick);
      }
      if (mounted) setState(() => _photo = saved);
    } on Object {
      if (mounted) {
        setState(
          () => _photoMessage = 'No se pudo recuperar la fotografía guardada.',
        );
      }
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final preferences = await SharedPreferences.getInstance();
    final storedFavorites =
        preferences.getStringList(_favoritesKey) ?? const [];
    try {
      final matches = await widget.service.fetchMatches();
      final names = <String>{};
      for (final match in matches) {
        names.add(match.homeTeam.name);
        names.add(match.awayTeam.name);
      }
      names.removeWhere((name) => name.trim().isEmpty);
      if (mounted) {
        setState(() {
          _teams = names.toList()..sort();
          _favorites = storedFavorites.toSet();
          _loading = false;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _favorites = storedFavorites.toSet();
          _error = error is MatchApiException
              ? error.message
              : 'No se pudieron cargar los equipos.';
          _loading = false;
        });
      }
    }
  }

  Future<void> _toggleFavorite(String team) async {
    final next = {..._favorites};
    if (!next.add(team)) next.remove(team);
    setState(() => _favorites = next);
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setStringList(_favoritesKey, next.toList()..sort());
    } on Object {
      if (mounted) {
        setState(() => _photoMessage = 'No se pudo guardar el favorito.');
      }
    }
  }

  Future<void> _takePhoto() async {
    await _capture(fromCamera: true);
  }

  Future<void> _choosePhoto() async {
    await _capture(fromCamera: false);
  }

  Future<void> _capture({required bool fromCamera}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _photoMessage = null;
      _showAppSettings = false;
    });
    try {
      XFile? selected;
      if (fromCamera) {
        switch (await widget.cameraService.requestCameraPermission()) {
          case CameraPermissionResult.granted:
            selected = await widget.cameraService.takePhoto();
            break;
          case CameraPermissionResult.denied:
            _setPhotoMessage(
              'Se denegó el permiso. Puedes concederlo la próxima vez que quieras tomar una foto.',
            );
            return;
          case CameraPermissionResult.permanentlyDenied:
            _setPhotoMessage(
              'El permiso quedó bloqueado. Habilítalo en Ajustes > Aplicaciones > BundesZone > Permisos > Cámara.',
              settings: true,
            );
            return;
          case CameraPermissionResult.restricted:
            _setPhotoMessage(
              'El acceso a la cámara está restringido por el dispositivo.',
            );
            return;
        }
      } else {
        selected = await widget.cameraService.pickFromGallery();
      }
      if (!mounted) return;
      if (selected == null) {
        _setPhotoMessage('No se seleccionó ninguna fotografía.');
        return;
      }
      final saved = await widget.photoStore.save(selected);
      if (mounted) {
        setState(() {
          _photo = saved;
          _photoMessage = 'Fotografía de perfil guardada en este dispositivo.';
        });
      }
    } on Object {
      if (mounted) {
        _setPhotoMessage(
          'No se pudo acceder a la cámara o guardar la foto. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _setPhotoMessage(String value, {bool settings = false}) {
    if (mounted) {
      setState(() {
        _photoMessage = value;
        _showAppSettings = settings;
      });
    }
  }

  Future<void> _openSettings() async {
    try {
      final opened = await widget.cameraService.openApplicationSettings();
      if (!opened) {
        _setPhotoMessage(
          'Abre Ajustes > Aplicaciones > BundesZone > Permisos > Cámara para habilitar el acceso.',
        );
      }
    } on Object {
      _setPhotoMessage(
        'Abre Ajustes > Aplicaciones > BundesZone > Permisos > Cámara para habilitar el acceso.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Favoritos y configuración')),
    body: SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text(
            'Perfil',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 58,
                    backgroundColor: const Color(0xFF263541),
                    backgroundImage: _photo == null ? null : FileImage(_photo!),
                    child: _photo == null
                        ? const Icon(Icons.person_outline, size: 62)
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Fotografía de perfil',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'La cámara solo se usa cuando eliges tomar una foto. También puedes escoger una imagen de tu galería.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _busy ? null : _takePhoto,
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('Tomar foto'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _choosePhoto,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Elegir de galería'),
                      ),
                    ],
                  ),
                  if (_busy)
                    const Padding(
                      padding: EdgeInsets.only(top: 14),
                      child: CircularProgressIndicator(),
                    ),
                  if (_photoMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _photoMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color:
                            _photoMessage!.startsWith('No se pudo') ||
                                _photoMessage!.startsWith('Se denegó') ||
                                _photoMessage!.startsWith('El permiso')
                            ? Theme.of(context).colorScheme.error
                            : null,
                      ),
                    ),
                  ],
                  if (_showAppSettings)
                    TextButton.icon(
                      onPressed: _openSettings,
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Abrir ajustes de la aplicación'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Equipos favoritos',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          const Text(
            'Elige equipos para conservarlos en esta instalación de BundesZone.',
          ),
          if (_loading && _teams.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_error != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.cloud_off_outlined),
                title: Text(_error!),
                trailing: IconButton(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                ),
              ),
            ),
          if (!_loading && _teams.isEmpty && _error == null)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No hay equipos recibidos de OpenLigaDB todavía.'),
            ),
          for (final team in _teams)
            Card(
              margin: const EdgeInsets.only(top: 8),
              child: CheckboxListTile(
                value: _favorites.contains(team),
                onChanged: (_) => _toggleFavorite(team),
                title: Text(team),
                controlAffinity: ListTileControlAffinity.trailing,
                secondary: const Icon(Icons.shield_outlined),
              ),
            ),
          const SizedBox(height: 20),
          Text(
            'Preferencias',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.notifications_none),
              title: Text('Notificaciones de partidos'),
              subtitle: Text('Pendiente de integrar.'),
            ),
          ),
        ],
      ),
    ),
  );
}
