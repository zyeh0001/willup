// Supabase-inspired Flutter Theme Reference
// Copy relevant sections to lib/app/theme/dark_theme.dart
// This is a reference file - not imported directly

import 'package:flutter/material.dart';

/// Supabase-inspired color system
class SupabaseColors {
  // ===== Background Surfaces (darkest to lightest) =====
  static const background = Color(0xFF0D0D0D);       // Scaffold background
  static const surface75 = Color(0xFF171717);        // Primary surface (cards)
  static const surface100 = Color(0xFF1C1C1C);       // Elevated surface
  static const surface200 = Color(0xFF262626);       // Hover/selected states
  static const surface300 = Color(0xFF303030);       // Active/pressed states

  // ===== Foreground/Text Colors =====
  static const foreground = Color(0xFFEDEDED);       // Primary text
  static const foregroundLight = Color(0xFFA1A1A1);  // Secondary text
  static const foregroundLighter = Color(0xFF6B6B6B); // Tertiary/muted text
  static const foregroundMuted = Color(0xFF525252);  // Disabled/placeholder

  // ===== Border Colors =====
  static const borderDefault = Color(0xFF262626);    // Default borders
  static const borderStrong = Color(0xFF3D3D3D);     // Emphasized borders
  static const borderMuted = Color(0xFF1F1F1F);      // Subtle borders

  // ===== Brand/Accent (Supabase Green) =====
  static const brand400 = Color(0xFF3ECF8E);         // Primary brand
  static const brand500 = Color(0xFF24B47E);         // Brand hover
  static const brand600 = Color(0xFF1A9A6C);         // Brand active

  // ===== Alternative Brand (Teal - WillUp original) =====
  static const brandTeal400 = Color(0xFF77DAC8);     // Primary accent
  static const brandTeal500 = Color(0xFF5FCFB8);     // Accent hover
  static const brandTeal600 = Color(0xFF4AC4AB);     // Accent active

  // ===== Semantic Colors =====
  static const success = Color(0xFF3ECF8E);
  static const successForeground = Color(0xFFD1FAE5);
  static const warning = Color(0xFFF4BB44);
  static const warningForeground = Color(0xFFFEF3C7);
  static const destructive = Color(0xFFEF4444);
  static const destructiveForeground = Color(0xFFFEE2E2);
  static const info = Color(0xFF3B82F6);
  static const infoForeground = Color(0xFFDBEAFE);

  // ===== Mission Colors (preserved from original) =====
  static const missionSelfie = Color(0xFF42A5F5);
  static const missionPhoto = Color(0xFF26A69A);
  static const missionShape = Color(0xFFAB47BC);
  static const missionShake = Color(0xFFFF9800);

  // ===== Overlay Colors =====
  static const overlay = Color(0xCC000000);          // 80% black
  static const overlayLight = Color(0x99000000);     // 60% black
  static const overlaySubtle = Color(0x4D000000);    // 30% black
}

/// Spacing constants
class SupabaseSpacing {
  static const double xs = 4.0;   // gap-1
  static const double sm = 8.0;   // gap-2
  static const double md = 12.0;  // gap-3
  static const double lg = 16.0;  // gap-4
  static const double xl = 20.0;  // gap-5
  static const double xxl = 24.0; // gap-6
  static const double xxxl = 32.0; // gap-8
}

/// Border radius constants
class SupabaseRadius {
  static const double sm = 6.0;    // rounded-md
  static const double md = 8.0;    // rounded-lg
  static const double lg = 12.0;   // rounded-xl
  static const double xl = 16.0;   // rounded-2xl
  static const double full = 999.0; // rounded-full
}

