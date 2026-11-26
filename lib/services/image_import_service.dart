import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;

import '../models/imported_image.dart';

const _maxPreviewDimension = 2048;

class ImageImportException implements Exception {
  const ImageImportException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ImageImportService {
  const ImageImportService();

  static const supportedExtensions = [
    'png',
    'jpg',
    'jpeg',
    'webp',
    'tif',
    'tiff',
  ];

  static bool supportsFileName(String fileName) =>
      ImageFormat.fromFileName(fileName) != null;

  Future<ImportedImage?> pickImage() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Choose an image',
      type: FileType.custom,
      allowedExtensions: supportedExtensions,
    );
    if (file == null) {
      return null;
    }
    return importStream(file.name, file.readAsByteStream());
  }

  Future<ImportedImage> importStream(
    String fileName,
    Stream<List<int>> data,
  ) async {
    if (!supportsFileName(fileName)) {
      throw const ImageImportException(
        'Choose a PNG, JPEG, WebP, or TIFF image.',
      );
    }

    final builder = BytesBuilder(copy: false);
    await for (final chunk in data) {
      builder.add(chunk);
    }
    return importBytes(fileName, builder.takeBytes());
  }

  Future<ImportedImage> importBytes(
    String fileName,
    Uint8List bytes,
  ) async {
    final format = ImageFormat.fromFileName(fileName);
    if (format == null) {
      throw const ImageImportException(
        'Choose a PNG, JPEG, WebP, or TIFF image.',
      );
    }
    if (bytes.isEmpty) {
      throw const ImageImportException('The selected file is empty.');
    }

    final transferredBytes = TransferableTypedData.fromList([bytes]);
    final decoded = await Isolate.run(
      () => _decodePreview(transferredBytes),
    );
    if (decoded == null) {
      throw const ImageImportException(
        'This file is not a valid or supported image.',
      );
    }

    return ImportedImage(
      name: fileName,
      format: format,
      width: decoded.width,
      height: decoded.height,
      originalBytes: bytes,
      previewBytes: decoded.bytes,
    );
  }
}

class _DecodedPreview {
  const _DecodedPreview({
    required this.width,
    required this.height,
    required this.bytes,
  });

  final int width;
  final int height;
  final Uint8List bytes;
}

_DecodedPreview? _decodePreview(TransferableTypedData transferredBytes) {
  final bytes = transferredBytes.materialize().asUint8List();
  try {
    final decoded = img.decodeImage(bytes, frame: 0);
    if (decoded == null) {
      return null;
    }

    final orientation = decoded.exif.imageIfd.orientation;
    final oriented = orientation != null && orientation != 1
        ? img.bakeOrientation(decoded)
        : decoded;
    final longestSide =
        oriented.width > oriented.height ? oriented.width : oriented.height;
    final scale = math.min(1.0, _maxPreviewDimension / longestSide);
    final width = math.max(1, (oriented.width * scale).round()).toInt();
    final height = math.max(1, (oriented.height * scale).round()).toInt();
    final preview = scale < 1
        ? img.copyResize(
            oriented,
            width: width,
            height: height,
            interpolation: img.Interpolation.linear,
            linearBlend: true,
          )
        : oriented;

    return _DecodedPreview(
      width: oriented.width,
      height: oriented.height,
      bytes: img.encodePng(preview),
    );
  } on img.ImageException {
    return null;
  }
}
