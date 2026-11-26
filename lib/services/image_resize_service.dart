import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../models/imported_image.dart';
import '../models/resized_image.dart';

const _maxPreviewDimension = 2048;
const _lanczosRadius = 3.0;

enum ResizeAlgorithm {
  lanczos('Lanczos 3', 'High-quality resampling for general-purpose images.'),
  bicubic('Bicubic', 'Smooth, detailed results with a slightly softer finish.'),
  bilinear('Bilinear', 'Fast, smooth resizing with a softer finish.'),
  nearestNeighbor(
    'Nearest neighbour',
    'Preserves crisp pixel edges, ideal for pixel art.',
  );

  const ResizeAlgorithm(this.label, this.description);

  final String label;
  final String description;
}

class ImageResizeException implements Exception {
  const ImageResizeException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ImageResizeService {
  const ImageResizeService();

  Future<ResizedImage> resize({
    required ImportedImage source,
    required int width,
    required int height,
    required ResizeAlgorithm algorithm,
  }) async {
    if (width <= 0 || height <= 0) {
      throw const ImageResizeException(
        'Width and height must be positive whole numbers.',
      );
    }

    final transferredBytes =
        TransferableTypedData.fromList([source.originalBytes]);
    final result = await Isolate.run(
      () => _resizeInIsolate(transferredBytes, width, height, algorithm),
    );
    return switch (result) {
      _ResizeSuccess(:final image) => image,
      _ResizeFailure(:final message) => throw ImageResizeException(message),
    };
  }
}

_ResizeOutcome _resizeInIsolate(
  TransferableTypedData transferredBytes,
  int width,
  int height,
  ResizeAlgorithm algorithm,
) {
  final bytes = transferredBytes.materialize().asUint8List();
  final img.Image? decoded;
  try {
    decoded = img.decodeImage(bytes, frame: 0);
  } on img.ImageException catch (error) {
    return _ResizeFailure(
      'The original image could not be decoded: ${error.message}',
    );
  }
  if (decoded == null) {
    return const _ResizeFailure(
      'The original image could not be decoded for resizing.',
    );
  }

  try {
    final orientation = decoded.exif.imageIfd.orientation;
    final oriented = orientation != null && orientation != 1
        ? img.bakeOrientation(decoded)
        : decoded;
    final source = oriented.hasPalette
        ? oriented.convert(format: img.Format.uint8, numChannels: 4)
        : oriented.bitsPerChannel < 8
            ? oriented.convert(format: img.Format.uint8)
            : oriented;
    final resized = switch (algorithm) {
      ResizeAlgorithm.lanczos =>
        _copyResizeLanczos3(source, width: width, height: height),
      ResizeAlgorithm.bicubic => img.copyResize(
          source,
          width: width,
          height: height,
          interpolation: img.Interpolation.cubic,
          linearBlend: true,
        ),
      ResizeAlgorithm.bilinear => img.copyResize(
          source,
          width: width,
          height: height,
          interpolation: img.Interpolation.linear,
          linearBlend: true,
        ),
      ResizeAlgorithm.nearestNeighbor => img.copyResize(
          source,
          width: width,
          height: height,
          interpolation: img.Interpolation.nearest,
        ),
    };

    final longestSide = math.max(resized.width, resized.height).toInt();
    final previewScale =
        math.min(1.0, _maxPreviewDimension / longestSide).toDouble();
    final previewWidth =
        math.max(1, (resized.width * previewScale).round()).toInt();
    final previewHeight =
        math.max(1, (resized.height * previewScale).round()).toInt();
    final preview = previewScale < 1
        ? img.copyResize(
            resized,
            width: previewWidth,
            height: previewHeight,
            interpolation: img.Interpolation.linear,
          )
        : resized;

    return _ResizeSuccess(
      ResizedImage(
        width: resized.width,
        height: resized.height,
        pngBytes: img.encodePng(resized),
        previewBytes: img.encodePng(preview),
      ),
    );
  } on img.ImageException catch (error) {
    return _ResizeFailure(
      'Could not resize the image: ${error.message}',
    );
  } on RangeError {
    return const _ResizeFailure(
      'The requested output dimensions are too large to process.',
    );
  } on ArgumentError {
    return const _ResizeFailure(
      'The requested output dimensions cannot be processed.',
    );
  }
}

sealed class _ResizeOutcome {
  const _ResizeOutcome();
}

class _ResizeSuccess extends _ResizeOutcome {
  const _ResizeSuccess(this.image);

  final ResizedImage image;
}

class _ResizeFailure extends _ResizeOutcome {
  const _ResizeFailure(this.message);

