import 'package:material_ui/material_ui.dart';

import '../widgets/section_page.dart';

class BackgroundRemoverScreen extends StatelessWidget {
  const BackgroundRemoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SectionPage(
      eyebrow: 'Image tools',
      title: 'Background Remover',
      description:
          'Create transparent cutouts with traditional colour selection and '
          'manual refinement, entirely on your device.',
      icon: Icons.auto_fix_high_rounded,
      details: [
        'Colour sampling, tolerance controls, and local colour matching',
        'Manual foreground and background marking with undo and redo',
        'Edge refinement and transparency previews',
      ],
    );
  }
}
