import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';

/// Configuration widget for the selfie mission.
class SelfieConfigurationWidget extends StatefulWidget {
  const SelfieConfigurationWidget({
    super.key,
    this.initialRequireMirror,
    this.initialSkipAfterAttempts,
    this.initialDisableSkip,
  });

  final bool? initialRequireMirror;
  final int? initialSkipAfterAttempts;
  final bool? initialDisableSkip;

  @override
  State<SelfieConfigurationWidget> createState() =>
      SelfieConfigurationWidgetState();
}

class SelfieConfigurationWidgetState extends State<SelfieConfigurationWidget> {
  late String _selectedOption;
  late int _skipAfterAttempts;
  late bool _disableSkip;
  final GlobalKey<AdvancedMissionSettingsWidgetState> _advancedKey =
      GlobalKey<AdvancedMissionSettingsWidgetState>();

  bool get requireMirror => _selectedOption == 'mirror';
  int get skipAfterAttempts =>
      _advancedKey.currentState?.skipAfterAttempts ?? _skipAfterAttempts;
  bool get disableSkip =>
      _advancedKey.currentState?.disableSkip ?? _disableSkip;

  @override
  void initState() {
    super.initState();
    if (widget.initialRequireMirror != null) {
      _selectedOption = widget.initialRequireMirror! ? 'mirror' : 'smile';
    } else {
      _selectedOption = 'smile';
    }
    _skipAfterAttempts = widget.initialSkipAfterAttempts ?? 8;
    _disableSkip = widget.initialDisableSkip ?? false;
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
        // Advanced settings
        AdvancedMissionSettingsWidget(
          key: _advancedKey,
          initialSkipAfterAttempts: _skipAfterAttempts,
          initialDisableSkip: _disableSkip,
          accentColor: AppColorsNew.missionSelfie,
          onSkipAfterAttemptsChanged: (value) {
            setState(() {
              _skipAfterAttempts = value;
            });
          },
          onDisableSkipChanged: (value) {
            setState(() {
              _disableSkip = value;
            });
          },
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

/// Advanced mission settings widget for skip configuration.
/// Used by both selfie and shape mission configuration.
class AdvancedMissionSettingsWidget extends StatefulWidget {
  const AdvancedMissionSettingsWidget({
    super.key,
    this.initialSkipAfterAttempts = 8,
    this.initialDisableSkip = false,
    required this.accentColor,
    this.onSkipAfterAttemptsChanged,
    this.onDisableSkipChanged,
  });

  final int initialSkipAfterAttempts;
  final bool initialDisableSkip;
  final Color accentColor;
  final ValueChanged<int>? onSkipAfterAttemptsChanged;
  final ValueChanged<bool>? onDisableSkipChanged;

  @override
  State<AdvancedMissionSettingsWidget> createState() =>
      AdvancedMissionSettingsWidgetState();
}

class AdvancedMissionSettingsWidgetState
    extends State<AdvancedMissionSettingsWidget> {
  late bool _isExpanded;
  late int _skipAfterAttempts;
  late bool _disableSkip;

  int get skipAfterAttempts => _skipAfterAttempts;
  bool get disableSkip => _disableSkip;

  @override
  void initState() {
    super.initState();
    _isExpanded = false;
    _skipAfterAttempts = widget.initialSkipAfterAttempts;
    _disableSkip = widget.initialDisableSkip;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: AppTokens.s4),
        // Expandable header
        InkWell(
          onTap: () {
            setState(() {
              _isExpanded = !_isExpanded;
            });
          },
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: AppTokens.s2),
            child: Row(
              children: [
                Text(
                  'Advanced',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Icon(
                  _isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: AppColorsNew.foregroundLight,
                ),
              ],
            ),
          ),
        ),
        // Expanded content
        if (_isExpanded)
          Padding(
            padding: EdgeInsets.only(top: AppTokens.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Skip threshold slider
                _buildSkipThresholdSlider(theme),
                SizedBox(height: AppTokens.s5),
                // No Skip checkbox
                _buildNoSkipCheckbox(theme),
                // Warning message (conditional)
                if (_disableSkip) ...[
                  SizedBox(height: AppTokens.s3),
                  _buildWarningMessage(theme),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSkipThresholdSlider(ThemeData theme) {
    final isEnabled = !_disableSkip;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Failed attempts to skip',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: isEnabled
                    ? AppColorsNew.foreground
                    : AppColorsNew.foregroundMuted,
              ),
            ),
            Text(
              '$_skipAfterAttempts',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: isEnabled
                    ? widget.accentColor
                    : AppColorsNew.foregroundMuted,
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
                    tickPositions: const [1, 3, 5, 7, 9, 10],
                    min: 1,
                    max: 10,
                    color: isEnabled
                        ? widget.accentColor.withValues(alpha: 0.4)
                        : AppColorsNew.foregroundMuted.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: isEnabled
                    ? widget.accentColor
                    : AppColorsNew.foregroundMuted,
                inactiveTrackColor: isEnabled
                    ? widget.accentColor.withValues(alpha: 0.2)
                    : AppColorsNew.foregroundMuted.withValues(alpha: 0.2),
                thumbColor: isEnabled
                    ? widget.accentColor
                    : AppColorsNew.foregroundMuted,
                overlayColor: isEnabled
                    ? widget.accentColor.withValues(alpha: 0.2)
                    : AppColorsNew.foregroundMuted.withValues(alpha: 0.2),
                trackHeight: 6.0,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 12.0,
                ),
                overlayShape: const RoundSliderOverlayShape(
                  overlayRadius: 24.0,
                ),
              ),
              child: Slider(
                value: _skipAfterAttempts.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                onChanged: isEnabled
                    ? (value) {
                        setState(() {
                          _skipAfterAttempts = value.round();
                        });
                        widget.onSkipAfterAttemptsChanged?.call(
                          _skipAfterAttempts,
                        );
                      }
                    : null,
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
                    ...const [1, 3, 5, 7, 9, 10].map((value) {
                      final range = 10.0 - 1.0;
                      final normalizedPosition = (value - 1.0) / range;
                      final xPosition =
                          normalizedPosition * constraints.maxWidth;

                      return Positioned(
                        left: xPosition,
                        child: Transform.translate(
                          offset: const Offset(-8, 0),
                          child: Text(
                            value.toString(),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isEnabled
                                  ? widget.accentColor.withValues(alpha: 0.6)
                                  : AppColorsNew.foregroundMuted.withValues(
                                      alpha: 0.5,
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
                  _buildInfoText(),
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

  Widget _buildNoSkipCheckbox(ThemeData theme) {
    return CheckboxListTile(
      value: _disableSkip,
      onChanged: (value) {
        setState(() {
          _disableSkip = value ?? false;
        });
        widget.onDisableSkipChanged?.call(_disableSkip);
      },
      title: Text(
        'No skip (forced mission complete)',
        style: theme.textTheme.bodyLarge,
      ),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: AppColorsNew.destructive,
    );
  }

  Widget _buildWarningMessage(ThemeData theme) {
    return Container(
      padding: EdgeInsets.all(AppTokens.s3),
      decoration: BoxDecoration(
        color: AppColorsNew.destructive.withValues(alpha: 0.1),
        border: Border.all(
          color: AppColorsNew.destructive.withValues(alpha: 0.3),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(AppTokens.rMd),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: AppColorsNew.destructive,
            size: AppTokens.iconLg,
          ),
          SizedBox(width: AppTokens.s3),
          Expanded(
            child: Text(
              'With this enabled, you must complete the mission to dismiss your alarm. There will be no skip option',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColorsNew.destructive,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _buildInfoText() {
    return 'If you failed $_skipAfterAttempts time, you will have option to skip the mission';
  }
}