  final String message;
}

img.Image _copyResizeLanczos3(
  img.Image source, {
  required int width,
  required int height,
}) {
  if (width == source.width && height == source.height) {
    return source.clone();
  }

  final channelMaximum = source.maxChannelValue.toDouble();
  final horizontalWeights = _createWeights(source.width, width);
  final verticalWeights = _createWeights(source.height, height);
  final horizontalRows = <int, Float64List>{};
  final output = img.Image(
    width: width,
    height: height,
    format: source.format,
    numChannels: 4,
  );

  for (var y = 0; y < height; y++) {
    final yWeights = verticalWeights[y];
    var weightTotal = 0.0;
    final accumulated = Float64List(width * 4);
    for (final tap in yWeights) {
      final row = horizontalRows.putIfAbsent(
        tap.index,
        () => _resizeHorizontalRow(
          source,
          tap.index,
          horizontalWeights,
          width,
          channelMaximum,
        ),
      );
      weightTotal += tap.weight;
      for (var index = 0; index < accumulated.length; index++) {
        accumulated[index] += row[index] * tap.weight;
      }
    }
    if (weightTotal.abs() >= 1e-12) {
      for (var x = 0; x < width; x++) {
        final index = x * 4;
        final alphaSum = accumulated[index + 3];
        final alpha =
            (alphaSum / weightTotal).clamp(0.0, channelMaximum).toDouble();
        final red = alphaSum <= 1e-12
            ? 0.0
            : (accumulated[index] / alphaSum * channelMaximum)
                .clamp(0.0, channelMaximum)
                .toDouble();
        final green = alphaSum <= 1e-12
            ? 0.0
            : (accumulated[index + 1] / alphaSum * channelMaximum)
                .clamp(0.0, channelMaximum)
                .toDouble();
        final blue = alphaSum <= 1e-12
            ? 0.0
            : (accumulated[index + 2] / alphaSum * channelMaximum)
                .clamp(0.0, channelMaximum)
                .toDouble();
        output.setPixelRgba(x, y, red, green, blue, alpha);
      }
    }

    final nextRows = y + 1 < height
        ? verticalWeights[y + 1].map((tap) => tap.index).toSet()
        : <int>{};
    horizontalRows.removeWhere((row, _) => !nextRows.contains(row));
  }

  return output;
}

Float64List _resizeHorizontalRow(
  img.Image source,
  int sourceY,
  List<List<_ResizeTap>> weights,
  int outputWidth,
  double channelMaximum,
) {
  final result = Float64List(outputWidth * 4);
  final pixel = source.getPixel(0, sourceY);
  for (var x = 0; x < outputWidth; x++) {
    final taps = weights[x];
    var totalWeight = 0.0;
    var red = 0.0;
    var green = 0.0;
    var blue = 0.0;
    var alpha = 0.0;
    for (final tap in taps) {
      source.getPixel(tap.index, sourceY, pixel);
      final pixelAlpha = pixel.a.toDouble();
      totalWeight += tap.weight;
      red += pixel.r.toDouble() * pixelAlpha / channelMaximum * tap.weight;
      green += pixel.g.toDouble() * pixelAlpha / channelMaximum * tap.weight;
      blue += pixel.b.toDouble() * pixelAlpha / channelMaximum * tap.weight;
      alpha += pixelAlpha * tap.weight;
    }
    if (totalWeight.abs() < 1e-12) {
      source.getPixel(taps.first.index, sourceY, pixel);
      final alphaFraction = pixel.a.toDouble() / channelMaximum;
      result[x * 4] = pixel.r * alphaFraction;
      result[x * 4 + 1] = pixel.g * alphaFraction;
      result[x * 4 + 2] = pixel.b * alphaFraction;
      result[x * 4 + 3] = pixel.a.toDouble();
    } else {
      result[x * 4] = red / totalWeight;
      result[x * 4 + 1] = green / totalWeight;
      result[x * 4 + 2] = blue / totalWeight;
      result[x * 4 + 3] = alpha / totalWeight;
    }
  }
  return result;
}

List<List<_ResizeTap>> _createWeights(int sourceSize, int targetSize) {
  final scale = sourceSize / targetSize;
  final filterScale = math.max(1.0, scale);
  final support = _lanczosRadius * filterScale;
  return List.generate(targetSize, (targetIndex) {
    final center = (targetIndex + 0.5) * scale - 0.5;
    final first = math.max(0, (center - support).ceil());
    final last = math.min(sourceSize - 1, (center + support).floor());
    final taps = <_ResizeTap>[];
    for (var sourceIndex = first; sourceIndex <= last; sourceIndex++) {
      final distance = (sourceIndex - center) / filterScale;
      taps.add(_ResizeTap(sourceIndex, _lanczos(distance)));
    }
    return taps;
  });
}

double _lanczos(double distance) {
  final absoluteDistance = distance.abs();
  if (absoluteDistance < 1e-12) {
    return 1;
  }
  if (absoluteDistance >= _lanczosRadius) {
    return 0;
  }
  final angle = math.pi * distance;
  return (math.sin(angle) / angle) *
      (math.sin(angle / _lanczosRadius) / (angle / _lanczosRadius));
}

class _ResizeTap {
  const _ResizeTap(this.index, this.weight);

  final int index;
  final double weight;
}
