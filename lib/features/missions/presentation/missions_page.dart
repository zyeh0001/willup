import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/missions/presentation/widgets/mission_card.dart';
import 'package:willup/features/missions/presentation/widgets/mission_configuration_sheet.dart';
import 'package:willup/shared/utils/snackbar_utils.dart';
import 'package:willup/shared/utils/snackbar_utils.dart';

/// MissionsPage displays the list of available missions
/// Shows mission types and allows users to explore mission details
///
/// When [selectionMode] is true, shows "SAVE" button instead of showing modal
/// and returns the selected mission data when user confirms
class MissionsPage extends ConsumerStatefulWidget {
  const MissionsPage({
    super.key,
    this.selectionMode = false,
    this.initialMission,
  });

  final bool selectionMode;
  final MissionRequirement? initialMission;

  @override
  ConsumerState<MissionsPage> createState() => _MissionsPageState();
}

class _MissionsPageState extends ConsumerState<MissionsPage> {
  bool _initialMissionHandled = false;

  @override
  void initState() {
    super.initState();
    if (widget.selectionMode && widget.initialMission != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _initialMissionHandled) return;
        _initialMissionHandled = true;
        final missionInfo = _missionInfoForRequirement(widget.initialMission!);
        if (missionInfo != null) {
          _onMissionTap(missionInfo, initialMission: widget.initialMission);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (widget.selectionMode) {
              Navigator.pop(context);
            } else {
              context.go('/alarms');
            }
          },
        ),
        title: Text(
          widget.selectionMode ? 'Select a mission' : 'Choose a mission',
        ),
      ),
      body: SafeArea(child: _buildMissionsList(context)),
    );
  }

  /// Build missions list
  Widget _buildMissionsList(BuildContext context) {
    final missions = missionCatalog;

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
          onTap: () => _onMissionTap(mission),
        );
      },
    );
  }

  MissionDefinition? _missionInfoForRequirement(
    MissionRequirement requirement,
  ) {
    return missionDefinitionFromRequirement(requirement);
  }

  /// Handle mission card tap - show detail modal for all missions
  Future<void> _onMissionTap(
    MissionDefinition mission, {
    MissionRequirement? initialMission,
  }) async {
    final result = await showMissionConfigurationSheet(
      context: context,
      mission: mission,
      initialMission: initialMission,
      onTryOut: (requirement) async {
        await context.push(
          '/missions/preview',
          extra: {'alarmId': 'preview', 'missionRequirement': requirement},
        );
      },
      showSaveButton: widget.selectionMode,
    );

    if (!mounted || result == null) return;

    if (widget.selectionMode) {
      Navigator.pop(context, result);
    } else {
      showReplacingSnackBar(
        context,
        SnackBar(content: Text('${mission.title} mission saved!')),
      );
    }
  }
}
