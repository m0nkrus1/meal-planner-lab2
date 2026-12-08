import 'package:flutter/foundation.dart';
import 'package:meal_planner/features/profile/photo_permissions.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:permission_handler/permission_handler.dart'
    show Permission, PermissionActions, PermissionStatus;

/// [PhotoPermissions] over permission_handler.
///
/// - iOS: Permission.photos.
/// - Android: Permission.photos (READ_MEDIA_IMAGES) on 13+, Permission.storage
///   (READ_EXTERNAL_STORAGE) on 12 or lower. Both are asked; on each version
///   the other one is simply not granted, and [merge] keeps the useful one.
/// - Other platforms (macOS, desktop, web): the plugin has no permission to
///   ask there, and the system file dialog is the user's consent: granted.
class RealPhotoPermissions implements PhotoPermissions {
  const RealPhotoPermissions();

  @override
  Future<PermissionStatus> request() async {
    if (kIsWeb) return PermissionStatus.granted;
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return Permission.photos.request();
      case TargetPlatform.android:
        final results = await [Permission.photos, Permission.storage].request();
        return merge(results.values);
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return PermissionStatus.granted;
    }
  }

  @override
  Future<bool> openSettings() => ph.openAppSettings();

  /// The best of several answers: any access wins; then a plain "no" (the
  /// user can still be asked again); then "restricted"; only when every
  /// answer is a permanent "no" is the result permanentlyDenied.
  @visibleForTesting
  static PermissionStatus merge(Iterable<PermissionStatus> statuses) {
    const order = [
      PermissionStatus.granted,
      PermissionStatus.limited,
      PermissionStatus.provisional,
      PermissionStatus.denied,
      PermissionStatus.restricted,
      PermissionStatus.permanentlyDenied,
    ];
    for (final status in order) {
      if (statuses.contains(status)) return status;
    }
    return PermissionStatus.denied; // nothing was asked
  }
}
