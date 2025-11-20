import 'package:flutter/material.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/missions/presentation/widgets/mission_configuration_widgets.dart';
import 'package:willup/features/missions/presentation/widgets/mission_detail_modal.dart';
import 'package:willup/shared/utils/snackbar_utils.dart';

/// Defines mission variants supported by the experience.
enum MissionKind { selfie, photo, repeatSentence, shake }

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
    color: AppColors.missionSelfie,
    status: 'Available',
  ),
  MissionDefinition(
    kind: MissionKind.photo,
    icon: Icons.camera_alt,
    exampleIcon: Icons.photo_camera,
    title: 'Photo',
    modalTitle: 'Mirror Photo Challenge',
    description: 'Take a photo in front of a mirror',
    color: AppColors.missionPhoto,
    status: 'Available',
  ),
  MissionDefinition(
    kind: MissionKind.repeatSentence,
    icon: Icons.mic,
    exampleIcon: Icons.record_voice_over,
    title: 'Repeat Sentence',
    modalTitle: 'Speak the Sentence',
    description: 'Record yourself repeating a motivational sentence',
    color: AppColors.missionRepeat,
    status: 'Available',
  ),
  MissionDefinition(
    kind: MissionKind.shake,
    icon: Icons.phone_android,
    exampleIcon: Icons.vibration,
    title: 'Shake Phone',
    modalTitle: 'Shake to Wake',
    description: 'Shake your phone to get your blood pumping',
    color: AppColors.missionShake,
    status: 'Available',
  ),
];

MissionDefinition? missionDefinitionFromRequirement(
  MissionRequirement requirement,
) {
  final kind = requirement.map(
    selfie: (_) => MissionKind.selfie,
    voice: (_) => MissionKind.repeatSentence,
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

  Widget? configurationWidget;
  switch (mission.kind) {
    case MissionKind.selfie:
      configurationWidget = SelfieConfigurationWidget(
        key: selfieKey,
        initialRequireMirror: initialMission?.maybeMap(
          selfie: (mission) => mission.requireMirror,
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
    case MissionKind.photo:
    case MissionKind.repeatSentence:
      configurationWidget = null;
      break;
  }

  MissionRequirement? buildRequirement() {
    switch (mission.kind) {
      case MissionKind.selfie:
        final requireMirror = selfieKey.currentState?.requireMirror ?? false;
        return MissionRequirement.selfie(requireMirror: requireMirror);
      case MissionKind.shake:
        final count = shakeKey.currentState?.shakeCount ?? 20;
        return MissionRequirement.shake(targetCount: count);
      case MissionKind.photo:
      case MissionKind.repeatSentence:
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
      case MissionKind.photo:
      case MissionKind.repeatSentence:
        return null;
    }
  }

  Future<void> handleTryOut(BuildContext sheetContext) async {
    final requirement = buildRequirement();
    if (requirement == null) {
      showReplacingSnackBar(
        context,
        SnackBar(content: Text('${mission.title} preview not yet implemented')),
      );
      return;
    }

    if (onTryOut == null) {
      showReplacingSnackBar(
        context,
        const SnackBar(content: Text('Preview not available right now')),
      );
      return;
    }

    Navigator.of(sheetContext).pop();
    await onTryOut(requirement);
  }

  void handleSave(BuildContext sheetContext) {
    final requirement = buildRequirement();
    if (requirement == null) {
      showReplacingSnackBar(
        context,
        SnackBar(content: Text('${mission.title} mission not yet available')),
      );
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
