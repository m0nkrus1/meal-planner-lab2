import 'package:meal_planner/features/profile/photo_permissions.dart';
import 'package:permission_handler/permission_handler.dart';

/// Answers every request with [status] and counts the calls.
class FakePhotoPermissions implements PhotoPermissions {
  FakePhotoPermissions([this.status = PermissionStatus.granted]);

  PermissionStatus status;
  int requestCount = 0;
  int openSettingsCount = 0;

  @override
  Future<PermissionStatus> request() async {
    requestCount++;
    return status;
  }

  @override
  Future<bool> openSettings() async {
    openSettingsCount++;
    return true;
  }
}
