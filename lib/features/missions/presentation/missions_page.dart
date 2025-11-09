import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/features/missions/presentation/widgets/mission_card.dart';
import 'package:willup/features/missions/presentation/widgets/mission_detail_modal.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';

/// MissionsPage displays the list of available missions
/// Shows mission types and allows users to explore mission details
///
/// When [selectionMode] is true, shows "SAVE" button instead of showing modal
/// and returns the selected mission data when user confirms
class MissionsPage extends ConsumerWidget {
  const MissionsPage({
    super.key,
    this.selectionMode = false,
  });

  final bool selectionMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (selectionMode) {
              Navigator.pop(context);
            } else {
              context.go('/');
            }
          },
        ),
        title: Text(selectionMode ? 'Select a mission' : 'Choose a mission'),
      ),
      body: SafeArea(child: _buildMissionsList(context, ref)),
    );
  }

  /// Build missions list
  Widget _buildMissionsList(BuildContext context, WidgetRef ref) {
    // Define available mission types - all 4 mission types
    final missions = [
      _MissionInfo(
        icon: Icons.sentiment_satisfied_alt,
        title: 'Selfie',
        description: 'Take a selfie to prove you\'re awake',
        color: AppColors.missionSelfie,
        status: 'Available',
      ),
      _MissionInfo(
        icon: Icons.camera_alt,
        title: 'Photo',
        description: 'Take a photo in front of a mirror',
        color: AppColors.missionPhoto,
        status: 'Available',
      ),
      _MissionInfo(
        icon: Icons.mic,
        title: 'Repeat Sentence',
        description: 'Record yourself repeating a motivational sentence',
        color: AppColors.missionRepeat,
        status: 'Available',
      ),
      _MissionInfo(
        icon: Icons.phone_android,
        title: 'Shake Phone',
        description: 'Shake your phone to get your blood pumping',
        color: AppColors.missionShake,
        status: 'Available',
      ),
    ];

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: missions.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final mission = missions[index];
        return MissionCard(
          icon: mission.icon,
          title: mission.title,
          description: mission.description,
          color: mission.color,
          status: mission.status,
          onTap: () => _onMissionTap(context, mission),
        );
      },
    );
  }

  /// Handle mission card tap - show detail modal for all missions
  void _onMissionTap(BuildContext context, _MissionInfo mission) {
    // Create a key to access the configuration widget state
    final GlobalKey<_SelfieConfigurationWidgetState> selfieKey =
        GlobalKey<_SelfieConfigurationWidgetState>();
    final GlobalKey<_ShakeConfigurationWidgetState> shakeKey =
        GlobalKey<_ShakeConfigurationWidgetState>();

    // Show mission detail modal for all missions (including "Coming Soon" ones)
    showMissionDetailModal(
      context: context,
      exampleIcon: _getMissionExampleIcon(mission.title),
      title: _getMissionModalTitle(mission.title),
      iconColor: mission.color,
      configurationWidget: _getConfigurationWidget(mission.title, selfieKey, shakeKey),
      onTryOut: () {
        Navigator.pop(context); // Close modal

        // Extract current configuration and create MissionRequirement
        MissionRequirement? missionRequirement;

        if (mission.title == 'Selfie' && selfieKey.currentState != null) {
          final option = selfieKey.currentState!._selectedOption;
          final requireMirror = option == 'mirror';
          missionRequirement = MissionRequirement.selfie(
            requireMirror: requireMirror,
          );
        } else if (mission.title == 'Shake Phone' && shakeKey.currentState != null) {
          final count = shakeKey.currentState!._shakeCount.round();
          missionRequirement = MissionRequirement.shake(
            targetCount: count,
          );
        }
        // Note: Photo and Voice missions will be added in future proposals

        // Navigate to preview route if we have a valid mission requirement
        if (missionRequirement != null) {
          context.go(
            '/missions/preview',
            extra: {
              'missionRequirement': missionRequirement,
            },
          );
        } else {
          // Show message for missions not yet implemented
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${mission.title} preview not yet implemented'),
            ),
          );
        }
      },
      onSave: () {
        Navigator.pop(context); // Close modal
        if (selectionMode) {
          // Create MissionRequirement based on mission type
          MissionRequirement? missionRequirement;

          if (mission.title == 'Selfie' && selfieKey.currentState != null) {
            final option = selfieKey.currentState!._selectedOption;
            final requireMirror = option == 'mirror';
            missionRequirement = MissionRequirement.selfie(
              requireMirror: requireMirror,
            );
          } else if (mission.title == 'Shake Phone' && shakeKey.currentState != null) {
            final count = shakeKey.currentState!._shakeCount.round();
            missionRequirement = MissionRequirement.shake(
              targetCount: count,
            );
          }
          // Note: Photo and Voice missions will be added in future proposals

          // Return mission requirement with display metadata
          if (missionRequirement != null) {
            Navigator.pop(context, {
              'missionRequirement': missionRequirement,
              'displayData': {
                'type': mission.title,
                'color': mission.color,
                'icon': mission.icon,
                'name': mission.title,
                'configSummary': _getConfigSummary(mission, selfieKey, shakeKey),
              },
            });
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${mission.title} mission saved!'),
            ),
          );
        }
      },
    );
  }

  /// Get configuration summary string for mission
  String? _getConfigSummary(
    _MissionInfo mission,
    GlobalKey<_SelfieConfigurationWidgetState> selfieKey,
    GlobalKey<_ShakeConfigurationWidgetState> shakeKey,
  ) {
    if (mission.title == 'Selfie' && selfieKey.currentState != null) {
      final option = selfieKey.currentState!._selectedOption;
      return option == 'smile' ? 'With smile' : 'With mirror';
    } else if (mission.title == 'Shake Phone' && shakeKey.currentState != null) {
      final count = shakeKey.currentState!._shakeCount.round();
      return '$count time${count == 1 ? '' : 's'}';
    }
    return null;
  }

  /// Get configuration widget for mission
  Widget? _getConfigurationWidget(
    String missionTitle,
    GlobalKey<_SelfieConfigurationWidgetState> selfieKey,
    GlobalKey<_ShakeConfigurationWidgetState> shakeKey,
  ) {
    switch (missionTitle) {
      case 'Selfie':
        return _SelfieConfigurationWidget(key: selfieKey);
      case 'Shake Phone':
        return _ShakeConfigurationWidget(key: shakeKey);
      case 'Photo':
      case 'Repeat Sentence':
        return null; // No configuration needed for these missions yet
      default:
        return null; // Shows "Nothing to configure"
    }
  }

  /// Get appropriate example icon for mission modal
  IconData _getMissionExampleIcon(String missionTitle) {
    switch (missionTitle) {
      case 'Selfie':
        return Icons.sentiment_satisfied_alt;
      case 'Photo':
        return Icons.photo_camera;
      case 'Repeat Sentence':
        return Icons.record_voice_over;
      case 'Shake Phone':
        return Icons.vibration;
      default:
        return Icons.task_alt;
    }
  }

  /// Get modal title for mission
  String _getMissionModalTitle(String missionTitle) {
    switch (missionTitle) {
      case 'Selfie':
        return 'Smile to the Selfie';
      case 'Photo':
        return 'Mirror Photo Challenge';
      case 'Repeat Sentence':
        return 'Speak the Sentence';
      case 'Shake Phone':
        return 'Shake to Wake';
      default:
        return missionTitle;
    }
  }
}

