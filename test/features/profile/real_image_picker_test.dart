import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:meal_planner/features/profile/real_image_picker.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import '../catalogue/fake_path_provider.dart';
import 'fake_image_picker.dart';

Directory tempDir(String name) {
  final dir = Directory.systemTemp.createTempSync(name);
  addTearDown(() => dir.deleteSync(recursive: true));
  return dir;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized(); // the image cache

  late Directory documents;
  late Directory temporary;
  late File source; // where image_picker left its own copy

  setUp(() {
    documents = tempDir('docs');
    temporary = tempDir('tmp');
    source = File('${tempDir('picker').path}/image_picker_123.jpg')
      ..writeAsBytesSync([1, 2, 3, 4]);
    final previous = PathProviderPlatform.instance;
    PathProviderPlatform.instance = FakePathProvider(
      documentsPath: documents.path,
      temporaryPath: temporary.path,
    );
    addTearDown(() => PathProviderPlatform.instance = previous);
  });

  test('copies the picked file to documents/profile.jpg (R32)', () async {
    final picker = RealImagePicker(FakeImagePicker(source.path));

    final path = await picker.pickImage();

    final expected = '${documents.path}/${RealImagePicker.fileName}';
    expect(path, expected);
    expect(File(expected).readAsBytesSync(), [1, 2, 3, 4]);
    expect(temporary.listSync(), isEmpty);
  });

  test('a second photo replaces the first', () async {
    await RealImagePicker(FakeImagePicker(source.path)).pickImage();
    source.writeAsBytesSync([9, 9]);

    final path = await RealImagePicker(FakeImagePicker(source.path))
        .pickImage();

    expect(File(path!).readAsBytesSync(), [9, 9]);
    expect(documents.listSync(), hasLength(1));
  });

  test('asks the gallery, at quality 85', () async {
    final fake = FakeImagePicker(source.path);

    await RealImagePicker(fake).pickImage();

    expect(fake.lastSource, ImageSource.gallery);
    expect(fake.lastQuality, 85);
  });

  test('Cancel (null from the picker): null, nothing copied', () async {
    final path = await RealImagePicker(FakeImagePicker(null)).pickImage();

    expect(path, isNull);
    expect(documents.listSync(), isEmpty);
  });
}
