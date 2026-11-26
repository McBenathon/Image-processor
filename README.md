# Local Image Studio

A cross-platform Flutter image-editing application designed for on-device
processing. The current development stage provides the responsive application
shell and navigation; image import and editing features are being added in
subsequent stages.

## Supported targets

- Windows
- macOS
- iOS

## Requirements

- Flutter stable SDK and Dart (included with Flutter)
- Windows: Visual Studio 2022 with the **Desktop development with C++** workload
- macOS and iOS: macOS with Xcode; iOS simulator/device builds require Xcode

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
