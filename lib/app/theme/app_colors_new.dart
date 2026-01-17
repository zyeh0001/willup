import 'package:flutter/material.dart';

/// Color tokens for the app design system.
///
/// Uses a layered surface approach for depth instead of shadows.
/// All UI code should reference these tokens instead of hardcoded colors.
abstract final class AppColorsNew {
  // ===== Background Layering (Core Concept) =====
  // Depth is created through background layers, not shadows

  /// App background - deepest layer
  static const Color bg = Color(0xFF0D0D0D);

  /// Primary surface for cards - #171717
  static const Color surface75 = Color(0xFF171717);

  /// Elevated surface - #1C1C1C
  static const Color surface100 = Color(0xFF1C1C1C);

  /// Menus, dropdowns - #262626
  static const Color surface200 = Color(0xFF262626);

  /// Higher stacked surfaces - #303030
  static const Color surface300 = Color(0xFF303030);

  /// Control backgrounds (inputs, toggles) - same as surface75
  static const Color control = surface75;

  /// Overlay background - black at 80% opacity
  static const Color overlay = Color(0xCC000000);

  /// Scrim for modals - black at 50% opacity
  static const Color scrim = Color(0x80000000);

  // ===== Text Colors =====

  /// Primary text - high contrast
  static const Color foreground = Color(0xFFEDEDED);

  /// Secondary text - slightly muted
  static const Color foregroundLight = Color(0xFFA1A1A1);

  /// Tertiary/muted text
  static const Color foregroundLighter = Color(0xFF6B6B6B);

  /// Disabled/placeholder text
  static const Color foregroundMuted = Color(0xFF525252);

  // ===== Border Colors =====

  /// Standard borders
  static const Color borderDefault = Color(0xFF262626);

  /// Emphasized borders (hover states)
  static const Color borderStrong = Color(0xFF3D3D3D);

  /// Subtle borders/dividers
  static const Color borderMuted = Color(0xFF1F1F1F);

  // ===== Brand/Accent Colors (Teal) =====

  /// Primary accent - use sparingly for primary actions
  static const Color brand = Color(0xFF77DAC8);

  /// Primary accent (alias)
  static const Color brandTeal400 = Color(0xFF77DAC8);

  /// Accent hover state
  static const Color brandTeal500 = Color(0xFF5FCFB8);

  /// Accent active/pressed state
  static const Color brandTeal600 = Color(0xFF4AC4AB);

  /// Lighter teal for backgrounds
  static const Color brandTeal300 = Color(0xFF88DECE);

  /// Even lighter teal
  static const Color brandTeal200 = Color(0xFF99E3D4);

  // ===== Semantic Colors =====

  /// Error/danger states
  static const Color destructive = Color(0xFFEF4444);

  /// Softer error for backgrounds
  static const Color destructiveLight = Color(0xFF7F1D1D);

  /// Warning states
  static const Color warning = Color(0xFFF4BB44);

  /// Softer warning for backgrounds
  static const Color warningLight = Color(0xFF78350F);

  /// Success states
  static const Color success = Color(0xFF3ECF8E);

  /// Softer success for backgrounds
  static const Color successLight = Color(0xFF14532D);

  /// Info states
  static const Color info = Color(0xFF3B82F6);

  /// Softer info for backgrounds
  static const Color infoLight = Color(0xFF1E3A5F);

  // ===== Mission Colors (Feature-specific) =====

  /// Mirror selfie mission - Blue
  static const Color missionSelfie = Color(0xFF42A5F5);

  /// Photo mission - Teal
  static const Color missionPhoto = Color(0xFF26A69A);

  /// Shape drawing mission - Purple
  static const Color missionShape = Color(0xFFAB47BC);

  /// Shake phone mission - Orange
  static const Color missionShake = Color(0xFFFF9800);

  // ===== Progress/Status Colors =====

  /// Safe/plenty of time - Green
  static const Color progressSafe = Color(0xFF4CAF50);

  /// Running low - Yellow
  static const Color progressWarning = Color(0xFFFFC107);

  /// Almost timeout - Red
  static const Color progressCritical = Color(0xFFEF5350);

  // ===== Camera/Overlay Colors =====

  /// Camera overlay - 60% opacity black
  static const Color cameraOverlay = Color(0x99000000);

  /// Dimmed camera overlay - 30% opacity black
  static const Color cameraOverlayDim = Color(0x4D000000);

  /// Validation overlay - 70% opacity black
  static const Color validationOverlay = Color(0xB3000000);

  // ===== Light Theme Colors (Alarm Ringing Screen) =====

  /// Light background - cream/off-white
  static const Color lightBg = Color(0xFFF5F3EE);

  /// Light surface - slightly darker cream
  static const Color lightSurface = Color(0xFFEBE9E4);

  /// Light teal gradient end
  static const Color lightTeal = Color(0xFFD4EDE8);

  /// Dark text on light backgrounds
  static const Color lightForeground = Color(0xFF1A1A1A);

  /// Secondary dark text on light backgrounds
  static const Color lightForegroundLight = Color(0xFF4A4A4A);

  /// Muted dark text on light backgrounds
  static const Color lightForegroundMuted = Color(0xFF7A7A7A);

  /// Border on light backgrounds
  static const Color lightBorder = Color(0xFFD0D0D0);

  // ===== Utility =====

  /// Pure white
  static const Color white = Color(0xFFFFFFFF);

  /// Pure black
  static const Color black = Color(0xFF000000);

  /// Transparent
  static const Color transparent = Color(0x00000000);

  // ===== Legacy Compatibility =====
  // These map old AppColors names to new tokens for gradual migration

  /// @deprecated Use [brand] instead
  static const Color primaryA10 = brandTeal400;

  /// @deprecated Use [brandTeal300] instead
  static const Color primaryA20 = brandTeal300;

  /// @deprecated Use [bg] instead
  static const Color surfaceA10 = bg;

  /// @deprecated Use [surface75] instead
  static const Color surfaceA20 = surface75;

  /// @deprecated Use [surface200] instead
  static const Color surfaceA30 = surface200;

  /// @deprecated Use [surface300] instead
  static const Color surfaceA40 = surface300;

  /// @deprecated Use [foregroundLight] instead
  static const Color surfaceA50 = Color(0xFF717171);

  /// @deprecated Use [foregroundLighter] instead
  static const Color surfaceA60 = Color(0xFF8B8B8B);

  /// @deprecated Use [foreground] instead
  static const Color textPrimary = foreground;

  /// @deprecated Use [foregroundLight] instead
  static const Color textSecondary = foregroundLight;

  /// @deprecated Use [bg] instead
  static const Color textOnPrimary = black;

  /// @deprecated Use [destructive] instead
  static const Color danger = destructive;

  /// @deprecated Use [white] instead
  static const Color onDanger = white;

  /// @deprecated Use [white] instead
  static const Color onSuccess = white;

  /// @deprecated Use [black] instead
  static const Color onWarning = black;

  /// @deprecated Use [white] instead
  static const Color onInfo = white;
}
