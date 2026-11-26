import 'package:material_ui/material_ui.dart';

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
  ThemeMode _themeMode = ThemeMode.dark;

  void _setThemeMode(ThemeMode mode) {
    setState(() => _themeMode = mode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Local Image Studio',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      home: AppShell(
        themeMode: _themeMode,
        onThemeModeChanged: _setThemeMode,
        screens: [
          const HomeScreen(),
          const ImageResizerScreen(),
          const BackgroundRemoverScreen(),
          SettingsScreen(
            themeMode: _themeMode,
            onThemeModeChanged: _setThemeMode,
          ),
        ],
      ),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFB7F36B),
      brightness: brightness,
    );
    final background = isDark
        ? const Color(0xFF101114)
        : const Color(0xFFF5F6F2);
    final surface = isDark
        ? const Color(0xFF181A1F)
        : const Color(0xFFFFFFFF);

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
