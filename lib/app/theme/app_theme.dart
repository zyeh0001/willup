import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors_new.dart';
import 'app_tokens.dart';

/// App theme built from design tokens.
///
/// Uses layered surfaces for depth instead of shadows.
/// All components consume tokens for consistent styling.
abstract final class AppTheme {
  /// Dark theme - primary theme for the app
  static ThemeData get dark => _buildDarkTheme();

  static ThemeData _buildDarkTheme() {
    const colorScheme = ColorScheme.dark(
      brightness: Brightness.dark,
      primary: AppColorsNew.brand,
      onPrimary: AppColorsNew.black,
      primaryContainer: AppColorsNew.brandTeal600,
      onPrimaryContainer: AppColorsNew.white,
      secondary: AppColorsNew.brandTeal300,
      onSecondary: AppColorsNew.black,
      secondaryContainer: AppColorsNew.surface200,
      onSecondaryContainer: AppColorsNew.foreground,
      tertiary: AppColorsNew.foregroundLight,
      onTertiary: AppColorsNew.black,
      tertiaryContainer: AppColorsNew.surface300,
      onTertiaryContainer: AppColorsNew.foreground,
      error: AppColorsNew.destructive,
      onError: AppColorsNew.white,
      errorContainer: AppColorsNew.destructiveLight,
      onErrorContainer: AppColorsNew.white,
      surface: AppColorsNew.surface75,
      onSurface: AppColorsNew.foreground,
      surfaceContainerHighest: AppColorsNew.surface300,
      surfaceContainerHigh: AppColorsNew.surface200,
      surfaceContainer: AppColorsNew.surface100,
      surfaceContainerLow: AppColorsNew.surface75,
      surfaceContainerLowest: AppColorsNew.bg,
      onSurfaceVariant: AppColorsNew.foregroundLight,
      outline: AppColorsNew.borderDefault,
      outlineVariant: AppColorsNew.borderMuted,
      shadow: AppColorsNew.black,
      scrim: AppColorsNew.scrim,
      inverseSurface: AppColorsNew.foreground,
      onInverseSurface: AppColorsNew.bg,
      inversePrimary: AppColorsNew.brandTeal600,
    );

    final textTheme = _buildTextTheme();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'SF Pro Display',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColorsNew.bg,
      canvasColor: AppColorsNew.surface75,
      cardColor: AppColorsNew.surface75,
      dividerColor: AppColorsNew.borderDefault,
      shadowColor: AppColorsNew.black,
      splashColor: AppColorsNew.surface200.withValues(alpha: 0.3),
      highlightColor: AppColorsNew.surface200.withValues(alpha: 0.2),
      hoverColor: AppColorsNew.surface200.withValues(alpha: 0.1),
      focusColor: AppColorsNew.brand.withValues(alpha: 0.2),

      // Typography
      textTheme: textTheme,
      primaryTextTheme: textTheme,

      // AppBar
      appBarTheme: AppBarTheme(
        backgroundColor: AppColorsNew.bg,
        foregroundColor: AppColorsNew.foreground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(
          color: AppColorsNew.foreground,
          size: AppTokens.iconLg,
        ),
        actionsIconTheme: const IconThemeData(
          color: AppColorsNew.foregroundLight,
          size: AppTokens.iconLg,
        ),
        titleTextStyle: const TextStyle(
          color: AppColorsNew.foreground,
          fontSize: AppTokens.fontXl,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.2,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),

      // Bottom Navigation Bar
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColorsNew.surface75,
        selectedItemColor: AppColorsNew.brand,
        unselectedItemColor: AppColorsNew.foregroundMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(
          fontSize: AppTokens.fontSm,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: AppTokens.fontSm,
          fontWeight: FontWeight.w400,
        ),
      ),

      // Navigation Bar (Material 3)
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColorsNew.surface75,
        indicatorColor: AppColorsNew.brand.withValues(alpha: 0.15),
        elevation: 0,
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(
              color: AppColorsNew.brand,
              size: AppTokens.iconLg,
            );
          }
          return const IconThemeData(
            color: AppColorsNew.foregroundMuted,
            size: AppTokens.iconLg,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: AppColorsNew.brand,
              fontSize: AppTokens.fontSm,
              fontWeight: FontWeight.w500,
            );
          }
          return const TextStyle(
            color: AppColorsNew.foregroundMuted,
            fontSize: AppTokens.fontSm,
            fontWeight: FontWeight.w400,
          );
        }),
      ),

      // Cards - no elevation, use borders
      cardTheme: CardThemeData(
        color: AppColorsNew.surface75,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppTokens.radiusCard,
          side: const BorderSide(
            color: AppColorsNew.borderDefault,
            width: AppTokens.borderWidth,
          ),
        ),
      ),

      // Dialogs
      dialogTheme: DialogThemeData(
        backgroundColor: AppColorsNew.surface75,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppTokens.radiusModal,
          side: const BorderSide(
            color: AppColorsNew.borderDefault,
            width: AppTokens.borderWidth,
          ),
        ),
        titleTextStyle: const TextStyle(
          color: AppColorsNew.foreground,
          fontSize: AppTokens.fontXl,
          fontWeight: FontWeight.w500,
        ),
        contentTextStyle: const TextStyle(
          color: AppColorsNew.foregroundLight,
          fontSize: AppTokens.fontBase,
          fontWeight: FontWeight.w400,
        ),
      ),

      // Bottom Sheet
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColorsNew.surface75,
        elevation: 0,
        modalBackgroundColor: AppColorsNew.surface75,
        modalElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTokens.rLg),
          ),
        ),
        dragHandleColor: AppColorsNew.borderStrong,
        dragHandleSize: Size(32, 4),
      ),

      // Elevated Buttons (Primary)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColorsNew.brand,
          foregroundColor: AppColorsNew.black,
          disabledBackgroundColor: AppColorsNew.surface200,
          disabledForegroundColor: AppColorsNew.foregroundMuted,
          elevation: 0,
          padding: AppTokens.paddingButton,
          shape: RoundedRectangleBorder(
            borderRadius: AppTokens.radiusButton,
          ),
          textStyle: const TextStyle(
            fontSize: AppTokens.fontBase,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),

      // Outlined Buttons (Secondary)
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColorsNew.foreground,
          disabledForegroundColor: AppColorsNew.foregroundMuted,
          padding: AppTokens.paddingButton,
          side: const BorderSide(
            color: AppColorsNew.borderStrong,
            width: AppTokens.borderWidth,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppTokens.radiusButton,
          ),
          textStyle: const TextStyle(
            fontSize: AppTokens.fontBase,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),

      // Text Buttons (Ghost/Tertiary)
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColorsNew.foregroundLight,
          disabledForegroundColor: AppColorsNew.foregroundMuted,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.s4,
            vertical: AppTokens.s3,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppTokens.radiusButton,
          ),
          textStyle: const TextStyle(
            fontSize: AppTokens.fontBase,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),

      // Filled Buttons
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColorsNew.brand,
          foregroundColor: AppColorsNew.black,
          disabledBackgroundColor: AppColorsNew.surface200,
          disabledForegroundColor: AppColorsNew.foregroundMuted,
          padding: AppTokens.paddingButton,
          shape: RoundedRectangleBorder(
            borderRadius: AppTokens.radiusButton,
          ),
          textStyle: const TextStyle(
            fontSize: AppTokens.fontBase,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),

      // Icon Buttons
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: AppColorsNew.foregroundLight,
          disabledForegroundColor: AppColorsNew.foregroundMuted,
          hoverColor: AppColorsNew.surface200,
          highlightColor: AppColorsNew.surface300,
        ),
      ),

      // Floating Action Button
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColorsNew.brand,
        foregroundColor: AppColorsNew.black,
        elevation: 0,
        hoverElevation: 0,
        focusElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.rLg),
        ),
      ),

      // Input Decoration
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColorsNew.surface75,
        hintStyle: const TextStyle(
          color: AppColorsNew.foregroundMuted,
          fontSize: AppTokens.fontBase,
          fontWeight: FontWeight.w400,
        ),
        labelStyle: const TextStyle(
          color: AppColorsNew.foregroundLight,
          fontSize: AppTokens.fontBase,
          fontWeight: FontWeight.w400,
        ),
        floatingLabelStyle: const TextStyle(
          color: AppColorsNew.brand,
          fontSize: AppTokens.fontSm,
          fontWeight: FontWeight.w500,
        ),
        helperStyle: const TextStyle(
          color: AppColorsNew.foregroundLighter,
          fontSize: AppTokens.fontSm,
        ),
        errorStyle: const TextStyle(
          color: AppColorsNew.destructive,
          fontSize: AppTokens.fontSm,
        ),
        prefixIconColor: AppColorsNew.foregroundLight,
        suffixIconColor: AppColorsNew.foregroundLight,
        contentPadding: AppTokens.paddingInput,
        border: OutlineInputBorder(
          borderRadius: AppTokens.radiusInput,
          borderSide: const BorderSide(
            color: AppColorsNew.borderDefault,
            width: AppTokens.borderWidth,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppTokens.radiusInput,
          borderSide: const BorderSide(
            color: AppColorsNew.borderDefault,
            width: AppTokens.borderWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppTokens.radiusInput,
          borderSide: BorderSide(
            color: AppColorsNew.brand.withValues(alpha: 0.5),
            width: AppTokens.focusRingWidth,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppTokens.radiusInput,
          borderSide: const BorderSide(
            color: AppColorsNew.destructive,
            width: AppTokens.borderWidth,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppTokens.radiusInput,
          borderSide: const BorderSide(
            color: AppColorsNew.destructive,
            width: AppTokens.focusRingWidth,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: AppTokens.radiusInput,
          borderSide: const BorderSide(
            color: AppColorsNew.borderMuted,
            width: AppTokens.borderWidth,
          ),
        ),
      ),

      // Chips
      chipTheme: ChipThemeData(
        backgroundColor: AppColorsNew.surface100,
        disabledColor: AppColorsNew.surface75,
        selectedColor: AppColorsNew.brand.withValues(alpha: 0.15),
        secondarySelectedColor: AppColorsNew.brand.withValues(alpha: 0.15),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.s3,
          vertical: AppTokens.s1,
        ),
        labelStyle: const TextStyle(
          color: AppColorsNew.foreground,
          fontSize: AppTokens.fontSm,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: const TextStyle(
          color: AppColorsNew.brand,
          fontSize: AppTokens.fontSm,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.rSm),
          side: const BorderSide(
            color: AppColorsNew.borderDefault,
            width: AppTokens.borderWidth,
          ),
        ),
        side: const BorderSide(
          color: AppColorsNew.borderDefault,
          width: AppTokens.borderWidth,
        ),
      ),

      // Checkbox
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColorsNew.surface200;
          }
          if (states.contains(WidgetState.selected)) {
            return AppColorsNew.brand;
          }
          return AppColorsNew.surface200;
        }),
        checkColor: WidgetStateProperty.all(AppColorsNew.black),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.rSm / 2),
        ),
        side: const BorderSide(
          color: AppColorsNew.borderStrong,
          width: AppTokens.borderWidth,
        ),
      ),

      // Switch
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColorsNew.foregroundMuted;
          }
          if (states.contains(WidgetState.selected)) {
            return AppColorsNew.brand;
          }
          return AppColorsNew.foregroundLight;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColorsNew.surface200;
          }
          if (states.contains(WidgetState.selected)) {
            return AppColorsNew.brand.withValues(alpha: 0.3);
          }
          return AppColorsNew.surface200;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColorsNew.transparent;
          }
          return AppColorsNew.borderDefault;
        }),
      ),

      // Radio
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColorsNew.foregroundMuted;
          }
          if (states.contains(WidgetState.selected)) {
            return AppColorsNew.brand;
          }
          return AppColorsNew.foregroundLight;
        }),
      ),

      // Slider
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColorsNew.brand,
        inactiveTrackColor: AppColorsNew.surface200,
        thumbColor: AppColorsNew.brand,
        overlayColor: AppColorsNew.brand.withValues(alpha: 0.2),
        trackHeight: 4,
      ),

      // Progress Indicator
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColorsNew.brand,
        linearTrackColor: AppColorsNew.surface200,
        circularTrackColor: AppColorsNew.surface200,
      ),

      // Divider
      dividerTheme: const DividerThemeData(
        color: AppColorsNew.borderDefault,
        thickness: AppTokens.borderWidth,
        space: 0,
      ),

      // ListTile
      listTileTheme: ListTileThemeData(
        contentPadding: AppTokens.paddingListItem,
        iconColor: AppColorsNew.foregroundLight,
        textColor: AppColorsNew.foreground,
        subtitleTextStyle: const TextStyle(
          color: AppColorsNew.foregroundLight,
          fontSize: AppTokens.fontSm,
        ),
        titleTextStyle: const TextStyle(
          color: AppColorsNew.foreground,
          fontSize: AppTokens.fontBase,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppTokens.radiusButton,
        ),
        tileColor: AppColorsNew.transparent,
        selectedTileColor: AppColorsNew.surface100,
        selectedColor: AppColorsNew.brand,
      ),

      // PopupMenu
      popupMenuTheme: PopupMenuThemeData(
        color: AppColorsNew.surface200,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppTokens.radiusButton,
          side: const BorderSide(
            color: AppColorsNew.borderDefault,
            width: AppTokens.borderWidth,
          ),
        ),
        textStyle: const TextStyle(
          color: AppColorsNew.foreground,
          fontSize: AppTokens.fontBase,
        ),
      ),

      // SnackBar
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColorsNew.surface200,
        contentTextStyle: const TextStyle(
          color: AppColorsNew.foreground,
          fontSize: AppTokens.fontBase,
        ),
        actionTextColor: AppColorsNew.brand,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppTokens.radiusButton,
          side: const BorderSide(
            color: AppColorsNew.borderDefault,
            width: AppTokens.borderWidth,
          ),
        ),
      ),

      // Tooltip
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColorsNew.surface300,
          borderRadius: AppTokens.radiusButton,
          border: Border.all(
            color: AppColorsNew.borderDefault,
            width: AppTokens.borderWidth,
          ),
        ),
        textStyle: const TextStyle(
          color: AppColorsNew.foreground,
          fontSize: AppTokens.fontSm,
        ),
      ),

      // Tab Bar
      tabBarTheme: TabBarThemeData(
        labelColor: AppColorsNew.foreground,
        unselectedLabelColor: AppColorsNew.foregroundMuted,
        indicatorColor: AppColorsNew.brand,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: AppColorsNew.borderDefault,
        labelStyle: const TextStyle(
          fontSize: AppTokens.fontBase,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: AppTokens.fontBase,
          fontWeight: FontWeight.w400,
        ),
      ),

      // Drawer
      drawerTheme: const DrawerThemeData(
        backgroundColor: AppColorsNew.surface75,
        elevation: 0,
        scrimColor: AppColorsNew.scrim,
      ),

      // Time Picker
      timePickerTheme: TimePickerThemeData(
        backgroundColor: AppColorsNew.surface75,
        hourMinuteColor: AppColorsNew.surface100,
        hourMinuteTextColor: AppColorsNew.foreground,
        dayPeriodColor: AppColorsNew.surface100,
        dayPeriodTextColor: AppColorsNew.foreground,
        dialBackgroundColor: AppColorsNew.surface100,
        dialHandColor: AppColorsNew.brand,
        dialTextColor: AppColorsNew.foreground,
        entryModeIconColor: AppColorsNew.foregroundLight,
        shape: RoundedRectangleBorder(
          borderRadius: AppTokens.radiusModal,
        ),
      ),

      // Date Picker
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColorsNew.surface75,
        headerBackgroundColor: AppColorsNew.surface100,
        headerForegroundColor: AppColorsNew.foreground,
        surfaceTintColor: AppColorsNew.transparent,
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColorsNew.brand;
          }
          return AppColorsNew.transparent;
        }),
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColorsNew.black;
          }
          if (states.contains(WidgetState.disabled)) {
            return AppColorsNew.foregroundMuted;
          }
          return AppColorsNew.foreground;
        }),
        todayBackgroundColor: WidgetStateProperty.all(AppColorsNew.transparent),
        todayForegroundColor: WidgetStateProperty.all(AppColorsNew.brand),
        todayBorder: const BorderSide(color: AppColorsNew.brand),
        shape: RoundedRectangleBorder(
          borderRadius: AppTokens.radiusModal,
        ),
      ),

      // Expansion Tile
      expansionTileTheme: const ExpansionTileThemeData(
        backgroundColor: AppColorsNew.transparent,
        collapsedBackgroundColor: AppColorsNew.transparent,
        iconColor: AppColorsNew.foregroundLight,
        collapsedIconColor: AppColorsNew.foregroundLight,
        textColor: AppColorsNew.foreground,
        collapsedTextColor: AppColorsNew.foreground,
      ),

      // Page Transitions - Minimal/No animation for tab navigation
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _NoAnimationPageTransitionsBuilder(),
          TargetPlatform.iOS: _NoAnimationPageTransitionsBuilder(),
        },
      ),
    );
  }

  static TextTheme _buildTextTheme() {
    return const TextTheme(
      // Display styles - rarely used
      displayLarge: TextStyle(
        fontSize: 57,
        fontWeight: FontWeight.w400,
        color: AppColorsNew.foreground,
        letterSpacing: -0.25,
      ),
      displayMedium: TextStyle(
        fontSize: 45,
        fontWeight: FontWeight.w400,
        color: AppColorsNew.foreground,
      ),
      displaySmall: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.w400,
        color: AppColorsNew.foreground,
      ),

      // Headline styles - section headers
      headlineLarge: TextStyle(
        fontSize: AppTokens.font4xl, // 32
        fontWeight: FontWeight.w500,
        color: AppColorsNew.foreground,
        letterSpacing: -0.5,
      ),
      headlineMedium: TextStyle(
        fontSize: AppTokens.font3xl, // 24
        fontWeight: FontWeight.w500,
        color: AppColorsNew.foreground,
        letterSpacing: -0.3,
      ),
      headlineSmall: TextStyle(
        fontSize: AppTokens.font2xl, // 20
        fontWeight: FontWeight.w500,
        color: AppColorsNew.foreground,
        letterSpacing: -0.2,
      ),

      // Title styles - card/section titles
      titleLarge: TextStyle(
        fontSize: AppTokens.fontXl, // 18
        fontWeight: FontWeight.w500,
        color: AppColorsNew.foreground,
        letterSpacing: -0.1,
      ),
      titleMedium: TextStyle(
        fontSize: AppTokens.fontLg, // 16
        fontWeight: FontWeight.w500,
        color: AppColorsNew.foreground,
      ),
      titleSmall: TextStyle(
        fontSize: AppTokens.fontBase, // 14
        fontWeight: FontWeight.w500,
        color: AppColorsNew.foreground,
      ),

      // Body styles - main content
      bodyLarge: TextStyle(
        fontSize: AppTokens.fontLg, // 16
        fontWeight: FontWeight.w400,
        color: AppColorsNew.foreground,
      ),
      bodyMedium: TextStyle(
        fontSize: AppTokens.fontBase, // 14
        fontWeight: FontWeight.w400,
        color: AppColorsNew.foregroundLight,
      ),
      bodySmall: TextStyle(
        fontSize: AppTokens.fontSm, // 12
        fontWeight: FontWeight.w400,
        color: AppColorsNew.foregroundLighter,
      ),

      // Label styles - buttons, inputs, badges
      labelLarge: TextStyle(
        fontSize: AppTokens.fontBase, // 14
        fontWeight: FontWeight.w500,
        color: AppColorsNew.foreground,
      ),
      labelMedium: TextStyle(
        fontSize: AppTokens.fontSm, // 12
        fontWeight: FontWeight.w500,
        color: AppColorsNew.foregroundLight,
      ),
      labelSmall: TextStyle(
        fontSize: AppTokens.fontXs, // 11
        fontWeight: FontWeight.w500,
        color: AppColorsNew.foregroundLighter,
      ),
    );
  }
}

/// Custom page transition builder with no animation.
/// Used for bottom navigation tab switching.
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
    return child;
  }
}
