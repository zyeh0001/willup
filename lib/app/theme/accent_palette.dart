import 'package:flutter/material.dart';

class AccentColorOption {
  const AccentColorOption({
    required this.id,
    required this.label,
    required this.color,
  });

  final String id;
  final String label;
  final Color color;
}

class AccentPalette {
  const AccentPalette({
    required this.primary,
    required this.primaryContainer,
    required this.secondary,
    required this.secondaryContainer,
    required this.inversePrimary,
  });

  final Color primary;
  final Color primaryContainer;
  final Color secondary;
  final Color secondaryContainer;
  final Color inversePrimary;

  factory AccentPalette.fromBase(Color base) {
    return AccentPalette(
      primary: base,
      primaryContainer: _shiftLightness(base, -0.12),
      secondary: _shiftLightness(base, 0.08),
      secondaryContainer: _shiftLightness(base, 0.16),
      inversePrimary: _shiftLightness(base, -0.12),
    );
  }
}

Color _shiftLightness(Color color, double delta) {
  final hsl = HSLColor.fromColor(color);
  final lightness = (hsl.lightness + delta).clamp(0.0, 1.0);
  return hsl.withLightness(lightness).toColor();
}

const List<AccentColorOption> accentColorOptions = [
  AccentColorOption(
    id: 'mint-focus',
    label: 'Mint Focus (Current)',
    color: Color(0xFF77DAC8),
  ),
  AccentColorOption(
    id: 'morning-volt',
    label: 'Morning Volt',
    color: Color(0xFFC0FF02),
  ),
  AccentColorOption(
    id: 'sunrise-orange',
    label: 'Sunrise Orange',
    color: Color(0xFFFF9100),
  ),
  AccentColorOption(
    id: 'cyber-violet',
    label: 'Cyber Violet',
    color: Color(0xFFAB47BC),
  ),
  AccentColorOption(
    id: 'alarm-red',
    label: 'Alarm Red',
    color: Color(0xFFFF4081),
  ),
  AccentColorOption(
    id: 'lucid-blue',
    label: 'Lucid Blue',
    color: Color(0xFF448AFF),
  ),
];

final AccentColorOption defaultAccentColorOption = accentColorOptions.first;
