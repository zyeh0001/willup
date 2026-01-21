import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';

/// Configuration widget for the selfie mission.
class SelfieConfigurationWidget extends StatefulWidget {
  const SelfieConfigurationWidget({super.key, this.initialRequireMirror});

  final bool? initialRequireMirror;

  @override
  State<SelfieConfigurationWidget> createState() =>
      SelfieConfigurationWidgetState();
}

class SelfieConfigurationWidgetState extends State<SelfieConfigurationWidget> {
  late String _selectedOption;

  bool get requireMirror => _selectedOption == 'mirror';

  @override
  void initState() {
    super.initState();
    if (widget.initialRequireMirror != null) {
      _selectedOption = widget.initialRequireMirror! ? 'mirror' : 'smile';
    } else {
      _selectedOption = 'smile';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radioTheme = theme.copyWith(
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColorsNew.missionSelfie;
          }
          if (states.contains(WidgetState.disabled)) {
            return AppColorsNew.foregroundMuted;
          }
          return AppColorsNew.foregroundLight;
        }),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Configuration',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: AppTokens.s4),
        Theme(
          data: radioTheme,
          child: RadioGroup<String>(
            groupValue: _selectedOption,
            onChanged: (value) {
              setState(() {
                _selectedOption = value!;
              });
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RadioListTile<String>(
                  value: 'smile',
                  title: const Text(
                    'Take a selfie with a big smile',
                    style: TextStyle(fontSize: AppTokens.fontLg),
                  ),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
                SizedBox(height: AppTokens.s2),
                RadioListTile<String>(
                  value: 'mirror',
                  title: const Text(
                    'Take a selfie in front of a mirror',
                    style: TextStyle(fontSize: AppTokens.fontLg),
                  ),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Configuration widget for the shake mission.
class ShakeConfigurationWidget extends StatefulWidget {
  const ShakeConfigurationWidget({super.key, this.initialShakeCount});

  final double? initialShakeCount;

  @override
  State<ShakeConfigurationWidget> createState() =>
      ShakeConfigurationWidgetState();
}

class ShakeConfigurationWidgetState extends State<ShakeConfigurationWidget> {
  late double _shakeCount;

  int get shakeCount => _shakeCount.round();

  @override
  void initState() {
    super.initState();
    _shakeCount = widget.initialShakeCount ?? 20.0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Configuration',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: AppTokens.s6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Shake Count', style: theme.textTheme.bodyLarge),
            Text(
              '${_shakeCount.round()}',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColorsNew.missionShake,
              ),
            ),
          ],
        ),
        SizedBox(height: AppTokens.s4),
        Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: CustomPaint(
                  painter: SliderTickMarksPainter(
                    tickPositions: const [20, 40, 60, 80, 100],
                    min: 20,
                    max: 100,
                    color: AppColorsNew.missionShake.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColorsNew.missionShake,
                inactiveTrackColor: AppColorsNew.missionShake.withValues(
                  alpha: 0.2,
                ),
                thumbColor: AppColorsNew.missionShake,
                overlayColor: AppColorsNew.missionShake.withValues(alpha: 0.2),
                trackHeight: 6.0,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 12.0,
                ),
                overlayShape: const RoundSliderOverlayShape(
                  overlayRadius: 24.0,
                ),
              ),
              child: Slider(
                value: _shakeCount,
                min: 20,
                max: 100,
                divisions: 80,
                onChanged: (value) {
                  setState(() {
                    _shakeCount = value;
                  });
                },
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SizedBox(
                height: AppTokens.iconMd,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ...const [20, 40, 60, 80, 100].map((value) {
                      final range = 100.0 - 20.0;
                      final normalizedPosition = (value - 20.0) / range;
                      final xPosition =
                          normalizedPosition * constraints.maxWidth;

                      return Positioned(
                        left: xPosition,
                        child: Transform.translate(
                          offset: const Offset(-8, 0),
                          child: Text(
                            value.toString(),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColorsNew.missionShake.withValues(
                                alpha: 0.6,
                              ),
                              fontSize: AppTokens.fontXs,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),
        ),
        SizedBox(height: AppTokens.s4),
        Container(
          padding: EdgeInsets.all(AppTokens.s3),
          decoration: BoxDecoration(
            color: AppColorsNew.surface100,
            borderRadius: BorderRadius.circular(AppTokens.rMd),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                size: AppTokens.iconMd,
                color: AppColorsNew.foregroundMuted,
              ),
              SizedBox(width: AppTokens.s3),
              Expanded(
                child: Text(
                  'Shake your phone ${_shakeCount.round()} times to complete the mission',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColorsNew.foregroundMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Custom painter for slider tick marks.
class SliderTickMarksPainter extends CustomPainter {
  final List<int> tickPositions;
  final double min;
  final double max;
  final Color color;

  SliderTickMarksPainter({
    required this.tickPositions,
    required this.min,
    required this.max,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final range = max - min;

    for (final tickValue in tickPositions) {
      final normalizedPosition = (tickValue - min) / range;
      final x = normalizedPosition * size.width;

      canvas.drawCircle(Offset(x, size.height / 2), 4.0, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
