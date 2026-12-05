import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class ProfilePhotoStore {
  Future<File?> load();
  Future<File> save(XFile photo);
  Future<void> clear();
}

class LocalProfilePhotoStore implements ProfilePhotoStore {
  LocalProfilePhotoStore({
    Future<Directory> Function()? supportDirectoryProvider,
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _supportDirectoryProvider =
           supportDirectoryProvider ?? getApplicationSupportDirectory,
       _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  final Future<Directory> Function() _supportDirectoryProvider;
  final Future<SharedPreferences> Function() _preferencesProvider;
  static const _key = 'bundeszone.profile.photo.path';

  @override
  Future<File?> load() async {
    final preferences = await _preferencesProvider();
    final path = preferences.getString(_key);
    if (path == null) return null;
    final file = File(path);
    if (await file.exists()) return file;
    await preferences.remove(_key);
    return null;
  }

  @override
  Future<File> save(XFile photo) async {
    final directory = await _supportDirectoryProvider();
    final profileDirectory = Directory('${directory.path}/profile');
    await profileDirectory.create(recursive: true);
    final preferences = await _preferencesProvider();
    final oldPath = preferences.getString(_key);
    final sourceName = photo.path.split(Platform.pathSeparator).last;
    final extension =
        RegExp(r'\.[a-zA-Z0-9]+$').firstMatch(sourceName)?.group(0) ?? '.jpg';
    final destination = File(
      '${profileDirectory.path}/profile_${DateTime.now().microsecondsSinceEpoch}$extension',
    );
    final saved = await File(photo.path).copy(destination.path);
    await preferences.setString(_key, saved.path);
    if (oldPath != null && oldPath != saved.path) {
      final oldFile = File(oldPath);
      if (await oldFile.exists()) await oldFile.delete();
    }
    return saved;
  }

  @override
  Future<void> clear() async {
    final preferences = await _preferencesProvider();
    await preferences.remove(_key);

    final profileDirectory = Directory(
      '${(await _supportDirectoryProvider()).path}/profile',
    );
    if (!await profileDirectory.exists()) return;

    await for (final entity in profileDirectory.list()) {
      if (entity is File &&
          RegExp(r'^profile_[^/\\]+$').hasMatch(entity.uri.pathSegments.last)) {
        await entity.delete();
      }
    }
  }
}
