import 'dart:io' show FileSystemException;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:meal_planner/features/profile/photo_permissions.dart';
import 'package:meal_planner/features/profile/photo_picker.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:permission_handler/permission_handler.dart';

/// The profile photo flow (R31): permission, picker, saved path (R32).
///
/// R17: no BuildContext, SnackBar or Navigator. The screen reads [error] and
/// [needsSettings] after [pickPhoto] and decides what to show.
class ProfileNotifier extends ChangeNotifier {
  ProfileNotifier(this._settings, this._imagePicker, this._permissions);

  final SettingsNotifier _settings;
  final PhotoPicker _imagePicker;
  final PhotoPermissions _permissions;

  bool _picking = false;
  String? _error;
  PermissionStatus? _lastStatus;
  bool _disposed = false;

  /// R32: the path lives in SharedPreferences, through SettingsNotifier.
  String? get photoPath => _settings.photoPath;

  /// R26: true while the permission dialog or the picker is open.
  bool get isPicking => _picking;

  /// A message for the user after the last [pickPhoto], or null.
  String? get error => _error;

  /// The user blocked access for good: only the system settings can undo it.
  bool get needsSettings => _lastStatus == PermissionStatus.permanentlyDenied;

  Future<void> pickPhoto() async {
    if (_picking) return; // R26: a second tap while the first one runs
    _picking = true;
    _error = null;
    _lastStatus = null;
    _notify();
    try {
      final status = await _permissions.request();
      _lastStatus = status;
      // R31: every status, no default, so a new one will not compile.
      switch (status) {
        case PermissionStatus.granted:
        case PermissionStatus.limited: // iOS 14+: the photos the user chose
        case PermissionStatus.provisional:
          final path = await _imagePicker.pickImage();
          // null: the user closed the picker. Nothing to do, not an error.
          if (path != null) _settings.setPhotoPath(path);
        case PermissionStatus.denied:
          _error = 'Разрешите доступ к фото в настройках';
        case PermissionStatus.permanentlyDenied:
          _error = 'Доступ заблокирован. Откройте настройки.';
        case PermissionStatus.restricted:
          _error = 'Недоступно на этом устройстве';
      }
    } on PlatformException {
      _error = 'Не удалось открыть галерею';
    } on FileSystemException {
      _error = 'Не удалось сохранить фото';
    } finally {
      _picking = false;
      _notify();
    }
  }

  void clearPhoto() {
    _settings.setPhotoPath(null);
    _error = null;
    _notify();
  }

  Future<void> openAppSettings() => _permissions.openSettings();

  /// R12: a picker that returns after dispose must not notify.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
