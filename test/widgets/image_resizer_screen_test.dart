import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:local_image_studio/models/imported_image.dart';
import 'package:local_image_studio/models/resized_image.dart';
import 'package:local_image_studio/screens/image_resizer_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final bytes = img.encodePng(img.Image(width: 4, height: 2));
  final image = ImportedImage(
    name: 'small.png',
    format: ImageFormat.png,
    width: 4,
    height: 2,
    originalBytes: bytes,
    previewBytes: bytes,
  );

  testWidgets('resizes from original dimensions with an upscaling warning',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    ResizedImage? result;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: ImageResizerScreen(
              image: image,
              resizedImage: result,
              isImporting: false,
              onPickImage: () {},
              onResized: (value) => setState(() => result = value),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Original: 4 × 2 px'), findsOneWidget);
    expect(find.text('Lanczos 3'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '2');
    await tester.pump();
    expect(
      find.textContaining('Downscaling reduces pixel dimensions'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).first, '8');
    await tester.pump();

    expect(
        tester.widget<TextField>(find.byType(TextField).last).controller?.text,
        '4');
    expect(
      find.textContaining('interpolation cannot recover genuine image detail'),
      findsOneWidget,
    );

    await tester.tap(find.text('Resize from original'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    expect(result?.width, 8);
    expect(result?.height, 4);
    expect(find.text('8 × 4 px'), findsOneWidget);
  });

  testWidgets('percentage and dimension presets keep the source ratio',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ImageResizerScreen(
            image: image,
            resizedImage: null,
            isImporting: false,
            onPickImage: () {},
            onResized: (_) {},
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('resize-scale-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('200%').last);
    await tester.pump();

    expect(
        tester.widget<TextField>(find.byType(TextField).first).controller?.text,
        '8');
    expect(
        tester.widget<TextField>(find.byType(TextField).last).controller?.text,
        '4');

    await tester.tap(find.byKey(const ValueKey('resize-preset-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('HD 1280 × 720').last);
    await tester.pump();

    expect(
        tester.widget<TextField>(find.byType(TextField).first).controller?.text,
        '1280');
    expect(
        tester.widget<TextField>(find.byType(TextField).last).controller?.text,
        '640');
  });

  testWidgets('offers image selection before a source is loaded',
      (tester) async {
    var pickerCalled = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ImageResizerScreen(
            image: null,
            resizedImage: null,
            isImporting: false,
            onPickImage: () => pickerCalled = true,
            onResized: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Open an image to resize'), findsOneWidget);
    await tester.tap(find.text('Choose image'));
    expect(pickerCalled, isTrue);
  });

  testWidgets('fits the resizing controls on a phone-sized viewport',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ImageResizerScreen(
            image: image,
            resizedImage: null,
            isImporting: false,
            onPickImage: () {},
            onResized: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Resize dimensions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
