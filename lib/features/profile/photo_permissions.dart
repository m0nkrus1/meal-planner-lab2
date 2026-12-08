import 'package:permission_handler/permission_handler.dart';

/// Access to the photo library. The real one wraps permission_handler;
/// tests pass a fake that returns any status.
abstract interface class PhotoPermissions {
  /// Asks the user if needed and returns the result.
  Future<PermissionStatus> request();

  /// Opens this app's page in the system settings. False if it could not.
  Future<bool> openSettings();
}
