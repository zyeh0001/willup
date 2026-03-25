import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/core/services/full_screen_permission_service.dart';
import 'package:willup/core/services/native_alarm_service.dart';
import 'package:willup/features/alarm/extensions/alarm_id_extension.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/presentation/widgets/alarm_card.dart';
import 'package:willup/features/alarm/presentation/widgets/next_alarm_countdown.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/shared/permissions/helpers/sequential_permission_flow.dart';
import 'package:willup/shared/widgets/confirmation_dialog.dart';
import 'package:willup/shared/widgets/empty_state_widget.dart';
import 'package:willup/shared/widgets/full_screen_permission_banner.dart';
import 'package:willup/shared/utils/snackbar_utils.dart';

/// AlarmsPage displays the list of all alarms
/// Provides create, edit, toggle, duplicate, and delete operations
class AlarmsPage extends ConsumerStatefulWidget {
  const AlarmsPage({super.key});

  @override
  ConsumerState<AlarmsPage> createState() => _AlarmsPageState();
}

class _AlarmsPageState extends ConsumerState<AlarmsPage> {
  @override
  void initState() {
    super.initState();
    // Check full-screen permission once on mount (TODO: Remove when onboarding implemented)
    Future.microtask(() async {
      final service = ref.read(fullScreenPermissionServiceProvider);
      final hasPermission = await service.checkFullScreenPermission();
      ref.read(hasFullScreenPermissionProvider.notifier).update(hasPermission);
    });
  }

  Future<void> _deleteAlarm(BuildContext context, Alarm alarm) async {
    // Check if alarm is in progress (ringing, mission active, or snoozed)
    final isInProgress = await _isAlarmInProgress(alarm);
    if (!context.mounted) {
      return;
    }
    if (isInProgress) {
      showSnackBar(context, 'Cannot delete alarm while it is in progress');
      return;
    }

    final hasLabel = alarm.label.trim().isNotEmpty;
    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Delete Alarm?',
      message: hasLabel
          ? 'Delete "${alarm.label}"? This cannot be undone.'
          : 'Delete alarm? This cannot be undone.',
      confirmText: 'Delete',
      isDestructive: true,
    );

    if (confirmed != true) {
      return;
    }

