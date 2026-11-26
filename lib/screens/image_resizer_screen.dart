import 'dart:typed_data';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/imported_image.dart';
import '../models/resized_image.dart';
import '../services/image_resize_service.dart';

const _dimensionPresets = [
  _DimensionPreset('HD 1280 × 720', 1280, 720),
  _DimensionPreset('Full HD 1920 × 1080', 1920, 1080),
  _DimensionPreset('Square 1080 × 1080', 1080, 1080),
  _DimensionPreset('Portrait 1080 × 1350', 1080, 1350),
];

const _scalePercentages = [25, 50, 75, 100, 125, 150, 200];

class ImageResizerScreen extends StatefulWidget {
  const ImageResizerScreen({
    required this.image,
    required this.resizedImage,
    required this.isImporting,
    required this.onPickImage,
    required this.onResized,
    super.key,
  });

  final ImportedImage? image;
  final ResizedImage? resizedImage;
  final bool isImporting;
  final VoidCallback onPickImage;
  final ValueChanged<ResizedImage?> onResized;

  @override
  State<ImageResizerScreen> createState() => _ImageResizerScreenState();
}

class _ImageResizerScreenState extends State<ImageResizerScreen> {
  final _widthController = TextEditingController();
  final _heightController = TextEditingController();
  final _resizeService = const ImageResizeService();

