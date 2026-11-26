import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:local_image_studio/models/imported_image.dart';
import 'package:local_image_studio/widgets/image_preview.dart';

void main() {
  testWidgets('shows image metadata and supports zoom reset', (tester) async {
    final bytes = img.encodePng(img.Image(width: 2, height: 3));
    final image = ImportedImage(
      name: 'portrait.png',
      format: ImageFormat.png,
      width: 2,
      height: 3,
      originalBytes: bytes,
      previewBytes: bytes,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ImagePreview(image: image, onOpenAnother: () {}),
          ),
        ),
      ),
    );

    expect(find.text('2 × 3 px'), findsOneWidget);
    expect(find.text('PNG'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);

    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();
    expect(find.text('125%'), findsOneWidget);

    await tester.tap(find.byTooltip('Reset zoom'));
    await tester.pump();
    expect(find.text('100%'), findsOneWidget);
  });
}
