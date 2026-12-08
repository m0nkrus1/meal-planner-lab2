import 'dart:async';

import 'package:meal_planner/features/profile/photo_picker.dart';

/// Returns [path] (null = the user cancelled) or throws [error]. With a
/// [gate], pickImage waits until the test completes it: the picker stays
/// "open", so a test can tap twice or dispose meanwhile.
class FakePhotoPicker implements PhotoPicker {
  FakePhotoPicker({this.path, this.error, this.gate});

  final String? path;
  final Object? error;
  final Completer<void>? gate;
  int callCount = 0;

  @override
  Future<String?> pickImage() async {
    callCount++;
    final wait = gate;
    if (wait != null) await wait.future;
    final failure = error;
    if (failure != null) throw failure;
    return path;
  }
}
