import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/profile/real_photo_permissions.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  group('merge (Android asks photos and storage)', () {
    PermissionStatus merge(List<PermissionStatus> s) =>
        RealPhotoPermissions.merge(s);

    test('any access wins', () {
      expect(
        merge([PermissionStatus.granted, PermissionStatus.permanentlyDenied]),
        PermissionStatus.granted,
      );
      expect(
        merge([PermissionStatus.denied, PermissionStatus.limited]),
        PermissionStatus.limited,
      );
    });

    test('a plain denied beats a permanent one: the app can ask again', () {
      expect(
        merge([PermissionStatus.permanentlyDenied, PermissionStatus.denied]),
        PermissionStatus.denied,
      );
    });

    test('permanentlyDenied only when every answer is permanent', () {
      expect(
        merge([
          PermissionStatus.permanentlyDenied,
          PermissionStatus.permanentlyDenied,
        ]),
        PermissionStatus.permanentlyDenied,
      );
    });

    test('restricted beats permanentlyDenied', () {
      expect(
        merge([
          PermissionStatus.restricted,
          PermissionStatus.permanentlyDenied,
        ]),
        PermissionStatus.restricted,
      );
    });
  });

  test('macOS and desktop: granted without asking the plugin', () async {
    for (final platform in [
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      expect(
        await const RealPhotoPermissions().request(),
        PermissionStatus.granted,
        reason: '$platform',
      );
    }
    debugDefaultTargetPlatformOverride = null;
  });
}
