import 'package:flutter/material.dart';

/// Custom color system for your app
class AppColors {
  // ===== Primary Tints =====
  static const primaryA10 = Color(0xFF77DAC8);
  static const primaryA20 = Color(0xFF88DECE);
  static const primaryA30 = Color(0xFF99E3D4);
  static const primaryA40 = Color(0xFFA8E7DA);
  static const primaryA50 = Color(0xFFB8EBE0);
  static const primaryA60 = Color(0xFFC6EFE6);

  // ===== Surface Palette =====
  static const surfaceA10 = Color(0xFF121212); // Scaffold background
  static const surfaceA20 = Color(0xFF282828); // Card
  static const surfaceA30 = Color(0xFF3F3F3F); // Elevated surface
  static const surfaceA40 = Color(0xFF575757);
  static const surfaceA50 = Color(0xFF717171);
  static const surfaceA60 = Color(0xFF8B8B8B);

  // ===== Semantic Colors =====
  static const success = Color(0xFF22946E);
  static const onSuccess = Colors.white;

  static const warning = Color(0xFFA87A2A);
  static const onWarning = Colors.black;

  static const danger = Color(0xFF9C2121);
  static const onDanger = Colors.white;

  static const info = Color(0xFF21498A);
  static const onInfo = Colors.white;

  // ===== Mission Colors =====
  static const missionSelfie = Color(0xFF42A5F5); // Blue
  static const missionPhoto = Color(0xFF26A69A); // Teal
  static const missionShape = Color(
    0xFFAB47BC,
  ); // Purple - for Perfect Shape mission
  static const missionShake = Color(0xFFFF9800); // Orange

  // ===== Text Colors =====
  static const textPrimary = Colors.white; // Primary text
  static const textSecondary = Color(0xFFB3B3B3); // Secondary text (white70)
  static const textOnPrimary = Colors.black; // Text on primary color

  // ===== Mission Execution Colors =====
  static const cameraOverlay = Color(0x99000000); // Black with 60% opacity
  static const cameraOverlayDim = Color(0x4D000000); // Black with 30% opacity
  static const validationOverlay = Color(0xB3000000); // Black with 70% opacity

  // ===== Progress/Status Colors =====
  static const progressSafe = Color(0xFF4CAF50); // Green - plenty of time
  static const progressWarning = Color(0xFFFFC107); // Yellow - running low
  static const progressCritical = Color(0xFFEF5350); // Red - almost timeout
}

/// Dark Theme Setup
final ThemeData darkTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: AppColors.surfaceA10,

  colorScheme: const ColorScheme.dark(
    primary: AppColors.primaryA10, // main accent
    onPrimary: Colors.black, // text/icons on teal
    secondary: AppColors.primaryA20, // lighter teal accent
    onSecondary: Colors.black,
    surface: AppColors.surfaceA20, // cards, sheets
    onSurface: Colors.white,
    error: AppColors.danger,
    onError: Colors.white,
  ),

  // AppBar
  appBarTheme: const AppBarTheme(
    backgroundColor: AppColors.surfaceA20,
    iconTheme: IconThemeData(color: AppColors.primaryA10),
    titleTextStyle: TextStyle(
      color: Colors.white,
      fontSize: 20,
      fontWeight: FontWeight.bold,
    ),
  ),

  // Typography
  textTheme: const TextTheme(
    bodyLarge: TextStyle(color: Colors.white),
    bodyMedium: TextStyle(color: AppColors.surfaceA60),
    titleLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
  ),

  dividerColor: AppColors.surfaceA40,

  // Bottom Navigation Bar
  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor: AppColors.surfaceA20,
    selectedItemColor: AppColors.primaryA10,
    unselectedItemColor: AppColors.surfaceA60,
  ),

  // Buttons
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primaryA20,
      foregroundColor: Colors.black, // onPrimary
      textStyle: const TextStyle(fontWeight: FontWeight.bold),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.primaryA20,
      side: const BorderSide(color: AppColors.primaryA30),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: AppColors.primaryA20),
  ),

  // Floating Action Button
  floatingActionButtonTheme: const FloatingActionButtonThemeData(
    backgroundColor: AppColors.primaryA20,
    foregroundColor: Colors.black,
  ),

  // Card
  cardTheme: CardThemeData(
    color: AppColors.surfaceA20,
    elevation: 2,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  ),

  // Input Decoration
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AppColors.surfaceA20,
    hintStyle: const TextStyle(color: AppColors.surfaceA60),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.surfaceA40),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.surfaceA40),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.primaryA10, width: 2),
    ),
    suffixIconColor: AppColors.surfaceA60,
  ),

  // Checkbox
  checkboxTheme: CheckboxThemeData(
    fillColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return AppColors.onSuccess;
      }
      return AppColors.surfaceA40;
    }),
    checkColor: WidgetStateProperty.all(Colors.black),
  ),

  // Switch
  switchTheme: SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return AppColors.primaryA10;
      }
      return AppColors.surfaceA50;
    }),
    trackColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return AppColors.primaryA10.withValues(alpha: 0.5);
      }
      return AppColors.surfaceA40;
    }),
  ),

  // ListTile
  listTileTheme: const ListTileThemeData(
    iconColor: AppColors.primaryA10,
    textColor: Colors.white,
  ),

  // SnackBar
  snackBarTheme: const SnackBarThemeData(
    backgroundColor: AppColors.surfaceA30,
    contentTextStyle: TextStyle(color: Colors.white),
    behavior: SnackBarBehavior.floating,
  ),

  // Shadow
  shadowColor: Colors.black,

  // Page Transitions - Remove animations for bottom nav
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: {
      TargetPlatform.android: _NoAnimationPageTransitionsBuilder(),
      TargetPlatform.iOS: _NoAnimationPageTransitionsBuilder(),
    },
  ),
);

/// Custom page transition builder with no animation
class _NoAnimationPageTransitionsBuilder extends PageTransitionsBuilder {
  const _NoAnimationPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Return child directly with no animation
    return child;
  }
}
