import 'dart:typed_data';

enum ImageFormat {
  png('PNG'),
  jpeg('JPEG'),
  webp('WebP'),
  tiff('TIFF');

  const ImageFormat(this.label);

  final String label;

  static ImageFormat? fromFileName(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    return switch (extension) {
      'png' => ImageFormat.png,
      'jpg' || 'jpeg' => ImageFormat.jpeg,
      'webp' => ImageFormat.webp,
      'tif' || 'tiff' => ImageFormat.tiff,
      _ => null,
    };
  }
}

class ImportedImage {
  const ImportedImage({
    required this.name,
    required this.format,
    required this.width,
    required this.height,
    required this.originalBytes,
    required this.previewBytes,
  });

  final String name;
  final ImageFormat format;
  final int width;
  final int height;
  final Uint8List originalBytes;
  final Uint8List previewBytes;

  int get fileSizeBytes => originalBytes.length;

  String get formattedFileSize {
    if (fileSizeBytes < 1024) {
      return '$fileSizeBytes B';
    }
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
