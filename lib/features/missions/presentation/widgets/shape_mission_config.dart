import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';

/// Widget for selecting which shapes are eligible for the mission
class ShapeSelectionWidget extends StatelessWidget {
  final Set<ShapeType> selectedShapes;
  final bool isRandom;
  final ValueChanged<Set<ShapeType>> onShapesChanged;
  final ValueChanged<bool> onRandomChanged;

  const ShapeSelectionWidget({
    super.key,
    required this.selectedShapes,
    required this.isRandom,
    required this.onShapesChanged,
    required this.onRandomChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Shape Type',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: AppTokens.s3),

        // Random option
        _buildOptionTile(
          context,
          icon: Icons.shuffle,
          label: 'Random',
          subtitle: 'Any shape will be chosen at random',
          isSelected: isRandom,
          onTap: () {
            onRandomChanged(true);
            onShapesChanged({
              ShapeType.circle,
              ShapeType.triangle,
              ShapeType.square,
            });
          },
        ),

        SizedBox(height: AppTokens.s2),

        // Specific shapes header
        Padding(
          padding: EdgeInsets.only(top: AppTokens.s2, bottom: AppTokens.s1),
          child: Text(
            'Or choose a specific shape:',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColorsNew.foregroundMuted,
            ),
          ),
        ),

        // Individual shape options
        _buildShapeTile(
          context,
          shapeType: ShapeType.circle,
          icon: Icons.circle_outlined,
          label: 'Circle',
        ),
        _buildShapeTile(
          context,
          shapeType: ShapeType.triangle,
          icon: Icons.change_history,
          label: 'Triangle',
        ),
        _buildShapeTile(
          context,
          shapeType: ShapeType.square,
          icon: Icons.crop_square,
          label: 'Square',
        ),
      ],
    );
  }

  Widget _buildOptionTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.rLg),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppTokens.s4,
          vertical: AppTokens.s3,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColorsNew.missionShape.withValues(alpha: 0.15)
              : AppColorsNew.surface100,
          borderRadius: BorderRadius.circular(AppTokens.rLg),
          border: Border.all(
            color: isSelected
                ? AppColorsNew.missionShape
                : AppColorsNew.transparent,
            width: AppTokens.borderWidthStrong,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected
                  ? AppColorsNew.missionShape
                  : AppColorsNew.foregroundMuted,
              size: AppTokens.icon2Xl,
            ),
            SizedBox(width: AppTokens.s4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? AppColorsNew.missionShape
                          : AppColorsNew.foreground,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColorsNew.foregroundMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: AppColorsNew.missionShape),
          ],
        ),
      ),
    );
  }

  Widget _buildShapeTile(
    BuildContext context, {
    required ShapeType shapeType,
    required IconData icon,
    required String label,
  }) {
    final theme = Theme.of(context);
    final isSelected = !isRandom && selectedShapes.contains(shapeType);
    return Padding(
      padding: EdgeInsets.only(top: AppTokens.s2),
      child: InkWell(
        onTap: () {
          onRandomChanged(false);
          onShapesChanged({shapeType});
        },
        borderRadius: BorderRadius.circular(AppTokens.rLg),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppTokens.s4,
            vertical: AppTokens.s3,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColorsNew.missionShape.withValues(alpha: 0.15)
                : AppColorsNew.surface100,
            borderRadius: BorderRadius.circular(AppTokens.rLg),
            border: Border.all(
              color: isSelected
                  ? AppColorsNew.missionShape
                  : AppColorsNew.transparent,
              width: AppTokens.borderWidthStrong,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: isSelected
                    ? AppColorsNew.missionShape
                    : AppColorsNew.foregroundMuted,
                size: AppTokens.icon2Xl,
              ),
              SizedBox(width: AppTokens.s4),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? AppColorsNew.missionShape
                        : AppColorsNew.foreground,
                  ),
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle,
                  color: AppColorsNew.missionShape,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Widget for selecting the passing score threshold
class PassingScoreSelector extends StatelessWidget {
  final double selectedScore;
  final ValueChanged<double> onScoreChanged;

  const PassingScoreSelector({
    super.key,
    required this.selectedScore,
    required this.onScoreChanged,
  });

  static const List<double> _scoreOptions = [0.6, 0.7, 0.8, 0.9];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Passing Score',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: AppTokens.s2),
        Text(
          'How accurate must your drawing be?',
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColorsNew.foregroundMuted,
          ),
        ),
        SizedBox(height: AppTokens.s4),
        Row(
          children: _scoreOptions.map((score) {
            final isSelected = (selectedScore - score).abs() < 0.01;
            final label = '${(score * 100).toInt()}%';
            final difficulty = _getDifficultyLabel(score);

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: score != _scoreOptions.last ? AppTokens.s2 : 0,
                ),
                child: InkWell(
                  onTap: () => onScoreChanged(score),
                  borderRadius: BorderRadius.circular(AppTokens.rLg),
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: AppTokens.s4),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColorsNew.missionShape.withValues(alpha: 0.15)
                          : AppColorsNew.surface100,
                      borderRadius: BorderRadius.circular(AppTokens.rLg),
                      border: Border.all(
                        color: isSelected
                            ? AppColorsNew.missionShape
                            : AppColorsNew.transparent,
                        width: AppTokens.borderWidthStrong,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          label,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? AppColorsNew.missionShape
                                : AppColorsNew.foreground,
                          ),
                        ),
                        SizedBox(height: AppTokens.s1),
                        Text(
                          difficulty,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColorsNew.foregroundMuted,
                            fontSize:
                                10, // Smaller than fontXs for compact display
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  String _getDifficultyLabel(double score) {
    if (score <= 0.6) return 'Easy';
    if (score <= 0.7) return 'Normal';
    if (score <= 0.8) return 'Hard';
    return 'Expert';
  }
}
