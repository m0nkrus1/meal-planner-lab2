import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/profile/profile_notifier.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../settings/fake_settings.dart';
import 'fake_photo_permissions.dart';
import 'fake_photo_picker.dart';

const picked = '/docs/profile.jpg';

Future<(ProfileNotifier, SettingsNotifier)> build({
  FakePhotoPicker? picker,
  FakePhotoPermissions? permissions,
  Map<String, Object> stored = const {},
}) async {
  final settings = await fakeSettings(stored);
  final notifier = ProfileNotifier(
    settings,
    picker ?? FakePhotoPicker(path: picked),
    permissions ?? FakePhotoPermissions(),
  );
  addTearDown(notifier.dispose);
  return (notifier, settings);
}

void main() {
  group('granted', () {
    test(
      'a picked photo: the path is saved in SharedPreferences (R32)',
      () async {
        final (notifier, settings) = await build();

        await notifier.pickPhoto();

        expect(notifier.photoPath, picked);
        expect(settings.photoPath, picked);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(SettingsNotifier.photoPathKey), picked);
        expect(notifier.error, isNull);
      },
    );

    test(
      'Cancel in the picker (null): nothing changes, no error (R31)',
      () async {
        final (notifier, _) = await build(
          picker: FakePhotoPicker(), // returns null
          stored: {'photo_path': '/docs/old.jpg'},
        );

        await notifier.pickPhoto();

        expect(notifier.photoPath, '/docs/old.jpg');
        expect(notifier.error, isNull);
        expect(notifier.needsSettings, isFalse);
      },
    );

    for (final status in [
      PermissionStatus.limited,
      PermissionStatus.provisional,
    ]) {
      test('$status works like granted', () async {
        final (notifier, _) = await build(
          permissions: FakePhotoPermissions(status),
        );

        await notifier.pickPhoto();

        expect(notifier.photoPath, picked);
        expect(notifier.error, isNull);
      });
    }
  });

  group('not granted: an error, the picker is not opened (R31)', () {
    for (final (status, message) in [
      (PermissionStatus.denied, 'Разрешите доступ к фото в настройках'),
      (
        PermissionStatus.permanentlyDenied,
        'Доступ заблокирован. Откройте настройки.',
      ),
      (PermissionStatus.restricted, 'Недоступно на этом устройстве'),
    ]) {
      test('$status', () async {
        final picker = FakePhotoPicker(path: picked);
        final (notifier, _) = await build(
          picker: picker,
          permissions: FakePhotoPermissions(status),
          stored: {'photo_path': '/docs/old.jpg'},
        );

        await notifier.pickPhoto();

        expect(notifier.error, message);
        expect(notifier.photoPath, '/docs/old.jpg');
        expect(picker.callCount, 0);
        expect(notifier.isPicking, isFalse);
      });
    }

    test('only permanentlyDenied needs the system settings', () async {
      final permissions = FakePhotoPermissions(PermissionStatus.denied);
      final (notifier, _) = await build(permissions: permissions);

      await notifier.pickPhoto();
      expect(notifier.needsSettings, isFalse);

      permissions.status = PermissionStatus.permanentlyDenied;
      await notifier.pickPhoto();
      expect(notifier.needsSettings, isTrue);

      permissions.status = PermissionStatus.granted;
      await notifier.pickPhoto();
      expect(notifier.needsSettings, isFalse);
      expect(notifier.error, isNull, reason: 'a new attempt clears the error');
    });
  });

  group('picker failures', () {
    test(
      'a PlatformException from the picker is an error, not a crash',
      () async {
        final (notifier, _) = await build(
          picker: FakePhotoPicker(
            error: PlatformException(code: 'photo_access_denied'),
          ),
        );

        await notifier.pickPhoto();

        expect(notifier.error, 'Не удалось открыть галерею');
        expect(notifier.photoPath, isNull);
        expect(notifier.isPicking, isFalse);
      },
    );

    test('a copy that fails is an error', () async {
      final (notifier, _) = await build(
        picker: FakePhotoPicker(error: const FileSystemException('full')),
      );

      await notifier.pickPhoto();

      expect(notifier.error, 'Не удалось сохранить фото');
    });
  });

  group('in flight (R26)', () {
    test('isPicking is true while the picker is open', () async {
      final gate = Completer<void>();
      final (notifier, _) = await build(picker: FakePhotoPicker(gate: gate));

      final pending = notifier.pickPhoto();
      expect(notifier.isPicking, isTrue);

      gate.complete();
      await pending;
      expect(notifier.isPicking, isFalse);
    });

    test('a double tap opens the picker once', () async {
      final gate = Completer<void>();
      final picker = FakePhotoPicker(path: picked, gate: gate);
      final permissions = FakePhotoPermissions();
      final (notifier, _) = await build(
        picker: picker,
        permissions: permissions,
      );

      final first = notifier.pickPhoto();
      final second = notifier.pickPhoto();
      await pumpEventQueue();
      gate.complete();
      await Future.wait([first, second]);

      expect(picker.callCount, 1);
      expect(permissions.requestCount, 1);
    });
  });

  test('a picker that returns after dispose does not notify (R12)', () async {
    final gate = Completer<void>();
    final settings = await fakeSettings();
    final notifier = ProfileNotifier(
      settings,
      FakePhotoPicker(path: picked, gate: gate),
      FakePhotoPermissions(),
    );
    var notifications = 0;
    notifier.addListener(() => notifications++);

    final pending = notifier.pickPhoto();
    expect(notifications, 1); // isPicking
    notifier.dispose();
    gate.complete();
    await pending; // without the _disposed flag this throws in debug

    expect(notifications, 1);
  });

  test('clearPhoto removes the path from SharedPreferences', () async {
    final (notifier, _) = await build(stored: {'photo_path': picked});
    var notifications = 0;
    notifier.addListener(() => notifications++);

    notifier.clearPhoto();

    expect(notifier.photoPath, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(SettingsNotifier.photoPathKey), isFalse);
    expect(notifications, 1);
  });

  test('openAppSettings asks the permissions to open the settings', () async {
    final permissions = FakePhotoPermissions();
    final (notifier, _) = await build(permissions: permissions);

    await notifier.openAppSettings();

    expect(permissions.openSettingsCount, 1);
  });
}
