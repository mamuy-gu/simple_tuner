import 'package:material_ui/material_ui.dart';

/// Dark studio theme shared by the app and widget tests.
ThemeData buildTunerTheme() {
  return ThemeData(
    brightness: .dark,
    colorScheme: .fromSeed(
      seedColor: const Color(0xFF7C5CFF),
      brightness: .dark,
    ),
    scaffoldBackgroundColor: const Color(0xFF0B0D12),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: const Color(0xFF151A23),
      elevation: 0,
      margin: .zero,
      shape: RoundedRectangleBorder(
        borderRadius: .circular(24),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const .fromHeight(56),
        shape: RoundedRectangleBorder(
          borderRadius: .circular(18),
        ),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: .w600,
        ),
      ),
    ),
  );
}
