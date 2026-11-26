import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show PlatformException;

import 'models/imported_image.dart';
import 'models/resized_image.dart';
import 'services/image_import_service.dart';
import 'screens/background_remover_screen.dart';
import 'screens/home_screen.dart';
import 'screens/image_resizer_screen.dart';
import 'screens/settings_screen.dart';
import 'widgets/app_shell.dart';

class ImageStudioApp extends StatefulWidget {
  const ImageStudioApp({super.key});

  @override
  State<ImageStudioApp> createState() => _ImageStudioAppState();
}

class _ImageStudioAppState extends State<ImageStudioApp> {
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
  final _imageImportService = const ImageImportService();

  ThemeMode _themeMode = ThemeMode.dark;
  ImportedImage? _importedImage;
  ResizedImage? _resizedImage;
  bool _isImporting = false;

  void _setThemeMode(ThemeMode mode) {
    setState(() => _themeMode = mode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Local Image Studio',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _scaffoldMessengerKey,
      themeMode: _themeMode,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      home: AppShell(
        themeMode: _themeMode,
        onThemeModeChanged: _setThemeMode,
        homeScreenBuilder: (onNavigate) => HomeScreen(
          onNavigate: onNavigate,
          image: _importedImage,
          isImporting: _isImporting,
          onPickImage: _pickImage,
          onDropImage: _importDroppedImage,
          onImportError: _showImportError,
        ),
        screens: [
          ImageResizerScreen(
            image: _importedImage,
            resizedImage: _resizedImage,
            isImporting: _isImporting,
            onPickImage: _pickImage,
            onResized: _setResizedImage,
          ),
          const BackgroundRemoverScreen(),
          SettingsScreen(
            themeMode: _themeMode,
            onThemeModeChanged: _setThemeMode,
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage() async {
    await _runImport(_imageImportService.pickImage);
  }

  Future<void> _importDroppedImage(
    String fileName,
    Stream<List<int>> bytes,
  ) async {
    await _runImport(() => _imageImportService.importStream(fileName, bytes));
  }

  void _setResizedImage(ResizedImage? image) {
    setState(() => _resizedImage = image);
  }

  Future<void> _runImport(Future<ImportedImage?> Function() import) async {
    if (_isImporting) {
      return;
    }

    setState(() => _isImporting = true);
    try {
      final image = await import();
      if (image != null && mounted) {
        setState(() {
          _importedImage = image;
          _resizedImage = null;
        });
      }
    } on ImageImportException catch (error) {
      _showImportError(error.message);
    } on PlatformException catch (error) {
      _showImportError(error.message ?? 'The image picker could not open.');
    } on FileSystemException catch (error) {
      _showImportError(
          'The selected image could not be read: ${error.message}');
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }
  }

  void _showImportError(String message) {
    _scaffoldMessengerKey.currentState!.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFB7F36B),
      brightness: brightness,
    );
    final background =
        isDark ? const Color(0xFF101114) : const Color(0xFFF5F6F2);
    final surface = isDark ? const Color(0xFF181A1F) : const Color(0xFFFFFFFF);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme.copyWith(
        surface: surface,
        primary: isDark ? const Color(0xFFB7F36B) : const Color(0xFF527D22),
      ),
      scaffoldBackgroundColor: background,
      dividerColor: isDark ? const Color(0xFF292B31) : const Color(0xFFE6E8E1),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
