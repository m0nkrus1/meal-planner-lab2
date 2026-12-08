import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/profile/profile_photo.dart';

Future<void> pumpPhoto(
  WidgetTester tester, {
  String? path,
  VoidCallback? onTap,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: ProfilePhoto(path: path, onTap: onTap),
        ),
      ),
    ),
  );
}

CircleAvatar avatar(WidgetTester tester) =>
    tester.widget<CircleAvatar>(find.byType(CircleAvatar));

void main() {
  testWidgets('no path: the person icon', (tester) async {
    await pumpPhoto(tester);

    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(avatar(tester).backgroundImage, isNull);
  });

  testWidgets('an existing file: the photo, no icon', (tester) async {
    final dir = Directory.systemTemp.createTempSync('profile_photo_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/profile.jpg')..writeAsBytesSync([1, 2, 3]);

    await pumpPhoto(tester, path: file.path);

    final image = avatar(tester).backgroundImage;
    expect(image, isA<FileImage>());
    expect((image! as FileImage).file.path, file.path);
    expect(find.byIcon(Icons.person), findsNothing);
  });

  testWidgets('a path whose file is gone: the person icon, no error', (
    tester,
  ) async {
    await pumpPhoto(tester, path: '/no/such/dir/profile.jpg');

    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(avatar(tester).backgroundImage, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('96 logical pixels by default', (tester) async {
    await pumpPhoto(tester);

    expect(tester.getSize(find.byType(ProfilePhoto)), const Size(96, 96));
  });

  testWidgets('a tap calls onTap', (tester) async {
    var taps = 0;
    await pumpPhoto(tester, onTap: () => taps++);

    await tester.tap(find.byType(ProfilePhoto));

    expect(taps, 1);
  });
}
