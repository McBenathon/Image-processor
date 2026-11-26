import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:local_image_studio/models/imported_image.dart';
import 'package:local_image_studio/services/image_resize_service.dart';

void main() {
  const service = ImageResizeService();
  final sourcePixels = img.Image(width: 3, height: 2, numChannels: 4);
  sourcePixels.setPixelRgba(0, 0, 255, 0, 0, 255);
  sourcePixels.setPixelRgba(1, 0, 0, 255, 0, 255);
  sourcePixels.setPixelRgba(2, 0, 0, 0, 255, 0);
  sourcePixels.setPixelRgba(0, 1, 255, 255, 0, 255);
  sourcePixels.setPixelRgba(1, 1, 255, 0, 255, 255);
  sourcePixels.setPixelRgba(2, 1, 0, 0, 0, 255);
  final sourceBytes = img.encodePng(sourcePixels);
  final source = ImportedImage(
    name: 'source.png',
    format: ImageFormat.png,
    width: 3,
    height: 2,
    originalBytes: sourceBytes,
    previewBytes: sourceBytes,
  );

  for (final algorithm in ResizeAlgorithm.values) {
    test('resizes with ${algorithm.label}', () async {
      final result = await service.resize(
        source: source,
        width: 7,
        height: 5,
        algorithm: algorithm,
      );
      final decoded = img.decodeImage(result.pngBytes);

      expect(result.width, 7);
      expect(result.height, 5);
      expect(decoded?.width, 7);
      expect(decoded?.height, 5);
      expect(img.decodeImage(result.previewBytes), isNotNull);
    });
  }

  test('Lanczos preserves colour at transparent edges and leaves source intact',
      () async {
    final edgePixels = img.Image(width: 2, height: 1, numChannels: 4)
      ..setPixelRgba(0, 0, 255, 0, 0, 255)
      ..setPixelRgba(1, 0, 0, 0, 255, 0);
    final edgeBytes = img.encodePng(edgePixels);
    final edgeSource = ImportedImage(
      name: 'edge.png',
      format: ImageFormat.png,
      width: 2,
      height: 1,
      originalBytes: Uint8List.fromList(edgeBytes),
      previewBytes: edgeBytes,
    );

    final result = await service.resize(
      source: edgeSource,
      width: 8,
      height: 2,
      algorithm: ResizeAlgorithm.lanczos,
    );
    final resized = img.decodeImage(result.pngBytes)!;

    for (final pixel in resized) {
      if (pixel.a > 0) {
        expect(pixel.r, greaterThan(250));
        expect(pixel.b, lessThan(5));
      }
    }
    expect(edgeSource.originalBytes, edgeBytes);
  });

  test('Lanczos interpolates low-bit-depth source images smoothly', () async {
    final monochrome = img.Image(
      width: 2,
      height: 1,
      format: img.Format.uint1,
      numChannels: 1,
    )
      ..setPixelRgba(0, 0, 0, 0, 0, 1)
      ..setPixelRgba(1, 0, 1, 1, 1, 1);
    final monochromeBytes = img.encodePng(monochrome);
    final monochromeSource = ImportedImage(
      name: 'monochrome.png',
      format: ImageFormat.png,
      width: 2,
      height: 1,
      originalBytes: monochromeBytes,
      previewBytes: monochromeBytes,
    );

    final result = await service.resize(
      source: monochromeSource,
      width: 4,
      height: 2,
      algorithm: ResizeAlgorithm.lanczos,
    );
    final resized = img.decodeImage(result.pngBytes)!;

    expect(
      resized.any((pixel) => pixel.r > 0 && pixel.r < 255),
      isTrue,
    );
  });

  test('rejects non-positive output dimensions', () async {
    await expectLater(
      service.resize(
        source: source,
        width: 0,
        height: 10,
        algorithm: ResizeAlgorithm.lanczos,
      ),
      throwsA(isA<ImageResizeException>()),
    );
  });
}
