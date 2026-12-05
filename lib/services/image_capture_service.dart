import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

enum CameraPermissionResult { granted, denied, permanentlyDenied, restricted }

abstract interface class ImageCaptureService {
  Future<CameraPermissionResult> requestCameraPermission();
  Future<XFile?> takePhoto();
  Future<XFile?> pickFromGallery();
  Future<XFile?> retrieveLostImage();
  Future<bool> openApplicationSettings();
}

class DeviceImageCaptureService implements ImageCaptureService {
  DeviceImageCaptureService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<CameraPermissionResult> requestCameraPermission() async {
    final status = await Permission.camera.request();
    if (status.isGranted || status.isLimited) {
      return CameraPermissionResult.granted;
    }
    if (status.isPermanentlyDenied) {
      return CameraPermissionResult.permanentlyDenied;
    }
    if (status.isRestricted) return CameraPermissionResult.restricted;
    return CameraPermissionResult.denied;
  }

  @override
  Future<XFile?> takePhoto() =>
      _picker.pickImage(source: ImageSource.camera, imageQuality: 90);

  @override
  Future<XFile?> pickFromGallery() =>
      _picker.pickImage(source: ImageSource.gallery, imageQuality: 90);

  @override
  Future<XFile?> retrieveLostImage() async {
    final response = await _picker.retrieveLostData();
    final files = response.files;
    return files == null || files.isEmpty ? null : files.first;
  }

  @override
  Future<bool> openApplicationSettings() => openAppSettings();
}
