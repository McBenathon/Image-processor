# Local Image Studio

A cross-platform Flutter image-editing application designed for on-device
processing. The app currently provides responsive navigation, local image
import, zoomable previews, and a high-quality image resizing workflow.

## Supported targets

- Windows
- macOS
- iOS

## Requirements

- Flutter stable SDK and Dart (included with Flutter)
- Windows: Visual Studio 2022 with the **Desktop development with C++** workload
- Windows: Developer Mode for Flutter plugin symlinks
- macOS and iOS: macOS with Xcode; iOS simulator/device builds require Xcode
- iOS deployment target: 15.0

## Image import

PNG, JPEG, WebP, and TIFF images can be opened from the system file picker.
Windows and macOS also accept files dropped onto the Home screen. Image
dimensions and preview data are decoded locally; preview generation runs in a
background isolate and leaves the original file data unchanged.

## Image resizing

Resize using Lanczos 3 (default), bicubic, bilinear, or nearest-neighbour
interpolation. Set custom dimensions, keep the original aspect ratio, choose
percentage scaling or a dimension preset, and compare the result with the
original. Processing runs locally from the unchanged source image in a
background isolate. Resized working data is held as PNG to retain transparency
without introducing lossy compression. Upscaling is identified clearly and is
not represented as recovering genuine image detail.

## Run and validate

```shell
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

Build and run macOS or iOS targets from a Mac with Xcode configured:

```shell
flutter run -d macos
flutter run -d ios
```