  bool _maintainAspectRatio = true;
  bool _isResizing = false;
  ResizeAlgorithm _algorithm = ResizeAlgorithm.lanczos;
  int? _scalePercentage = 100;
  _DimensionPreset? _selectedPreset;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _syncDimensions(widget.image);
  }

  @override
  void didUpdateWidget(covariant ImageResizerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image) {
      _syncDimensions(widget.image);
      _scalePercentage = 100;
      _selectedPreset = null;
      _errorMessage = null;
    }
  }

  @override
  void dispose() {
    _widthController.dispose();
    _heightController.dispose();
    super.dispose();
  }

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
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'IMAGE TOOLS',
                    style: theme.textTheme.labelSmall?.copyWith(
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Image Resizer',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Resize from the original image with high-quality local '
                    'interpolation. Your source file remains unchanged.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      height: 1.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (widget.image == null)
                    _NoImageCard(
                      isImporting: widget.isImporting,
                      onPickImage: widget.onPickImage,
                    )
                  else ...[
                    _buildControls(context, widget.image!),
                    const SizedBox(height: 20),
                    _buildComparison(context, widget.image!),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildControls(BuildContext context, ImportedImage image) {
    final theme = Theme.of(context);
    final targetWidth = int.tryParse(_widthController.text);
    final targetHeight = int.tryParse(_heightController.text);
    final dimensionsAreValid = targetWidth != null &&
        targetWidth > 0 &&
        targetHeight != null &&
        targetHeight > 0;
    final isUnchanged = dimensionsAreValid &&
        targetWidth == image.width &&
        targetHeight == image.height;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resize dimensions',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Original: ${image.width} × ${image.height} px',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final fieldWidth = constraints.maxWidth < 350
                    ? constraints.maxWidth
                    : (constraints.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: fieldWidth,
                      child: _dimensionField(
                        label: 'Width (px)',
                        controller: _widthController,
                        onChanged: _onWidthChanged,
                      ),
                    ),
                    SizedBox(
                      width: fieldWidth,
                      child: _dimensionField(
                        label: 'Height (px)',
                        controller: _heightController,
                        onChanged: _onHeightChanged,
                      ),
                    ),
                  ],
                );
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Maintain aspect ratio'),
              subtitle:
                  const Text('Keep the original proportions while editing'),
              value: _maintainAspectRatio,
              onChanged: _isResizing ? null : _setAspectRatioLock,
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                final choiceWidth = constraints.maxWidth < 400
                    ? constraints.maxWidth
                    : (constraints.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: choiceWidth,
                      child: _scaleDropdown(),
                    ),
                    SizedBox(
                      width: choiceWidth,
                      child: _presetDropdown(image),
                    ),
                    SizedBox(
                      width: choiceWidth,
                      child: _algorithmDropdown(),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            _ResizeStatus(
              message: _sizeMessage(image, targetWidth, targetHeight),
              isUpscaling: _isUpscaling(image, targetWidth, targetHeight),
            ),
            if (!dimensionsAreValid) ...[
              const SizedBox(height: 8),
              Text(
                'Enter positive whole-number dimensions to continue.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed:
                        dimensionsAreValid && !isUnchanged && !_isResizing
                            ? _resize
                            : null,
                    icon: _isResizing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.aspect_ratio_rounded),
                    label: Text(
                        _isResizing ? 'Resizing…' : 'Resize from original'),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  tooltip: 'Open another image',
                  onPressed: _isResizing || widget.isImporting
                      ? null
                      : widget.onPickImage,
                  icon: const Icon(Icons.folder_open_outlined),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dimensionField({
    required String label,
    required TextEditingController controller,
    required ValueChanged<String> onChanged,
  }) {
    return TextField(
      controller: controller,
      enabled: !_isResizing,
      keyboardType: TextInputType.number,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        suffixText: 'px',
      ),
    );
  }

  Widget _scaleDropdown() {
    return InputDecorator(
      decoration: const InputDecoration(labelText: 'Scale from original'),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          key: const ValueKey('resize-scale-dropdown'),
          isExpanded: true,
          value: _scalePercentage,
          hint: const Text('Custom'),
          items: [
            for (final percentage in _scalePercentages)
              DropdownMenuItem(
                value: percentage,
                child: Text('$percentage%'),
              ),
          ],
          onChanged: _isResizing
              ? null
              : (percentage) {
                  if (percentage != null) {
                    _applyPercentage(percentage);
                  }
                },
        ),
      ),
    );
  }

  Widget _presetDropdown(ImportedImage image) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: 'Dimension preset',
        helperText: _maintainAspectRatio
            ? 'Fits inside these bounds'
            : 'Uses exact dimensions',
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<_DimensionPreset>(
          key: const ValueKey('resize-preset-dropdown'),
          isExpanded: true,
          value: _selectedPreset,
          hint: const Text('Custom'),
          items: [
            for (final preset in _dimensionPresets)
              DropdownMenuItem(
                value: preset,
                child: Text(preset.label),
              ),
          ],
          onChanged: _isResizing
              ? null
              : (preset) {
                  if (preset != null) {
                    _applyPreset(image, preset);
                  }
                },
        ),
      ),
    );
  }

  Widget _algorithmDropdown() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InputDecorator(
          decoration: const InputDecoration(labelText: 'Interpolation'),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<ResizeAlgorithm>(
              key: const ValueKey('resize-algorithm-dropdown'),
              isExpanded: true,
              value: _algorithm,
              items: [
                for (final algorithm in ResizeAlgorithm.values)
                  DropdownMenuItem(
                    value: algorithm,
                    child: Text(algorithm.label),
                  ),
              ],
              onChanged: _isResizing
                  ? null
                  : (algorithm) {
                      if (algorithm != null) {
                        setState(() {
                          _algorithm = algorithm;
                          _errorMessage = null;
                        });
                        _invalidateOutput();
                      }
                    },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 12, top: 5, right: 12),
          child: Text(
            _algorithm.description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildComparison(BuildContext context, ImportedImage image) {
    final result = widget.resizedImage;
    return LayoutBuilder(
      builder: (context, constraints) {
        final originalPanel = _PreviewPanel(
          title: 'Original',
          dimensions: '${image.width} × ${image.height} px',
          bytes: image.previewBytes,
        );
        final resizedPanel = _PreviewPanel(
          title: 'Resized',
          dimensions: result == null
              ? 'Preview will appear here'
              : '${result.width} × ${result.height} px',
          bytes: result?.previewBytes,
        );

        if (constraints.maxWidth < 720) {
          return Column(
            children: [
              originalPanel,
              const SizedBox(height: 14),
              resizedPanel,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: originalPanel),
            const SizedBox(width: 16),
            Expanded(child: resizedPanel),
          ],
        );
      },
    );
  }

  void _syncDimensions(ImportedImage? image) {
    _widthController.text = image?.width.toString() ?? '';
    _heightController.text = image?.height.toString() ?? '';
  }

  void _onWidthChanged(String value) {
    final image = widget.image;
    setState(() {
      _scalePercentage = null;
      _selectedPreset = null;
      _errorMessage = null;
      final width = int.tryParse(value);
      if (_maintainAspectRatio && image != null && width != null && width > 0) {
        _heightController.text = math
            .max(1, (width * image.height / image.width).round())
            .toString();
      }
    });
    _invalidateOutput();
  }

  void _onHeightChanged(String value) {
    final image = widget.image;
    setState(() {
      _scalePercentage = null;
      _selectedPreset = null;
      _errorMessage = null;
      final height = int.tryParse(value);
      if (_maintainAspectRatio &&
          image != null &&
          height != null &&
          height > 0) {
        _widthController.text = math
            .max(1, (height * image.width / image.height).round())
            .toString();
      }
    });
    _invalidateOutput();
  }

  void _setAspectRatioLock(bool value) {
    setState(() {
      _maintainAspectRatio = value;
      _scalePercentage = null;
      _selectedPreset = null;
      _errorMessage = null;
    });
    if (value) {
      _onWidthChanged(_widthController.text);
    } else {
      _invalidateOutput();
    }
  }

  void _applyPercentage(int percentage) {
    final image = widget.image;
    if (image == null) {
      return;
    }
    setState(() {
      _maintainAspectRatio = true;
      _scalePercentage = percentage;
      _selectedPreset = null;
      _errorMessage = null;
      _widthController.text =
          math.max(1, (image.width * percentage / 100).round()).toString();
      _heightController.text =
          math.max(1, (image.height * percentage / 100).round()).toString();
    });
    _invalidateOutput();
  }

  void _applyPreset(ImportedImage image, _DimensionPreset preset) {
    var width = preset.width;
    var height = preset.height;
    if (_maintainAspectRatio) {
      final scale = math.min(
        preset.width / image.width,
        preset.height / image.height,
      );
      width = math.max(1, (image.width * scale).round());
      height = math.max(1, (image.height * scale).round());
    }
    setState(() {
      _scalePercentage = null;
      _selectedPreset = preset;
      _errorMessage = null;
      _widthController.text = width.toString();
      _heightController.text = height.toString();
    });
    _invalidateOutput();
  }

  Future<void> _resize() async {
    final image = widget.image;
    final width = int.tryParse(_widthController.text);
    final height = int.tryParse(_heightController.text);
    if (image == null || width == null || height == null) {
      return;
    }

    setState(() {
      _isResizing = true;
      _errorMessage = null;
    });
    try {
      final result = await _resizeService.resize(
        source: image,
        width: width,
        height: height,
        algorithm: _algorithm,
      );
      if (mounted && identical(widget.image, image)) {
        widget.onResized(result);
      }
    } on ImageResizeException catch (error) {
      if (mounted && identical(widget.image, image)) {
        setState(() => _errorMessage = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isResizing = false);
      }
    }
  }

  void _invalidateOutput() {
    if (widget.resizedImage != null) {
      widget.onResized(null);
    }
  }

  String _sizeMessage(ImportedImage image, int? width, int? height) {
    if (width == null || height == null || width <= 0 || height <= 0) {
      return 'Choose positive output dimensions.';
    }
    if (width == image.width && height == image.height) {
      return 'These are the original dimensions; no resize is needed.';
    }
    if (width > image.width || height > image.height) {
      return 'Upscaling enlarges pixels; interpolation cannot recover '
          'genuine image detail.';
    }
    return 'Downscaling reduces pixel dimensions. Starting with a detailed '
        'source gives the best result.';
  }

  bool _isUpscaling(ImportedImage image, int? width, int? height) =>
      (width != null && width > image.width) ||
      (height != null && height > image.height);
}

class _NoImageCard extends StatelessWidget {
  const _NoImageCard({
    required this.isImporting,
    required this.onPickImage,
  });

  final bool isImporting;
  final VoidCallback onPickImage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Icon(
              Icons.add_photo_alternate_outlined,
              size: 38,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              isImporting ? 'Opening image…' : 'Open an image to resize',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Your image will be processed locally, and the original will '
              'remain unchanged.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            if (isImporting)
              const CircularProgressIndicator()
            else
              FilledButton.icon(
                onPressed: onPickImage,
                icon: const Icon(Icons.folder_open_outlined),
                label: const Text('Choose image'),
              ),
          ],
        ),
      ),
    );
  }
}