/// Selfie mission configuration widget with radio button options
class _SelfieConfigurationWidget extends StatefulWidget {
  const _SelfieConfigurationWidget({super.key});

  @override
  State<_SelfieConfigurationWidget> createState() =>
      _SelfieConfigurationWidgetState();
}

class _SelfieConfigurationWidgetState
    extends State<_SelfieConfigurationWidget> {
  String _selectedOption = 'smile'; // Default option

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Configuration',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        RadioGroup<String>(
          groupValue: _selectedOption,
          onChanged: (value) {
            setState(() {
              _selectedOption = value!;
            });
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Option 1: Take a selfie with a big smile
              RadioListTile<String>(
                value: 'smile',
                title: const Text(
                  'Take a selfie with a big smile',
                  style: TextStyle(fontSize: 16),
                ),
                contentPadding: EdgeInsets.zero,
                dense: true,
              ),
              const SizedBox(height: 8),
              // Option 2: Take a selfie in front of a mirror
              RadioListTile<String>(
                value: 'mirror',
                title: const Text(
                  'Take a selfie in front of a mirror',
                  style: TextStyle(fontSize: 16),
                ),
                contentPadding: EdgeInsets.zero,
                dense: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Shake mission configuration widget with slider
class _ShakeConfigurationWidget extends StatefulWidget {
  const _ShakeConfigurationWidget({super.key});

  @override
  State<_ShakeConfigurationWidget> createState() =>
      _ShakeConfigurationWidgetState();
}

class _ShakeConfigurationWidgetState extends State<_ShakeConfigurationWidget> {
  double _shakeCount = 30.0; // Default value

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Configuration',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 24),
        // Shake count label and value
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Shake Count',
              style: theme.textTheme.bodyLarge,
            ),
            Text(
              '${_shakeCount.round()}',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.missionShake,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Slider with tick marks
        Stack(
          children: [
            // Tick marks layer
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: CustomPaint(
                  painter: _SliderTickMarksPainter(
                    tickPositions: const [30, 50, 70, 90, 110, 130, 150],
                    min: 30,
                    max: 150,
                    color: AppColors.missionShake.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ),
            // Slider layer
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColors.missionShake,
                inactiveTrackColor: AppColors.missionShake.withValues(alpha: 0.2),
                thumbColor: AppColors.missionShake,
                overlayColor: AppColors.missionShake.withValues(alpha: 0.2),
                trackHeight: 6.0,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12.0),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 24.0),
              ),
              child: Slider(
                value: _shakeCount,
                min: 30,
                max: 150,
                divisions: 120, // Steps of 1
                onChanged: (value) {
                  setState(() {
                    _shakeCount = value;
                  });
                },
              ),
            ),
          ],
        ),
        // Tick mark labels
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SizedBox(
                height: 20,
                child: Stack(
                  clipBehavior: Clip.none, // Allow labels to overflow without clipping
                  children: [
                    // Position labels at each tick mark: 30, 50, 70, 90, 110, 130, 150
                    ...const [30, 50, 70, 90, 110, 130, 150].map((value) {
                      final range = 150.0 - 30.0;
                      final normalizedPosition = (value - 30.0) / range;
                      final xPosition = normalizedPosition * constraints.maxWidth;

                      return Positioned(
                        left: xPosition,
                        child: Transform.translate(
                          offset: const Offset(-8, 0), // Center the text
                          child: Text(
                            value.toString(),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.missionShake.withValues(alpha: 0.6),
                              fontSize: 11,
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
        const SizedBox(height: 16),
        // Helper text
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceA30,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 20,
                color: AppColors.surfaceA60,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Shake your phone ${_shakeCount.round()} times to complete the mission',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.surfaceA60,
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

/// Custom painter for slider tick marks
class _SliderTickMarksPainter extends CustomPainter {
  final List<int> tickPositions;
  final double min;
  final double max;
  final Color color;

  _SliderTickMarksPainter({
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
      // Calculate the normalized position (0.0 to 1.0)
      final normalizedPosition = (tickValue - min) / range;

      // Calculate the x position on the canvas
      final x = normalizedPosition * size.width;

      // Draw a circular tick mark
      canvas.drawCircle(
        Offset(x, size.height / 2),
        4.0, // Radius of the tick mark
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Mission information model
class _MissionInfo {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final String status;

  _MissionInfo({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.status,
  });
}
