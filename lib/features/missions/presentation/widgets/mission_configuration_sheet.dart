import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/missions/presentation/widgets/mission_configuration_widgets.dart';
import 'package:willup/features/missions/presentation/widgets/mission_detail_modal.dart';
import 'package:willup/features/missions/presentation/widgets/shape_mission_config.dart';
import 'package:willup/shared/utils/snackbar_utils.dart';

/// Defines mission variants supported by the experience.
enum MissionKind { selfie, photo, shape, shake }

/// Metadata for rendering and configuring a mission.
class MissionDefinition {
  final MissionKind kind;
  final IconData icon;
  final IconData exampleIcon;
  final String title;
  final String modalTitle;
  final String description;
  final Color color;
  final String status;

  const MissionDefinition({
    required this.kind,
    required this.icon,
    required this.exampleIcon,
    required this.title,
    required this.modalTitle,
    required this.description,
    required this.color,
    required this.status,
  });
}

/// Catalog of available missions.
const List<MissionDefinition> missionCatalog = [
  MissionDefinition(
    kind: MissionKind.selfie,
    icon: Icons.sentiment_satisfied_alt,
    exampleIcon: Icons.sentiment_satisfied_alt,
    title: 'Selfie',
    modalTitle: 'Smile to the Selfie',
    description: 'Take a selfie to prove you\'re awake',
    color: AppColorsNew.missionSelfie,
    status: 'Available',
  ),
  // Photo mission removed - will be added in future versions
  MissionDefinition(
    kind: MissionKind.shape,
    icon: Icons.gesture,
    exampleIcon: Icons.draw,
    title: 'Perfect Shape',
    modalTitle: 'Draw a Perfect Shape',
    description: 'Draw a circle, triangle, or square to wake up',
    color: AppColorsNew.missionShape,
    status: 'Available',
  ),
  MissionDefinition(
    kind: MissionKind.shake,
    icon: Icons.phone_android,
    exampleIcon: Icons.vibration,
    title: 'Shake Phone',
    modalTitle: 'Shake to Wake',
    description: 'Shake your phone to get your blood pumping',
    color: AppColorsNew.missionShake,
    status: 'Available',
  ),
];

MissionDefinition? missionDefinitionFromRequirement(
  MissionRequirement requirement,
) {
  final kind = requirement.map(
    selfie: (_) => MissionKind.selfie,
    shape: (_) => MissionKind.shape,
    shake: (_) => MissionKind.shake,
  );

  try {
    return missionCatalog.firstWhere((mission) => mission.kind == kind);
  } catch (_) {
    return null;
  }
}

typedef MissionTryOutHandler =
    Future<void> Function(MissionRequirement requirement);

