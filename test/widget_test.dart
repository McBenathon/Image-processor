import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_image_studio/app.dart';

void main() {
  testWidgets('home opens and navigation displays the resizer', (tester) async {
    await tester.pumpWidget(const ImageStudioApp());

    expect(find.text('Good things start with an image.'), findsOneWidget);

    await tester.tap(find.text('Image Resizer').first);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Lanczos, bicubic, bilinear, and nearest-neighbour interpolation',
      ),
      findsOneWidget,
    );
  });

  testWidgets('theme toggle switches to light mode', (tester) async {
    await tester.pumpWidget(const ImageStudioApp());

    await tester.tap(find.byTooltip('Toggle light and dark theme'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);
  });
}