    try {
      await ref.read(alarmsProvider.notifier).delete(alarm.id);
      if (!context.mounted) {
        return;
      }
      final deletedName = hasLabel ? alarm.label : 'Alarm';
      showSnackBar(context, '$deletedName deleted');
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      showSnackBar(context, 'Error deleting alarm: $error');
    }
  }

  Future<void> _duplicateAlarm(BuildContext context, Alarm alarm) async {
    try {
      // Create a duplicate with a new ID and current timestamps
      final duplicatedAlarm = alarm.copyWith(
        id: const Uuid().v4(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await ref.read(alarmsProvider.notifier).upsert(duplicatedAlarm);

      if (!context.mounted) {
        return;
      }

      showSnackBar(context, 'Alarm duplicated');
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      showSnackBar(context, 'Error duplicating alarm: $error');
    }
  }

  Future<void> _toggleAlarm(
    BuildContext context,
    Alarm alarm,
    bool enabled,
  ) async {
    try {
      if (!enabled) {
        final isInProgress = await _isAlarmInProgress(alarm);
        if (!context.mounted) {
          return;
        }
        if (isInProgress) {
          await showConfirmationDialog(
            context: context,
            title: 'Alarm In Progress',
            message:
                'This alarm is currently active. Please dismiss it before turning it off.',
            confirmText: 'OK',
            showCancelButton: false,
          );
          return;
        }
      } else {
        // When enabling an alarm, check permissions first
        final hasPermissions = await ensurePermissions(
          context: context,
          ref: ref,
          permissionKeys: PermissionKeys.basicAlarmPermissions,
        );

        if (!hasPermissions) {
          // User declined permissions - cannot enable alarm
          return;
        }

        if (!context.mounted) {
          return;
        }
      }
      await ref.read(alarmsProvider.notifier).toggleEnabled(alarm.id, enabled);
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      showSnackBar(context, 'Error toggling alarm: $error');
    }
  }

  Future<void> _onAlarmTap(BuildContext context, Alarm alarm) async {
    final activeId = await NativeAlarmService.getActiveAlarmId();
    final activeMissionId = await NativeAlarmService.getActiveMissionId();
    final snoozeUuid = await NativeAlarmService.getSnoozeUuid();
    if (!context.mounted) {
      return;
    }

    final now = DateTime.now();
    final isActive = activeId != -1 && alarm.nativeId == activeId;
    final isMissionActive =
        activeMissionId != -1 && alarm.nativeId == activeMissionId;
    final isPendingSnooze =
        alarm.currentSnoozeCount > 0 &&
        alarm.nextTriggerAtLocal != null &&
        alarm.nextTriggerAtLocal!.isAfter(now);
    // Check if this alarm has active snooze state in native
    final isSnoozeActive = snoozeUuid == alarm.id;

    // If alarm is actively ringing, block editing
    if (isActive) {
      await showConfirmationDialog(
        context: context,
        title: 'Alarm In Progress',
        message:
            'This alarm is currently active. Please dismiss it before editing.',
        confirmText: 'OK',
        showCancelButton: false,
      );
      return;
    }

    // If alarm is in-progress (snoozed or mission active but not ringing),
    // allow early wake by clearing stale states and navigating to ringing screen
    if (isPendingSnooze || isMissionActive || isSnoozeActive) {
      // Clear stale states before navigating to allow fresh mission start
      await NativeAlarmService.clearSnoozeActive(nativeId: alarm.nativeId);
      await NativeAlarmService.cancelMissionTimeout(alarm.id);
      await NativeAlarmService.clearMissionActive(alarmId: alarm.id);

      if (!context.mounted) {
        return;
      }
      context.push('/alarm-ringing?alarmId=${alarm.id}');
      return;
    }

    context.push('/alarms/edit/${alarm.id}');
  }

  Future<bool> _isAlarmInProgress(Alarm alarm) async {
    final activeId = await NativeAlarmService.getActiveAlarmId();
    final activeMissionId = await NativeAlarmService.getActiveMissionId();
    return _isAlarmInProgressNow(
      alarm,
      activeId,
      activeMissionId,
      DateTime.now(),
    );
  }

  bool _isAlarmInProgressNow(
    Alarm alarm,
    int activeId,
    int activeMissionId,
    DateTime now,
  ) {
    final isActive = activeId != -1 && alarm.nativeId == activeId;
    final isMissionActive =
        activeMissionId != -1 && alarm.nativeId == activeMissionId;
    final isPendingSnooze =
        alarm.currentSnoozeCount > 0 &&
        alarm.nextTriggerAtLocal != null &&
        alarm.nextTriggerAtLocal!.isAfter(now);

    return isActive || isMissionActive || isPendingSnooze;
  }

  @override
  Widget build(BuildContext context) {
    final alarmsAsync = ref.watch(alarmsProvider);
    final hasFullScreenPermission = ref.watch(hasFullScreenPermissionProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Alarms')),
      body: SafeArea(
        child: _buildAlarmsList(context, alarmsAsync, hasFullScreenPermission),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'alarms_fab',
        onPressed: () => context.push('/alarms/create'),
        child: const Icon(Icons.add),
      ),
    );
  }

  /// Build alarms list
  Widget _buildAlarmsList(
    BuildContext context,
    AsyncValue alarmsAsync,
    bool hasFullScreenPermission,
  ) {
    return alarmsAsync.when(
      data: (alarms) {
        return FutureBuilder<List<int>>(
          future: Future.wait([
            NativeAlarmService.getActiveAlarmId(),
            NativeAlarmService.getActiveMissionId(),
          ]),
          builder: (context, snapshot) {
            final activeId = snapshot.data?.first ?? -1;
            final activeMissionId =
                snapshot.data != null && snapshot.data!.length > 1
                ? snapshot.data![1]
                : -1;
            final now = DateTime.now();
            // Build the list of widgets
            final List<Widget> children = [];

            // Add permission banner if missing (TODO: Remove when onboarding implemented)
            if (!hasFullScreenPermission) {
              children.add(
                Padding(
                  padding: EdgeInsets.only(bottom: AppTokens.s4),
                  child: FullScreenPermissionBanner(
                    onRequestPermission: () async {
                      final service = ref.read(
                        fullScreenPermissionServiceProvider,
                      );
                      await service.requestFullScreenPermission();
                      // Re-check permission after returning from settings
                      final hasPermission = await service
                          .checkFullScreenPermission();
                      ref
                          .read(hasFullScreenPermissionProvider.notifier)
                          .update(hasPermission);
                    },
                  ),
                ),
              );
            }

            // Add alarm cards
            if (alarms.isEmpty) {
              // If no alarms and banner is showing, show minimal empty state
              if (children.isEmpty) {
                return const Center(
                  child: EmptyStateWidget(
                    message: 'No alarms yet\nTap + to create your first alarm',
                  ),
                );
              } else {
                // Banner is showing, add empty state below it
                children.add(
                  const Expanded(
                    child: Center(
                      child: EmptyStateWidget(
                        message:
                            'No alarms yet\nTap + to create your first alarm',
                      ),
                    ),
                  ),
                );
                return Padding(
                  padding: AppTokens.paddingCard,
                  child: Column(children: children),
                );
              }
            }

            // Add next alarm countdown
            children.add(const NextAlarmCountdown());

            // Add alarm cards to children
            for (var i = 0; i < alarms.length; i++) {
              final alarm = alarms[i];
              final isInProgress = _isAlarmInProgressNow(
                alarm,
                activeId,
                activeMissionId,
                now,
              );
              children.add(
                AlarmCard(
                  alarm: alarm,
                  isInProgress: isInProgress,
                  onTap: () => _onAlarmTap(context, alarm),
                  onToggle: (enabled) => _toggleAlarm(context, alarm, enabled),
                  onDuplicate: () => _duplicateAlarm(context, alarm),
                  onDelete: () => _deleteAlarm(context, alarm),
                ),
              );
              if (i < alarms.length - 1) {
                children.add(SizedBox(height: AppTokens.s3));
              }
            }

            return ListView(padding: AppTokens.paddingCard, children: children);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: AppTokens.s8,
              color: AppColorsNew.destructive,
            ),
            SizedBox(height: AppTokens.s4),
            Text(
              'Error loading alarms',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            SizedBox(height: AppTokens.s2),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            SizedBox(height: AppTokens.s4),
            ElevatedButton(
              onPressed: () => ref.read(alarmsProvider.notifier).refresh(),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