/// Shows the mission configuration modal and returns the updated selection data.
Future<Map<String, dynamic>?> showMissionConfigurationSheet({
  required BuildContext context,
  required MissionDefinition mission,
  MissionRequirement? initialMission,
  MissionTryOutHandler? onTryOut,
  bool showSaveButton = true,
}) {
  final selfieKey = GlobalKey<SelfieConfigurationWidgetState>();
  final shakeKey = GlobalKey<ShakeConfigurationWidgetState>();
  final shapeKey = GlobalKey<_ShapeConfigurationWidgetState>();

  Widget? configurationWidget;
  switch (mission.kind) {
    case MissionKind.selfie:
      configurationWidget = SelfieConfigurationWidget(
        key: selfieKey,
        initialRequireMirror: initialMission?.maybeMap(
          selfie: (mission) => mission.requireMirror,
          orElse: () => null,
        ),
        initialSkipAfterAttempts: initialMission?.maybeMap(
          selfie: (mission) => mission.skipAfterAttempts,
          orElse: () => null,
        ),
        initialDisableSkip: initialMission?.maybeMap(
          selfie: (mission) => mission.disableSkip,
          orElse: () => null,
        ),
      );
      break;
    case MissionKind.shake:
      configurationWidget = ShakeConfigurationWidget(
        key: shakeKey,
        initialShakeCount: initialMission?.maybeMap(
          shake: (mission) => mission.targetCount.toDouble(),
          orElse: () => null,
        ),
      );
      break;
    case MissionKind.shape:
      configurationWidget = _ShapeConfigurationWidget(
        key: shapeKey,
        initialShapes: initialMission?.maybeMap(
          shape: (mission) => mission.eligibleShapes.toSet(),
          orElse: () => null,
        ),
        initialScore: initialMission?.maybeMap(
          shape: (mission) => mission.passingScore,
          orElse: () => null,
        ),
        initialSkipAfterAttempts: initialMission?.maybeMap(
          shape: (mission) => mission.skipAfterAttempts,
          orElse: () => null,
        ),
        initialDisableSkip: initialMission?.maybeMap(
          shape: (mission) => mission.disableSkip,
          orElse: () => null,
        ),
      );
      break;
    case MissionKind.photo:
      configurationWidget = null;
      break;
  }

  MissionRequirement? buildRequirement() {
    switch (mission.kind) {
      case MissionKind.selfie:
        final requireMirror = selfieKey.currentState?.requireMirror ?? false;
        final skipAfterAttempts =
            selfieKey.currentState?.skipAfterAttempts ?? 8;
        final disableSkip = selfieKey.currentState?.disableSkip ?? false;
        return MissionRequirement.selfie(
          requireMirror: requireMirror,
          skipAfterAttempts: skipAfterAttempts,
          disableSkip: disableSkip,
        );
      case MissionKind.shake:
        final count = shakeKey.currentState?.shakeCount ?? 20;
        return MissionRequirement.shake(targetCount: count);
      case MissionKind.shape:
        final shapes =
            shapeKey.currentState?.selectedShapes ??
            {ShapeType.circle, ShapeType.triangle, ShapeType.square};
        final score = shapeKey.currentState?.passingScore ?? 0.7;
        final skipAfterAttempts = shapeKey.currentState?.skipAfterAttempts ?? 8;
        final disableSkip = shapeKey.currentState?.disableSkip ?? false;
        return MissionRequirement.shape(
          eligibleShapes: shapes.toList(),
          passingScore: score,
          skipAfterAttempts: skipAfterAttempts,
          disableSkip: disableSkip,
        );
      case MissionKind.photo:
        return null;
    }
  }

  String? configSummary() {
    switch (mission.kind) {
      case MissionKind.selfie:
        final requireMirror = selfieKey.currentState?.requireMirror ?? false;
        return requireMirror ? 'With mirror' : 'With smile';
      case MissionKind.shake:
        final count = shakeKey.currentState?.shakeCount ?? 20;
        return '$count time${count == 1 ? '' : 's'}';
      case MissionKind.shape:
        final score = shapeKey.currentState?.passingScore ?? 0.7;
        return '${(score * 100).toInt()}% accuracy';
      case MissionKind.photo:
        return null;
    }
  }

  Future<void> handleTryOut(BuildContext sheetContext) async {
    final requirement = buildRequirement();
    if (requirement == null) {
      showSnackBar(context, '${mission.title} preview not yet implemented');
      return;
    }

    if (onTryOut == null) {
      showSnackBar(context, 'Preview not available right now');
      return;
    }

    // Don't pop the modal - keep it open so user returns here after preview
    await onTryOut(requirement);
  }

  void handleSave(BuildContext sheetContext) {
    final requirement = buildRequirement();
    if (requirement == null) {
      showSnackBar(context, '${mission.title} mission not yet available');
      return;
    }

    Navigator.of(sheetContext).pop({
      'missionRequirement': requirement,
      'displayData': {
        'type': mission.title,
        'color': mission.color,
        'icon': mission.icon,
        'name': mission.title,
        'configSummary': configSummary(),
      },
    });
  }

  return showMissionDetailModal<Map<String, dynamic>>(
    context: context,
    exampleIcon: mission.exampleIcon,
    title: mission.modalTitle,
    iconColor: mission.color,
    configurationWidget: configurationWidget,
    onTryOut: handleTryOut,
    onSave: handleSave,
    showSaveButton: showSaveButton,
  );
}

/// Internal widget for shape mission configuration
class _ShapeConfigurationWidget extends StatefulWidget {
  final Set<ShapeType>? initialShapes;
  final double? initialScore;
  final int? initialSkipAfterAttempts;
  final bool? initialDisableSkip;

  const _ShapeConfigurationWidget({
    super.key,
    this.initialShapes,
    this.initialScore,
    this.initialSkipAfterAttempts,
    this.initialDisableSkip,
  });

  @override
  State<_ShapeConfigurationWidget> createState() =>
      _ShapeConfigurationWidgetState();
}

class _ShapeConfigurationWidgetState extends State<_ShapeConfigurationWidget> {
  late Set<ShapeType> selectedShapes;
  late double passingScore;
  late bool isRandom;
  late int _skipAfterAttempts;
  late bool _disableSkip;
  final GlobalKey<AdvancedMissionSettingsWidgetState> _advancedKey =
      GlobalKey<AdvancedMissionSettingsWidgetState>();

  int get skipAfterAttempts =>
      _advancedKey.currentState?.skipAfterAttempts ?? _skipAfterAttempts;
  bool get disableSkip =>
      _advancedKey.currentState?.disableSkip ?? _disableSkip;

  @override
  void initState() {
    super.initState();
    selectedShapes =
        widget.initialShapes ??
        {ShapeType.circle, ShapeType.triangle, ShapeType.square};
    passingScore = widget.initialScore ?? 0.7;
    // If all shapes are selected, treat as random
    isRandom = selectedShapes.length == ShapeType.values.length;
    if (!isRandom && selectedShapes.length > 1) {
      selectedShapes = {selectedShapes.first};
    }
    _skipAfterAttempts = widget.initialSkipAfterAttempts ?? 8;
    _disableSkip = widget.initialDisableSkip ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ShapeSelectionWidget(
          selectedShapes: selectedShapes,
          isRandom: isRandom,
          onShapesChanged: (shapes) {
            setState(() {
              selectedShapes = shapes;
              isRandom = shapes.length == ShapeType.values.length;
            });
          },
          onRandomChanged: (random) {
            setState(() {
              isRandom = random;
            });
          },
        ),
        SizedBox(height: AppTokens.s6),
        PassingScoreSelector(
          selectedScore: passingScore,
          onScoreChanged: (score) {
            setState(() {
              passingScore = score;
            });
          },
        ),
        // Advanced settings
        AdvancedMissionSettingsWidget(
          key: _advancedKey,
          initialSkipAfterAttempts: _skipAfterAttempts,
          initialDisableSkip: _disableSkip,
          accentColor: AppColorsNew.missionShape,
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
