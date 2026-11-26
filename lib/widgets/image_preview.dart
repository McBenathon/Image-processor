import 'package:material_ui/material_ui.dart';

import '../models/imported_image.dart';

class ImagePreview extends StatefulWidget {
  const ImagePreview({
    required this.image,
    required this.onOpenAnother,
    super.key,
  });

  final ImportedImage image;
  final VoidCallback? onOpenAnother;

  @override
  State<ImagePreview> createState() => _ImagePreviewState();
}

class _ImagePreviewState extends State<ImagePreview> {
  final TransformationController _transformationController =
      TransformationController();
  double _zoom = 1;

  @override
  void didUpdateWidget(covariant ImagePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image) {
      _resetZoom();
    }
  }

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.image.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Open another image',
                  onPressed: widget.onOpenAnother,
                  icon: const Icon(Icons.folder_open_outlined),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final previewHeight =
                    constraints.maxWidth < 500 ? 250.0 : 360.0;
                return ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: ColoredBox(
                    color: theme.brightness == Brightness.dark
                        ? const Color(0xFF0B0C0E)
                        : const Color(0xFFE9EBE6),
                    child: SizedBox(
                      height: previewHeight,
                      child: LayoutBuilder(
                        builder: (context, previewConstraints) {
                          return InteractiveViewer(
                            transformationController: _transformationController,
                            minScale: 0.5,
                            maxScale: 4,
                            alignment: Alignment.center,
                            child: Image.memory(
                              widget.image.previewBytes,
                              width: previewConstraints.maxWidth,
                              height: previewConstraints.maxHeight,
                              fit: BoxFit.contain,
                              gaplessPlayback: true,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Zoom out',
                  onPressed: _zoom <= 0.5 ? null : () => _changeZoom(0.8),
                  icon: const Icon(Icons.remove_rounded),
                ),
                SizedBox(
                  width: 52,
                  child: Text(
                    '${(_zoom * 100).round()}%',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Zoom in',
                  onPressed: _zoom >= 4 ? null : () => _changeZoom(1.25),
                  icon: const Icon(Icons.add_rounded),
                ),
                IconButton(
                  tooltip: 'Reset zoom',
                  onPressed: _zoom == 1 ? null : _resetZoom,
                  icon: const Icon(Icons.fit_screen_rounded),
                ),
              ],
            ),
            const Divider(height: 16),
            Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                _ImageMetadata(
                  label: 'Dimensions',
                  value: '${widget.image.width} × ${widget.image.height} px',
                ),
                _ImageMetadata(
                  label: 'File size',
                  value: widget.image.formattedFileSize,
                ),
                _ImageMetadata(
                  label: 'Format',
                  value: widget.image.format.label,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _changeZoom(double factor) {
    final currentScale = _transformationController.value.getMaxScaleOnAxis();
    final nextScale = (currentScale * factor).clamp(0.5, 4.0).toDouble();
    final nextTransform = _transformationController.value.clone()
      ..scaleByDouble(nextScale / currentScale, nextScale / currentScale, 1, 1);
    _transformationController.value = nextTransform;
    setState(() => _zoom = nextScale);
  }

  void _resetZoom() {
    _transformationController.value = _transformationController.value.clone()
      ..setIdentity();
    setState(() => _zoom = 1);
  }
}

class _ImageMetadata extends StatelessWidget {
  const _ImageMetadata({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            letterSpacing: 1,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
