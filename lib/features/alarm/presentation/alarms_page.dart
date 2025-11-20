import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/core/permissions/permission_provider.dart';
import 'package:willup/core/services/full_screen_permission_service.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/presentation/widgets/alarm_card.dart';
import 'package:willup/features/alarm/providers/alarm_permissions_provider.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/shared/permissions/widgets/permission_wizard.dart';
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

  Future<void> _deleteAlarm(
    BuildContext context,
    Alarm alarm,
  ) async {
    final hasLabel = alarm.label.trim().isNotEmpty;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Alarm?'),
        content: Text(
          hasLabel
              ? 'Delete "${alarm.label}"? This cannot be undone.'
              : 'Delete alarm? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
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
      showReplacingSnackBar(
        context,
        SnackBar(content: Text('$deletedName deleted')),
      );
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      showReplacingSnackBar(
        context,
        SnackBar(content: Text('Error deleting alarm: $error')),
      );
    }
  }

  Future<void> _duplicateAlarm(
    BuildContext context,
    Alarm alarm,
  ) async {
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

      showReplacingSnackBar(
        context,
        const SnackBar(content: Text('Alarm duplicated')),
      );
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      showReplacingSnackBar(
        context,
        SnackBar(content: Text('Error duplicating alarm: $error')),
      );
    }
  }

  Future<void> _toggleAlarm(
    BuildContext context,
    Alarm alarm,
    bool enabled,
  ) async {
    try {
      await ref.read(alarmsProvider.notifier).toggleEnabled(alarm.id, enabled);
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      showReplacingSnackBar(
        context,
        SnackBar(content: Text('Error toggling alarm: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final alarmsAsync = ref.watch(alarmsProvider);
    final permissionsAsync = ref.watch(hasAllAlarmPermissionsProvider);
    final onboardingCompletedAsync =
        ref.watch(alarmPermissionOnboardingCompletedProvider);
    final hasFullScreenPermission = ref.watch(hasFullScreenPermissionProvider);

    // Determine if we should show FAB (only when showing alarms list)
    final shouldShowFab = permissionsAsync.maybeWhen(
      data: (hasAllPermissions) => hasAllPermissions,
      orElse: () => false,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alarms'),
      ),
      body: SafeArea(
        child: permissionsAsync.when(
          data: (hasAllPermissions) {
            return onboardingCompletedAsync.when(
              data: (onboardingCompleted) {
                // If permissions missing and onboarding not completed, show setup screen
                if (!hasAllPermissions && !onboardingCompleted) {
                  return _buildPermissionSetup(context);
                }

                // If permissions revoked after onboarding, show setup screen again (FR-017)
                if (!hasAllPermissions && onboardingCompleted) {
                  return _buildPermissionSetup(context);
                }

                // All permissions granted or user skipped - show alarms list
                return _buildAlarmsList(
                  context,
                  alarmsAsync,
                  hasFullScreenPermission,
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) =>
                  const Center(child: CircularProgressIndicator()),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) =>
              const Center(child: CircularProgressIndicator()),
        ),
      ),
      floatingActionButton: shouldShowFab
          ? FloatingActionButton(
              heroTag: 'alarms_fab',
              onPressed: () => _onCreateAlarmTap(context),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  /// Handle create alarm button tap (check permissions first)
  Future<void> _onCreateAlarmTap(BuildContext context) async {
    if (!context.mounted) return;

    final hasAllPermissions =
        await ref.read(hasAllAlarmPermissionsProvider.future);

    if (!hasAllPermissions) {
      if (!context.mounted) return;

      // Load initial permission snapshot
      final service = ref.read(permissionServiceProvider);
      final initialSnapshot = await service.checkPermissions(
        PermissionKeys.basicAlarmPermissions,
      );

      if (!context.mounted) return;

      // Show permission wizard before allowing alarm creation (FR-012)
      final granted = await showPermissionWizard(
        context: context,
        steps: service.basicAlarmPermissionSteps,
        initialSnapshot: initialSnapshot,
        requestPermissions: (keys) async {
          return await service.requestPermissions(keys);
        },
        loadPermissions: () async {
          return await service.checkPermissions(
            PermissionKeys.basicAlarmPermissions,
          );
        },
        onComplete: () async {
          await service.setFeatureOnboarded('alarm');
        },
        dismissible: true,
      );

      if (granted != true) {
        return; // User canceled
      }

      // Refresh permission state
      ref.invalidate(hasAllAlarmPermissionsProvider);
      ref.invalidate(alarmPermissionsSnapshotProvider);
    }

    if (!context.mounted) return;
    context.push('/alarms/create');
  }

  /// Build permission setup screen (shows button to open modal)
  Widget _buildPermissionSetup(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.notifications_active_outlined,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Permissions Required',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'WillUp needs certain permissions to trigger alarms and run missions.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: () => _showPermissionModal(context),
              icon: const Icon(Icons.security),
              label: const Text('Setup Permissions'),
            ),
          ],
        ),
      ),
    );
  }

  /// Show permission wizard modal
  Future<void> _showPermissionModal(BuildContext context) async {
    final service = ref.read(permissionServiceProvider);
    final initialSnapshot = await service.checkPermissions(
      PermissionKeys.basicAlarmPermissions,
    );

    if (!context.mounted) return;

    final granted = await showPermissionWizard(
      context: context,
      steps: service.basicAlarmPermissionSteps,
      initialSnapshot: initialSnapshot,
      requestPermissions: (keys) async {
        return await service.requestPermissions(keys);
      },
      loadPermissions: () async {
        return await service.checkPermissions(
          PermissionKeys.basicAlarmPermissions,
        );
      },
      onComplete: () async {
        await service.setFeatureOnboarded('alarm');
      },
      dismissible: true, // Allow skip per FR-006
    );

    if (granted == true) {
      // Refresh providers after successful completion
      ref.invalidate(hasAllAlarmPermissionsProvider);
      ref.invalidate(alarmPermissionOnboardingCompletedProvider);
      ref.invalidate(alarmPermissionsSnapshotProvider);
    }
  }

  /// Build alarms list
  Widget _buildAlarmsList(
    BuildContext context,
    AsyncValue alarmsAsync,
    bool hasFullScreenPermission,
  ) {
    return alarmsAsync.when(
          data: (alarms) {
            // Build the list of widgets
            final List<Widget> children = [];

            // Add permission banner if missing (TODO: Remove when onboarding implemented)
            if (!hasFullScreenPermission) {
              children.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: FullScreenPermissionBanner(
                    onRequestPermission: () async {
                      final service = ref.read(fullScreenPermissionServiceProvider);
                      await service.requestFullScreenPermission();
                      // Re-check permission after returning from settings
                      final hasPermission = await service.checkFullScreenPermission();
                      ref.read(hasFullScreenPermissionProvider.notifier).update(hasPermission);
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
                  child: Text(
                    'No alarms yet\nTap + to create your first alarm',
                    style: TextStyle(fontSize: 18),
                    textAlign: TextAlign.center,
                  ),
                );
              } else {
                // Banner is showing, add empty state below it
                children.add(
                  const Expanded(
                    child: Center(
                      child: Text(
                        'No alarms yet\nTap + to create your first alarm',
                        style: TextStyle(fontSize: 18),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                );
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: children),
                );
              }
            }

            // Add alarm cards to children
            for (var i = 0; i < alarms.length; i++) {
              final alarm = alarms[i];
              children.add(
                AlarmCard(
                  alarm: alarm,
                  onTap: () => context.push('/alarms/edit/${alarm.id}'),
                  onToggle: (enabled) =>
                      _toggleAlarm(context, alarm, enabled),
                  onDuplicate: () => _duplicateAlarm(context, alarm),
                  onDelete: () => _deleteAlarm(context, alarm),
                ),
              );
              if (i < alarms.length - 1) {
                children.add(const SizedBox(height: 12));
              }
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: children,
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                Text(
                  'Error loading alarms',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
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
