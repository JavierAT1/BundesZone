import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/league_match.dart';
import '../models/league_standing.dart';
import '../models/team_crest_catalog.dart';
import '../services/favorite_match_notification_service.dart';
import '../services/image_capture_service.dart';
import '../services/openliga_db_service.dart';
import '../services/profile_photo_store.dart';
import '../widgets/team_crest.dart';

class FavoritesSettingsPage extends StatefulWidget {
  const FavoritesSettingsPage({
    required this.service,
    required this.cameraService,
    required this.photoStore,
    required this.notificationService,
    super.key,
  });

  final OpenLigaDbService service;
  final ImageCaptureService cameraService;
  final ProfilePhotoStore photoStore;
  final FavoriteMatchNotificationService notificationService;

  @override
  State<FavoritesSettingsPage> createState() => _FavoritesSettingsPageState();
}

class _FavoritesSettingsPageState extends State<FavoritesSettingsPage>
    with WidgetsBindingObserver {
  static const _favoritesKey = 'bundeszone.favorite.team.names';
  static const _userNameKey = 'bundeszone.profile.user.name';
  List<LeagueStanding> _teams = const [];
  TeamCrestCatalog _crestCatalog = TeamCrestCatalog.empty;
  Set<String> _favorites = {};
  late final TextEditingController _nameController;
  Timer? _nameSaveTimer;
  Timer? _notificationRefreshTimer;
  String _userName = '';
  File? _photo;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _photoMessage;
  bool _showAppSettings = false;
  bool _notificationsEnabled = false;
  bool _notificationsBusy = true;
  bool _resettingProfile = false;
  int _profileGeneration = 0;
  String? _notificationMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
    unawaited(_restorePhoto());
    unawaited(_initializeNotifications());
  }

  Future<void> _initializeNotifications() async {
    try {
      await widget.notificationService.initialize();
      if (mounted) {
        setState(() {
          _notificationsEnabled = widget.notificationService.isEnabled;
          _notificationMessage = null;
        });
        _configureNotificationRefresh();
      }
    } on Object {
      if (mounted) {
        setState(
          () => _notificationMessage =
              'No se pudieron preparar las notificaciones en este dispositivo.',
        );
      }
    } finally {
      if (mounted) setState(() => _notificationsBusy = false);
    }
  }

  void _configureNotificationRefresh() {
    _notificationRefreshTimer?.cancel();
    if (_notificationsEnabled) {
      _notificationRefreshTimer = Timer.periodic(
        const Duration(minutes: 5),
        (_) => unawaited(widget.notificationService.refresh()),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _notificationsEnabled) {
      unawaited(widget.notificationService.refresh());
    }
  }

  Future<void> _restorePhoto() async {
    final generation = _profileGeneration;
    try {
      var saved = await widget.photoStore.load();
      if (!mounted || generation != _profileGeneration) return;
      final interruptedPick = await widget.cameraService.retrieveLostImage();
      if (!mounted || generation != _profileGeneration) return;
      if (interruptedPick != null) {
        saved = await widget.photoStore.save(interruptedPick);
      }
      if (mounted && generation == _profileGeneration) {
        setState(() => _photo = saved);
      }
    } on Object {
      if (mounted && generation == _profileGeneration) {
        setState(
          () => _photoMessage = 'No se pudo recuperar la fotografía guardada.',
        );
      }
    }
  }

  Future<void> _load() async {
    final generation = _profileGeneration;
    setState(() {
      _loading = true;
      _error = null;
    });
    final preferences = await SharedPreferences.getInstance();
    final storedFavorites =
        preferences.getStringList(_favoritesKey) ?? const [];
    final storedName = preferences.getString(_userNameKey) ?? '';
    if (mounted && generation == _profileGeneration) {
      _nameController.text = storedName;
      _userName = storedName;
    }
    try {
      final standings = await widget.service.fetchStandings();
      final catalog = await widget.service.fetchTeamCrestCatalog();
      if (mounted) {
        setState(() {
          _teams = standings;
          _crestCatalog = catalog;
          if (generation == _profileGeneration) {
            _favorites = storedFavorites.toSet();
          }
          _loading = false;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          if (generation == _profileGeneration) {
            _favorites = storedFavorites.toSet();
          }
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
      await widget.notificationService.favoritesChanged();
    } on Object {
      if (mounted) {
        setState(() => _photoMessage = 'No se pudo guardar el favorito.');
      }
    }
  }

  void _onNameChanged(String value) {
    setState(() => _userName = value.trim());
    _nameSaveTimer?.cancel();
    final generation = _profileGeneration;
    _nameSaveTimer = Timer(const Duration(milliseconds: 350), () {
      unawaited(_persistName(value, generation));
    });
  }

  Future<void> _persistName(String value, [int? generation]) async {
    final preferences = await SharedPreferences.getInstance();
    if (generation != null && generation != _profileGeneration) return;
    final cleaned = value.trim();
    if (cleaned.isEmpty) {
      await preferences.remove(_userNameKey);
    } else {
      await preferences.setString(_userNameKey, cleaned);
    }
  }

  Future<void> _resetProfile() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restablecer perfil'),
        content: const Text(
          '¿Deseas restablecer tu perfil? Se eliminarán tu nombre, fotografía y equipos favoritos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Restablecer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    _nameSaveTimer?.cancel();
    _notificationRefreshTimer?.cancel();
    _profileGeneration++;
    setState(() => _resettingProfile = true);

    Object? cleanupError;
    try {
      await widget.notificationService.resetUserData();
    } on Object catch (error) {
      cleanupError = error;
    }
    try {
      await widget.photoStore.clear();
    } on Object catch (error) {
      cleanupError ??= error;
    }
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_userNameKey);
      await preferences.remove(_favoritesKey);
    } on Object catch (error) {
      cleanupError ??= error;
    }

    if (!mounted) return;
    _nameController.clear();
    setState(() {
      _userName = '';
      _photo = null;
      _favorites.clear();
      _notificationsEnabled = false;
      _photoMessage = null;
      _notificationMessage = null;
      _showAppSettings = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cleanupError == null ? 'Perfil restablecido correctamente' : 'Se restableció el perfil, pero no se pudieron cancelar todas las notificaciones.',
        ),
      ),
    );
    setState(() => _resettingProfile = false);
  }

  Future<void> _setNotificationsEnabled(bool enabled) async {
    if (_notificationsBusy) return;
    setState(() {
      _notificationsBusy = true;
      _notificationMessage = null;
    });
    try {
      final accepted = await widget.notificationService.setEnabled(enabled);
      if (!mounted) return;
      setState(() {
        _notificationsEnabled = accepted && enabled;
        _notificationMessage = accepted
            ? (enabled
                  ? 'Se actualizaron los recordatorios de tus favoritos.'
                  : 'Se cancelaron los recordatorios pendientes.')
            : 'Permite las notificaciones en Android para activarlas.';
      });
      _configureNotificationRefresh();
    } on Object {
      if (mounted) {
        setState(() {
          _notificationsEnabled = widget.notificationService.isEnabled;
          _notificationMessage = 'No se pudieron actualizar las notificaciones. Inténtalo de nuevo.';
        });
        _configureNotificationRefresh();
      }
    } finally {
      if (mounted) setState(() => _notificationsBusy = false);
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
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notificationRefreshTimer?.cancel();
    _nameSaveTimer?.cancel();
    unawaited(_persistName(_nameController.text, _profileGeneration));
    _nameController.dispose();
    super.dispose();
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
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 48,
                        backgroundColor: const Color(0xFF263541),
                        backgroundImage: _photo == null
                            ? null
                            : FileImage(_photo!),
                        child: _photo == null
                            ? const Icon(Icons.person_outline, size: 52)
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _userName.isEmpty ? 'Tu perfil' : _userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _nameController,
                              onChanged: _onNameChanged,
                              onSubmitted: _persistName,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.done,
                              decoration: const InputDecoration(
                                labelText: 'Nombre de usuario',
                                hintText: 'Escribe tu nombre',
                                prefixIcon: Icon(Icons.edit_outlined),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
          if (_teams.isNotEmpty)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 12),
              itemCount: _teams.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.78,
              ),
              itemBuilder: (context, index) {
                final team = _teams[index];
                final isSelected = _favorites.contains(team.teamName);
                final identity = LeagueTeam(
                  id: team.teamId,
                  name: team.teamName,
                  iconUrl: team.iconUrl,
                );
                return Material(
                  color: isSelected
                      ? const Color(0xFF4A2026)
                      : const Color(0xFF1B2732),
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _toggleFavorite(team.teamName),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFFE30613)
                              : const Color(0xFF2A3946),
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TeamCrest(
                                team: identity,
                                catalog: _crestCatalog,
                                size: 50,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                team.teamName,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          if (isSelected)
                            const Positioned(
                              top: 0,
                              right: 0,
                              child: CircleAvatar(
                                radius: 11,
                                backgroundColor: Color(0xFFE30613),
                                child: Icon(
                                  Icons.check,
                                  size: 15,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 20),
          Text(
            'Preferencias',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: _notificationsEnabled,
                  onChanged: _notificationsBusy
                      ? null
                      : _setNotificationsEnabled,
                  title: const Text('Notificaciones de partidos favoritos'),
                  subtitle: const Text(
                    'Aviso 30 minutos antes y resultado final.',
                  ),
                  secondary: _notificationsBusy
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.notifications_none),
                ),
                if (_notificationMessage != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _notificationMessage!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Text(
                    'Los recordatorios se programan en este dispositivo. La detección de resultados requiere que BundesZone vuelva a consultar OpenLigaDB; Android puede retrasar alarmas y limitar comprobaciones en segundo plano.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _resettingProfile || _notificationsBusy
                ? null
                : _resetProfile,
            icon: _resettingProfile
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.restart_alt),
            label: const Text('Restablecer perfil'),
          ),
        ],
      ),
    ),
  );
}
