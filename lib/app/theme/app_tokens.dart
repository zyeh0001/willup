import 'package:flutter/material.dart';

/// Design tokens for spacing, radius, and borders.
///
/// These tokens form the foundation of the design system.
/// All UI code should reference these tokens instead of hardcoded values.
abstract final class AppTokens {
  // ===== Spacing (4-based scale) =====
  /// 4px - Tight spacing (gap-1)
  static const double s1 = 4.0;

  /// 8px - Default gap (gap-2)
  static const double s2 = 8.0;

  /// 12px - Comfortable spacing (gap-3)
  static const double s3 = 12.0;

  /// 16px - Card padding, screen padding mobile (gap-4)
  static const double s4 = 16.0;

  /// 20px - Medium-large spacing (gap-5)
  static const double s5 = 20.0;

  /// 24px - Section gaps, screen padding desktop (gap-6)
  static const double s6 = 24.0;

  /// 32px - Large section spacing (gap-8)
  static const double s7 = 32.0;

  /// 48px - Extra large spacing
  static const double s8 = 48.0;

  // ===== Border Radius =====
  /// 6px - Small elements (badges, small buttons)
  static const double rSm = 6.0;

  /// 8px - Default (inputs, buttons)
  static const double rMd = 8.0;

  /// 12px - Cards, modals
  static const double rLg = 12.0;

  /// 16px - Large containers
  static const double rXl = 16.0;

  /// 20px - Premium/hero cards
  static const double rXxl = 20.0;

  /// 999px - Pills, avatars, circular elements
  static const double rFull = 999.0;

  // ===== Border Width =====
  /// 1px - Standard border width
  static const double borderWidth = 1.0;

  /// 1.5px - Focus ring width
  static const double focusRingWidth = 1.5;

  /// 2px - Emphasized border width
  static const double borderWidthStrong = 2.0;

  // ===== Typography Scale =====
  /// 11px - Extra small labels
  static const double fontXs = 11.0;

  /// 12px - Labels, badges, captions
  static const double fontSm = 12.0;

  /// 14px - Body text (most common)
  static const double fontBase = 14.0;

  /// 16px - Subtitles, button text
  static const double fontLg = 16.0;

  /// 18px - Section titles
  static const double fontXl = 18.0;

  /// 20px - Page titles
  static const double font2xl = 20.0;

  /// 24px - Large headings
  static const double font3xl = 24.0;

  /// 32px - Extra large headings
  static const double font4xl = 32.0;

  /// 48px - Hero/display numbers (alarm time, countdown timers)
  static const double fontDisplay = 48.0;

  // ===== Animation Durations =====
  /// 150ms - Micro interactions (hover, tap)
  static const Duration durationFast = Duration(milliseconds: 150);

  /// 200ms - Standard transitions
  static const Duration durationNormal = Duration(milliseconds: 200);

  /// 300ms - Page transitions, modals
  static const Duration durationSlow = Duration(milliseconds: 300);

  // ===== Icon Sizes =====
  /// 16px - Small icons
  static const double iconSm = 16.0;

  /// 20px - Default icons
  static const double iconMd = 20.0;

  /// 24px - Large icons
  static const double iconLg = 24.0;

  /// 32px - Extra large icons
  static const double iconXl = 32.0;

  // ===== Commonly Used EdgeInsets =====
  /// Card padding: 16px all sides
  static const EdgeInsets paddingCard = EdgeInsets.all(s4);

  /// Screen padding horizontal: 16px
  static const EdgeInsets paddingScreenH = EdgeInsets.symmetric(horizontal: s4);

  /// Screen padding: 16px horizontal, 24px vertical
  static const EdgeInsets paddingScreen = EdgeInsets.symmetric(
    horizontal: s4,
    vertical: s6,
  );

  /// List item padding: 12px vertical, 16px horizontal
  static const EdgeInsets paddingListItem = EdgeInsets.symmetric(
    horizontal: s4,
    vertical: s3,
  );

  /// Button padding: 20px horizontal, 14px vertical
  static const EdgeInsets paddingButton = EdgeInsets.symmetric(
    horizontal: s5,
    vertical: 14.0,
  );

  /// Input padding: 16px horizontal, 14px vertical
  static const EdgeInsets paddingInput = EdgeInsets.symmetric(
    horizontal: s4,
    vertical: 14.0,
  );

  // ===== Commonly Used BorderRadius =====
  /// Button radius: 8px
  static const BorderRadius radiusButton = BorderRadius.all(Radius.circular(rMd));

  /// Card radius: 12px
  static const BorderRadius radiusCard = BorderRadius.all(Radius.circular(rLg));

  /// Premium/hero card radius: 20px
  static const BorderRadius radiusCardLg = BorderRadius.all(Radius.circular(rXxl));

  /// Input radius: 8px
  static const BorderRadius radiusInput = BorderRadius.all(Radius.circular(rMd));

  /// Modal radius: 12px
  static const BorderRadius radiusModal = BorderRadius.all(Radius.circular(rLg));

  /// Pill radius: 999px
  static const BorderRadius radiusPill = BorderRadius.all(Radius.circular(rFull));
}
