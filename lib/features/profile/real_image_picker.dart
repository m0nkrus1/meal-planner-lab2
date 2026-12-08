import 'dart:io';

import 'package:flutter/painting.dart' show FileImage;
import 'package:image_picker/image_picker.dart';
import 'package:meal_planner/features/profile/photo_picker.dart';
import 'package:path_provider/path_provider.dart';

/// [PhotoPicker] over image_picker. The picked file is copied to
/// documents/profile.jpg (R32): the picker's own copy sits in a temporary or
/// cache directory that the OS may empty at any time.
class RealImagePicker implements PhotoPicker {
  RealImagePicker(this._picker);

  static const fileName = 'profile.jpg';

  final ImagePicker _picker;

  @override
  Future<String?> pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return null; // the user cancelled
    final dir = await getApplicationDocumentsDirectory();
    final target = '${dir.path}${Platform.pathSeparator}$fileName';
    await File(picked.path).copy(target);
    // The path is always the same, so drop the old picture from the image
    // cache, or the avatar would keep showing it.
    await FileImage(File(target)).evict();
    return target;
  }
}
