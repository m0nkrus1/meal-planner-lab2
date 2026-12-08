/// Picks a photo and keeps a copy of it. The real one wraps image_picker;
/// tests pass a fake. (Not called ImageSource: image_picker already has an
/// enum with that name, and real_image_picker.dart needs both.)
abstract interface class PhotoPicker {
  /// The path of the saved copy, or null when the user cancelled.
  Future<String?> pickImage();
}