class _ResizeStatus extends StatelessWidget {
  const _ResizeStatus({
    required this.message,
    required this.isUpscaling,
  });

  final String message;
  final bool isUpscaling;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isUpscaling
            ? theme.colorScheme.tertiaryContainer
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isUpscaling ? Icons.info_outline_rounded : Icons.tune_rounded,
            size: 18,
            color: isUpscaling
                ? theme.colorScheme.onTertiaryContainer
                : theme.colorScheme.primary,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: isUpscaling
                    ? theme.colorScheme.onTertiaryContainer
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewPanel extends StatelessWidget {
  const _PreviewPanel({
    required this.title,
    required this.dimensions,
    required this.bytes,
  });

  final String title;
  final String dimensions;
  final Uint8List? bytes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              dimensions,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return ColoredBox(
                    color: theme.brightness == Brightness.dark
                        ? const Color(0xFF0B0C0E)
                        : const Color(0xFFE9EBE6),
                    child: SizedBox(
                      height: 240,
                      width: double.infinity,
                      child: bytes == null
                          ? Center(
                              child: Text(
                                'Resize from the original to create a preview.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            )
                          : InteractiveViewer(
                              minScale: 0.75,
                              maxScale: 4,
                              child: Image.memory(
                                bytes!,
                                width: constraints.maxWidth,
                                height: 240,
                                fit: BoxFit.contain,
                                gaplessPlayback: true,
                              ),
                            ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DimensionPreset {
  const _DimensionPreset(this.label, this.width, this.height);

  final String label;
  final int width;
  final int height;
}
