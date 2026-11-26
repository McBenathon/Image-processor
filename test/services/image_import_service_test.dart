import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:local_image_studio/models/imported_image.dart';
import 'package:local_image_studio/services/image_import_service.dart';

void main() {
  const service = ImageImportService();
  final source = img.Image(width: 12, height: 8);
  final files = <String, Uint8List>{
    'test.png': img.encodePng(source),
    'test.jpg': img.encodeJpg(source),
    'test.webp': img.encodeWebP(source),
    'test.tiff': img.encodeTiff(source),
  };

  for (final entry in files.entries) {
    test('imports ${entry.key} and creates a preview', () async {
      final imported = await service.importBytes(entry.key, entry.value);

      expect(imported.name, entry.key);
      expect(imported.width, 12);
      expect(imported.height, 8);
      expect(imported.fileSizeBytes, entry.value.length);
      expect(imported.previewBytes, isNotEmpty);
      expect(
        img.decodeImage(imported.previewBytes),
        isNotNull,
      );
    });
  }

  test('reports the matching image format', () async {
    final imported =
        await service.importBytes('test.tiff', files['test.tiff']!);

    expect(imported.format, ImageFormat.tiff);
    expect(imported.formattedFileSize, isNotEmpty);
  });

  test('rejects unsupported extensions and invalid image data', () async {
    await expectLater(
      service.importBytes('notes.txt', Uint8List.fromList([1, 2, 3])),
      throwsA(isA<ImageImportException>()),
    );
    await expectLater(
      service.importBytes('broken.png', Uint8List.fromList([1, 2, 3])),
      throwsA(isA<ImageImportException>()),
    );
  });
}
