import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/presentation/widgets/alarm_card.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';

/// AlarmsPage displays the list of all alarms
/// Provides create, edit, toggle, duplicate, and delete operations
class AlarmsPage extends ConsumerWidget {
  const AlarmsPage({super.key});

  Future<void> _deleteAlarm(
    BuildContext context,
    WidgetRef ref,
    Alarm alarm,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Alarm?'),
        content: Text('Delete "${alarm.label}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${alarm.label} deleted')));
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error deleting alarm: $error')));
    }
  }

  Future<void> _duplicateAlarm(
    BuildContext context,
    WidgetRef ref,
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

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alarm duplicated')),
      );
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error duplicating alarm: $error')));
    }
  }

  Future<void> _toggleAlarm(
    BuildContext context,
    WidgetRef ref,
    Alarm alarm,
    bool enabled,
  ) async {
    try {
      await ref.read(alarmsProvider.notifier).toggleEnabled(alarm.id, enabled);
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error toggling alarm: $error')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alarmsAsync = ref.watch(alarmsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
        title: const Text('Alarms'),
      ),
      body: SafeArea(
        child: alarmsAsync.when(
          data: (alarms) {
            if (alarms.isEmpty) {
              return const Center(
                child: Text(
                  'No alarms yet\nTap + to create your first alarm',
                  style: TextStyle(fontSize: 18),
                  textAlign: TextAlign.center,
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: alarms.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final alarm = alarms[index];
                return AlarmCard(
                  alarm: alarm,
                  onTap: () => context.push('/alarms/edit/${alarm.id}'),
                  onToggle: (enabled) =>
                      _toggleAlarm(context, ref, alarm, enabled),
                  onDuplicate: () => _duplicateAlarm(context, ref, alarm),
                  onDelete: () => _deleteAlarm(context, ref, alarm),
                );
              },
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
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/alarms/create'),
        child: const Icon(Icons.add),
      ),
    );
  }
}
