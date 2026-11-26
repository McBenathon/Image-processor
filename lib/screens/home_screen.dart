import 'package:desktop_drop/desktop_drop.dart';
import 'package:material_ui/material_ui.dart';

import '../models/imported_image.dart';
import '../services/image_import_service.dart';
import '../widgets/image_preview.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.onNavigate,
    required this.image,
    required this.isImporting,
    required this.onPickImage,
    required this.onDropImage,
    required this.onImportError,
    super.key,
  });

  final ValueChanged<int> onNavigate;
  final ImportedImage? image;
  final bool isImporting;
  final VoidCallback onPickImage;
  final Future<void> Function(String fileName, Stream<List<int>> bytes)
      onDropImage;
  final ValueChanged<String> onImportError;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isDragActive = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final pagePadding = constraints.maxWidth < 600 ? 20.0 : 32.0;
        return SingleChildScrollView(
          padding: EdgeInsets.all(pagePadding),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'YOUR CREATIVE WORKSPACE',
                    style: theme.textTheme.labelSmall?.copyWith(
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Good things start with an image.',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Open an image to inspect its size, format, and details.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildImageWorkspace(context),
                  const SizedBox(height: 28),
                  Text(
                    'TOOLS',
                    style: theme.textTheme.labelSmall?.copyWith(
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth < 560 ? 1 : 2;
                      return GridView.count(
                        crossAxisCount: columns,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: columns == 1 ? 2.4 : 2.15,
                        children: [
                          _ToolCard(
                            icon: Icons.aspect_ratio_rounded,
                            title: 'Image Resizer',
                            description: 'Prepare images at the size you need.',
                            onTap: () => widget.onNavigate(1),
                          ),
                          _ToolCard(
                            icon: Icons.auto_fix_high_rounded,
                            title: 'Background Remover',
                            description:
                                'Refine colour-based selections locally.',
                            onTap: () => widget.onNavigate(2),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  const _PrivacyNote(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildImageWorkspace(BuildContext context) {
    final content = widget.image == null
        ? _ImageDropPrompt(
            isImporting: widget.isImporting,
            onPickImage: widget.onPickImage,
          )
        : ImagePreview(
            image: widget.image!,
            onOpenAnother: widget.isImporting ? null : widget.onPickImage,
          );
    final platform = Theme.of(context).platform;
    final supportsDesktopDrop =
        platform == TargetPlatform.windows || platform == TargetPlatform.macOS;

    if (!supportsDesktopDrop) {
      return content;
    }

    final theme = Theme.of(context);
    return DropTarget(
      enable: !widget.isImporting,
      onDragEntered: (_) => setState(() => _isDragActive = true),
      onDragExited: (_) => setState(() => _isDragActive = false),
      onDragDone: _onDrop,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.all(_isDragActive ? 4 : 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color:
                _isDragActive ? theme.colorScheme.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: content,
      ),
    );
  }

  Future<void> _onDrop(DropDoneDetails details) async {
    if (mounted) {
      setState(() => _isDragActive = false);
    }

    for (final item in details.files) {
      if (item is DropItemFile &&
          ImageImportService.supportsFileName(item.name)) {
        await widget.onDropImage(item.name, item.openRead());
        return;
      }
    }

    widget.onImportError('Drop a PNG, JPEG, WebP, or TIFF image.');
  }
}

class _ImageDropPrompt extends StatelessWidget {
  const _ImageDropPrompt({
    required this.isImporting,
    required this.onPickImage,
  });

  final bool isImporting;
  final VoidCallback onPickImage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 230),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 38,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            isImporting ? 'Preparing your preview…' : 'Open an image to begin',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'PNG, JPEG, WebP, or TIFF · Files are read on this device',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          if (isImporting)
            const SizedBox(
              width: 180,
              child: LinearProgressIndicator(),
            )
          else
            FilledButton.icon(
              onPressed: onPickImage,
              icon: const Icon(Icons.folder_open_outlined),
              label: const Text('Choose image'),
            ),
        ],
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        leading: Icon(
          Icons.lock_outline_rounded,
          color: theme.colorScheme.primary,
        ),
        title: const Text('Private by design'),
        subtitle: const Text(
          'Images are opened and previewed locally. Your original file is '
          'kept unchanged.',
        ),
        isThreeLine: true,
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: theme.colorScheme.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
