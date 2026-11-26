import 'dart:typed_data';

class ResizedImage {
  const ResizedImage({
    required this.width,
    required this.height,
    required this.pngBytes,
    required this.previewBytes,
  });

  final int width;
  final int height;
  final Uint8List pngBytes;
  final Uint8List previewBytes;
}
