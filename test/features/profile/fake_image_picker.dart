import 'package:image_picker/image_picker.dart';

/// image_picker without a device: returns [path] as the picked file (null =
/// cancelled) and records what it was asked for.
class FakeImagePicker extends ImagePicker {
  FakeImagePicker(this.path);

  final String? path;
  ImageSource? lastSource;
  int? lastQuality;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    lastSource = source;
    lastQuality = imageQuality;
    final picked = path;
    return picked == null ? null : XFile(picked);
  }
}