/// Shadow definitions
class SupabaseShadows {
  static const shadowSm = [
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 4,
      offset: Offset(0, 1),
    ),
  ];

  static const shadowMd = [
    BoxShadow(
      color: Color(0x14000000),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  static const shadowLg = [
    BoxShadow(
      color: Color(0x1F000000),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];
}

/// Animation durations
class SupabaseTransitions {
  static const fast = Duration(milliseconds: 100);
  static const normal = Duration(milliseconds: 150);
  static const slow = Duration(milliseconds: 200);
  static const curve = Curves.easeOut;
}

/// Complete theme implementation
final ThemeData supabaseTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: SupabaseColors.background,

  // Color Scheme
  colorScheme: const ColorScheme.dark(
    primary: SupabaseColors.brandTeal400, // Use teal to preserve WillUp identity
    onPrimary: SupabaseColors.background,
    secondary: SupabaseColors.brandTeal500,
    onSecondary: SupabaseColors.background,
    surface: SupabaseColors.surface75,
    onSurface: SupabaseColors.foreground,
    error: SupabaseColors.destructive,
    onError: SupabaseColors.destructiveForeground,
  ),

  // AppBar
  appBarTheme: const AppBarTheme(
    backgroundColor: SupabaseColors.background,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    iconTheme: IconThemeData(color: SupabaseColors.foregroundLight),
    titleTextStyle: TextStyle(
      color: SupabaseColors.foreground,
      fontSize: 18,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
    ),
    centerTitle: false,
  ),

  // Typography
  textTheme: const TextTheme(
    displayLarge: TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w700,
      color: SupabaseColors.foreground,
      letterSpacing: -0.5,
    ),
    displayMedium: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      color: SupabaseColors.foreground,
      letterSpacing: -0.5,
    ),
    displaySmall: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      color: SupabaseColors.foreground,
      letterSpacing: -0.5,
    ),
    headlineLarge: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w600,
      color: SupabaseColors.foreground,
    ),
    headlineMedium: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: SupabaseColors.foreground,
    ),
    headlineSmall: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: SupabaseColors.foreground,
    ),
    titleLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w500,
      color: SupabaseColors.foreground,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      color: SupabaseColors.foreground,
    ),
    titleSmall: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: SupabaseColors.foreground,
    ),
    bodyLarge: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      color: SupabaseColors.foreground,
    ),
    bodyMedium: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: SupabaseColors.foregroundLight,
    ),
    bodySmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      color: SupabaseColors.foregroundLighter,
    ),
    labelLarge: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: SupabaseColors.foreground,
    ),
    labelMedium: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: SupabaseColors.foregroundLight,
    ),
    labelSmall: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w500,
      color: SupabaseColors.foregroundLighter,
    ),
  ),

  // Divider
  dividerColor: SupabaseColors.borderDefault,
  dividerTheme: const DividerThemeData(
    color: SupabaseColors.borderDefault,
    thickness: 1,
    space: 1,
  ),

  // Bottom Navigation Bar
  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor: SupabaseColors.surface75,
    selectedItemColor: SupabaseColors.brandTeal400,
    unselectedItemColor: SupabaseColors.foregroundMuted,
    type: BottomNavigationBarType.fixed,
    elevation: 0,
  ),

  // Elevated Button (Primary)
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: SupabaseColors.brandTeal400,
      foregroundColor: SupabaseColors.background,
      disabledBackgroundColor: SupabaseColors.surface300,
      disabledForegroundColor: SupabaseColors.foregroundMuted,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      elevation: 0,
      textStyle: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SupabaseRadius.md),
      ),
    ),
  ),

  // Filled Button
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: SupabaseColors.brandTeal400,
      foregroundColor: SupabaseColors.background,
      disabledBackgroundColor: SupabaseColors.surface300,
      disabledForegroundColor: SupabaseColors.foregroundMuted,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      textStyle: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SupabaseRadius.md),
      ),
    ),
  ),

  // Outlined Button (Secondary)
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: SupabaseColors.foreground,
      disabledForegroundColor: SupabaseColors.foregroundMuted,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      side: const BorderSide(color: SupabaseColors.borderStrong, width: 1),
      textStyle: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SupabaseRadius.md),
      ),
    ),
  ),

  // Text Button (Ghost)
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: SupabaseColors.foregroundLight,
      disabledForegroundColor: SupabaseColors.foregroundMuted,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      textStyle: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SupabaseRadius.sm),
      ),
    ),
  ),

  // Floating Action Button
  floatingActionButtonTheme: const FloatingActionButtonThemeData(
    backgroundColor: SupabaseColors.brandTeal400,
    foregroundColor: SupabaseColors.background,
    elevation: 2,
    highlightElevation: 4,
    shape: CircleBorder(),
  ),

  // Card
  cardTheme: CardThemeData(
    color: SupabaseColors.surface75,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SupabaseRadius.lg),
      side: const BorderSide(color: SupabaseColors.borderDefault, width: 1),
    ),
  ),

  // Input Decoration
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: SupabaseColors.surface75,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    hintStyle: const TextStyle(color: SupabaseColors.foregroundMuted),
    labelStyle: const TextStyle(color: SupabaseColors.foregroundLight),
    prefixIconColor: SupabaseColors.foregroundLight,
    suffixIconColor: SupabaseColors.foregroundLight,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(SupabaseRadius.md),
      borderSide: const BorderSide(color: SupabaseColors.borderDefault),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(SupabaseRadius.md),
      borderSide: const BorderSide(color: SupabaseColors.borderDefault),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(SupabaseRadius.md),
      borderSide: BorderSide(
        color: SupabaseColors.brandTeal400.withOpacity(0.5),
        width: 1.5,
      ),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(SupabaseRadius.md),
      borderSide: const BorderSide(color: SupabaseColors.destructive),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(SupabaseRadius.md),
      borderSide: const BorderSide(color: SupabaseColors.destructive, width: 1.5),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(SupabaseRadius.md),
      borderSide: const BorderSide(color: SupabaseColors.borderMuted),
    ),
  ),

  // Checkbox
  checkboxTheme: CheckboxThemeData(
    fillColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return SupabaseColors.brandTeal400;
      }
      return SupabaseColors.surface300;
    }),
    checkColor: WidgetStateProperty.all(SupabaseColors.background),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(4),
    ),
    side: const BorderSide(color: SupabaseColors.borderStrong, width: 1.5),
  ),

  // Switch
  switchTheme: SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return SupabaseColors.brandTeal400;
      }
      return SupabaseColors.foregroundMuted;
    }),
    trackColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return SupabaseColors.brandTeal400.withOpacity(0.3);
      }
      return SupabaseColors.surface300;
    }),
    trackOutlineColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return Colors.transparent;
      }
      return SupabaseColors.borderDefault;
    }),
  ),

  // Radio
  radioTheme: RadioThemeData(
    fillColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return SupabaseColors.brandTeal400;
      }
      return SupabaseColors.foregroundMuted;
    }),
  ),

  // Slider
  sliderTheme: SliderThemeData(
    activeTrackColor: SupabaseColors.brandTeal400,
    inactiveTrackColor: SupabaseColors.surface300,
    thumbColor: SupabaseColors.brandTeal400,
    overlayColor: SupabaseColors.brandTeal400.withOpacity(0.2),
    trackHeight: 4,
  ),

  // Progress Indicator
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: SupabaseColors.brandTeal400,
    circularTrackColor: SupabaseColors.surface300,
    linearTrackColor: SupabaseColors.surface300,
  ),

  // ListTile
  listTileTheme: const ListTileThemeData(
    iconColor: SupabaseColors.foregroundLight,
    textColor: SupabaseColors.foreground,
    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(SupabaseRadius.md)),
    ),
  ),

  // Dialog
  dialogTheme: DialogTheme(
    backgroundColor: SupabaseColors.surface75,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SupabaseRadius.lg),
      side: const BorderSide(color: SupabaseColors.borderDefault),
    ),
    titleTextStyle: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: SupabaseColors.foreground,
    ),
    contentTextStyle: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: SupabaseColors.foregroundLight,
    ),
  ),

  // Bottom Sheet
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: SupabaseColors.surface75,
    modalBackgroundColor: SupabaseColors.surface75,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(SupabaseRadius.xl)),
    ),
    dragHandleColor: SupabaseColors.foregroundMuted,
    dragHandleSize: Size(40, 4),
  ),

  // SnackBar
  snackBarTheme: SnackBarThemeData(
    backgroundColor: SupabaseColors.surface200,
    contentTextStyle: const TextStyle(
      fontSize: 14,
      color: SupabaseColors.foreground,
    ),
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SupabaseRadius.md),
    ),
  ),

  // Chip
  chipTheme: ChipThemeData(
    backgroundColor: SupabaseColors.surface200,
    selectedColor: SupabaseColors.brandTeal400.withOpacity(0.2),
    disabledColor: SupabaseColors.surface200,
    labelStyle: const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: SupabaseColors.foreground,
    ),
    secondaryLabelStyle: const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: SupabaseColors.brandTeal400,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SupabaseRadius.full),
      side: const BorderSide(color: SupabaseColors.borderDefault),
    ),
  ),

  // Popup Menu
  popupMenuTheme: PopupMenuThemeData(
    color: SupabaseColors.surface100,
    elevation: 4,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SupabaseRadius.md),
      side: const BorderSide(color: SupabaseColors.borderDefault),
    ),
    textStyle: const TextStyle(
      fontSize: 14,
      color: SupabaseColors.foreground,
    ),
  ),

  // Tooltip
  tooltipTheme: TooltipThemeData(
    decoration: BoxDecoration(
      color: SupabaseColors.surface300,
      borderRadius: BorderRadius.circular(SupabaseRadius.sm),
    ),
    textStyle: const TextStyle(
      fontSize: 12,
      color: SupabaseColors.foreground,
    ),
  ),

  // Icon
  iconTheme: const IconThemeData(
    color: SupabaseColors.foregroundLight,
    size: 24,
  ),

  // Primary Icon
  primaryIconTheme: const IconThemeData(
    color: SupabaseColors.brandTeal400,
    size: 24,
  ),

  // Tab Bar
  tabBarTheme: TabBarTheme(
    labelColor: SupabaseColors.foreground,
    unselectedLabelColor: SupabaseColors.foregroundMuted,
    labelStyle: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
    unselectedLabelStyle: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
    indicator: BoxDecoration(
      border: Border(
        bottom: BorderSide(
          color: SupabaseColors.brandTeal400,
          width: 2,
        ),
      ),
    ),
  ),

  // Navigation Bar (Material 3)
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: SupabaseColors.surface75,
    indicatorColor: SupabaseColors.brandTeal400.withOpacity(0.2),
    iconTheme: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return const IconThemeData(color: SupabaseColors.brandTeal400);
      }
      return const IconThemeData(color: SupabaseColors.foregroundMuted);
    }),
    labelTextStyle: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: SupabaseColors.brandTeal400,
        );
      }
      return const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: SupabaseColors.foregroundMuted,
      );
    }),
  ),

  // Shadows
  shadowColor: Colors.black,

  // Page Transitions
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    },
  ),
);
