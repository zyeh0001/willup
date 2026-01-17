import 'package:flutter/material.dart';
import 'supabase_tokens.dart';

class SupabaseTheme {
  static ThemeData build({
    required Brightness brightness,
    required SupabaseColors c,
  }) {
    final isDark = brightness == Brightness.dark;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.brand,
      onPrimary: c.foreground, // tweak if your brand bg needs white text
      secondary: c.surface200,
      onSecondary: c.foreground,
      error: c.destructive,
      onError: c.foreground,
      surface: c.surface100,
      onSurface: c.foreground,
      // Flutter still needs these:
      primaryContainer: c.surface200,
      onPrimaryContainer: c.foreground,
      secondaryContainer: c.surface200,
      onSecondaryContainer: c.foreground,
      tertiary: c.warning,
      onTertiary: c.foreground,
      tertiaryContainer: c.surface200,
      onTertiaryContainer: c.foreground,
      surfaceVariant: c.surface200,
      onSurfaceVariant: c.foregroundMuted,
      outline: c.border,
      outlineVariant: c.borderMuted,
      scrim: c.overlay,
      inverseSurface: isDark ? Colors.white : Colors.black,
      onInverseSurface: isDark ? Colors.black : Colors.white,
      inversePrimary: c.brand,
    );

    final textTheme = Typography.material2021().black.apply(
      fontFamily: 'Inter',
      bodyColor: c.foreground,
      displayColor: c.foreground,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,

      scaffoldBackgroundColor: c.bg,

      textTheme: textTheme.copyWith(
        bodySmall: textTheme.bodySmall?.copyWith(
          fontSize: SupabaseTokens.fontSm,
          color: c.foregroundMuted,
        ),
        bodyMedium: textTheme.bodyMedium?.copyWith(
          fontSize: SupabaseTokens.fontBase,
          color: c.foreground,
        ),
        titleMedium: textTheme.titleMedium?.copyWith(
          fontSize: SupabaseTokens.fontXl,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: textTheme.titleLarge?.copyWith(
          fontSize: SupabaseTokens.font2xl,
          fontWeight: FontWeight.w700,
        ),
      ),

      cardTheme: CardTheme(
        color: c.surface100,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SupabaseTokens.rLg),
          side: BorderSide(
            color: c.borderMuted,
            width: SupabaseTokens.borderWidth,
          ),
        ),
        margin: const EdgeInsets.all(0),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.control,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: SupabaseTokens.s4,
          vertical: SupabaseTokens.s3,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SupabaseTokens.rMd),
          borderSide: BorderSide(
            color: c.borderMuted,
            width: SupabaseTokens.borderWidth,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SupabaseTokens.rMd),
          borderSide: BorderSide(
            color: c.borderMuted,
            width: SupabaseTokens.borderWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SupabaseTokens.rMd),
          borderSide: BorderSide(
            color: c.borderStrong,
            width: SupabaseTokens.borderWidth,
          ),
        ),
      ),

      dialogTheme: DialogTheme(
        backgroundColor: c.surface200,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SupabaseTokens.rLg),
          side: BorderSide(color: c.border, width: SupabaseTokens.borderWidth),
        ),
      ),
    );
  }
}
