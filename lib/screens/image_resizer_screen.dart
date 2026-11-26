import 'package:material_ui/material_ui.dart';

import '../widgets/section_page.dart';

class ImageResizerScreen extends StatelessWidget {
  const ImageResizerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SectionPage(
      eyebrow: 'Image tools',
      title: 'Image Resizer',
      description:
          'Prepare images for print, web, and everyday sharing with control '
          'over dimensions and output quality.',
      icon: Icons.aspect_ratio_rounded,
      details: [
        'Lanczos, bicubic, bilinear, and nearest-neighbour interpolation',
        'Custom dimensions, percentage scaling, and aspect-ratio control',
        'Separate downscaling from upscaling so expectations stay clear',
      ],
    );
  }
}
