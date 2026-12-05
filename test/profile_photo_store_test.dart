import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bundeszone/services/profile_photo_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late LocalProfilePhotoStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    root = await Directory.systemTemp.createTemp('bundeszone-profile-');
    store = LocalProfilePhotoStore(supportDirectoryProvider: () async => root);
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  test(
    'copies the selected photo to durable app storage and reloads it',
    () async {
      final picked = File('${root.path}/picker-temporary-photo.png');
      await picked.writeAsBytes([1, 2, 3, 4, 5]);

      final saved = await store.save(XFile(picked.path));
      expect(saved.path, isNot(picked.path));
      expect(saved.path, contains('profile_'));
      expect(await saved.readAsBytes(), [1, 2, 3, 4, 5]);

      final reloaded = await store.load();
      expect(reloaded?.path, saved.path);
    },
  );

  test(
    'replacing a photo persists the new file and removes the old copy',
    () async {
      final first = File('${root.path}/first.jpg')..writeAsBytesSync([7]);
      final second = File('${root.path}/second.jpg')..writeAsBytesSync([8]);
      final oldSaved = await store.save(XFile(first.path));
      final newSaved = await store.save(XFile(second.path));

      expect(await newSaved.readAsBytes(), [8]);
      expect(await oldSaved.exists(), isFalse);
      expect((await store.load())?.path, newSaved.path);
    },
  );

  test(
    'clearing the profile removes its preference and stored photo files',
    () async {
      final picked = File('${root.path}/picked.png')..writeAsBytesSync([3, 4]);
      final saved = await store.save(XFile(picked.path));
      expect(await saved.exists(), isTrue);

      await store.clear();

      expect(await store.load(), isNull);
      expect(await saved.exists(), isFalse);
      expect(
        (await SharedPreferences.getInstance()).containsKey(
          'bundeszone.profile.photo.path',
        ),
        isFalse,
      );
    },
  );
}
