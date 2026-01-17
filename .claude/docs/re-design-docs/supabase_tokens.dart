import 'package:flutter/material.dart';

@immutable
class SupabaseTokens {
  // --- Spacing (4-based) ---
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 24;
  static const double s6 = 32;
  static const double s7 = 48;

  // --- Radius ---
  static const double rSm = 6;
  static const double rMd = 8;
  static const double rLg = 12;

  // --- Borders ---
  static const double borderWidth = 1;

  // --- Typography scale (adjust later if you provide supabase.com computed styles) ---
  static const double fontSm = 12;
  static const double fontBase = 14;
  static const double fontLg = 16;
  static const double fontXl = 20;
  static const double font2xl = 24;
  static const double font3xl = 32;
}

@immutable
class SupabaseColors {
  const SupabaseColors({
    required this.bg,
    required this.surface100,
    required this.surface200,
    required this.surface300,
    required this.overlay,
    required this.control,
    required this.foreground,
    required this.foregroundMuted,
    required this.border,
    required this.borderMuted,
    required this.borderStrong,
    required this.brand,
    required this.warning,
    required this.destructive,
  });

  final Color bg;
  final Color surface100;
  final Color surface200;
  final Color surface300;
  final Color overlay;
  final Color control;

  final Color foreground;
  final Color foregroundMuted;

  final Color border;
  final Color borderMuted;
  final Color borderStrong;

  final Color brand;
  final Color warning;
  final Color destructive;
}
