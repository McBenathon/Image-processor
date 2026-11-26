import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_image_studio/app.dart';

void main() {
  testWidgets('home opens and navigation displays the resizer', (tester) async {
    await tester.pumpWidget(const ImageStudioApp());

    expect(find.text('Good things start with an image.'), findsOneWidget);

    await tester.tap(find.text('Image Resizer').first);
    await tester.pumpAndSettle();

    expect(find.text('Open an image to resize'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home tool card opens the background remover', (tester) async {
    await tester.pumpWidget(const ImageStudioApp());

    final toolCard = find.text('Background Remover').last;
    await tester.ensureVisible(toolCard);
    await tester.pumpAndSettle();
    await tester.tap(toolCard);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Create transparent cutouts with traditional colour selection and '
        'manual refinement, entirely on your device.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('mobile navigation adapts to a phone-sized layout',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ImageStudioApp());

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Remove BG'));
    await tester.pumpAndSettle();

    expect(find.text('Background Remover'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('theme toggle switches to light mode', (tester) async {
    await tester.pumpWidget(const ImageStudioApp());

    await tester.tap(find.byTooltip('Toggle light and dark theme'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);
  });
}
