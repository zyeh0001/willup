/// Permission Wizard Widget
///
/// Generic permission setup wizard that can be used across different features.
/// Extracted from modes permission onboarding flow.
library;

import 'package:flutter/material.dart';
import 'package:willup/shared/permissions/models/permission_snapshot.dart';
import 'package:willup/shared/permissions/models/permission_step.dart';

/// Result of a permission request
class PermissionRequestResult {
  const PermissionRequestResult({
    required this.snapshot,
    required this.missing,
  });

  /// Updated permission snapshot after request
  final PermissionSnapshot snapshot;

  /// List of permission keys that are still missing/denied
  final List<String> missing;
}

/// Show permission wizard as a bottom sheet
///
/// Returns true if all permissions were granted, false if dismissed
Future<bool?> showPermissionWizard({
  required BuildContext context,
  required List<PermissionStep> steps,
  required PermissionSnapshot initialSnapshot,
  required Future<PermissionRequestResult> Function(List<String> keys)
  requestPermissions,
  required Future<PermissionSnapshot> Function() loadPermissions,
  VoidCallback? onComplete,
  bool dismissible = true,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    isDismissible: dismissible,
    enableDrag: dismissible,
    builder: (context) {
      return FractionallySizedBox(
        heightFactor: 0.9,
        child: _PermissionWizard(
          steps: steps,
          initialSnapshot: initialSnapshot,
          requestPermissions: requestPermissions,
          loadPermissions: loadPermissions,
          onComplete: onComplete,
          dismissible: dismissible,
        ),
      );
    },
  );
}

/// Permission wizard widget (private - only use via showPermissionWizard)
///
/// Generic widget for setting up permissions across different features.
class _PermissionWizard extends StatefulWidget {
  const _PermissionWizard({
    super.key,
    required this.steps,
    required this.initialSnapshot,
    required this.requestPermissions,
    required this.loadPermissions,
    this.onComplete,
    this.dismissible = true,
  });

  /// List of permission steps to display
  final List<PermissionStep> steps;

  /// Initial permission snapshot
  final PermissionSnapshot initialSnapshot;

  /// Function to request specific permissions by key
  final Future<PermissionRequestResult> Function(List<String> keys)
  requestPermissions;

  /// Function to reload permission snapshot (e.g., after returning from settings)
  final Future<PermissionSnapshot> Function() loadPermissions;

  /// Called when all permissions are granted
  final VoidCallback? onComplete;

  /// Whether the wizard can be dismissed without completing
  final bool dismissible;

  @override
  State<_PermissionWizard> createState() => _PermissionWizardState();
}

class _PermissionWizardState extends State<_PermissionWizard>
    with WidgetsBindingObserver {
  final Set<String> _granted = <String>{};
  int _currentIndex = 0;
  bool _processing = false;
  String? _error;
  late PermissionSnapshot _snapshot;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _snapshot = widget.initialSnapshot;
    _applySnapshot(_snapshot);
    _closeIfComplete();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshSnapshot();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          MediaQuery.of(context).viewInsets +
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Grant permissions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Builder(
              builder: (context) {
                // Sort steps: granted permissions first, then ungranted permissions
                final sortedSteps = [...widget.steps];
                sortedSteps.sort((a, b) {
                  final aGranted = _granted.contains(a.key);
                  final bGranted = _granted.contains(b.key);

                  // Granted permissions come first
                  if (aGranted && !bGranted) return -1;
                  if (!aGranted && bGranted) return 1;

                  // Keep original order within same status
                  return widget.steps
                      .indexOf(a)
                      .compareTo(widget.steps.indexOf(b));
                });

                return ListView.separated(
                  itemCount: sortedSteps.length,
                  separatorBuilder: (context, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final step = sortedSteps[index];
                    final granted = _granted.contains(step.key);
                    final originalIndex = widget.steps.indexOf(step);
                    final isCurrent = originalIndex == _currentIndex;

                    final theme = Theme.of(context);
                    final bullet = granted ? '◉' : '○';
                    final bulletColor = granted
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant;
                    final titleStyle = isCurrent && !granted
                        ? theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          )
                        : theme.textTheme.titleMedium;
                    final descriptionStyle = theme.textTheme.bodySmall;
                    final bool isCurrentProcessing = _processing && isCurrent;

                    Widget trailing;
                    if (granted) {
                      trailing = Text(
                        '√',
                        style: TextStyle(
                          fontSize: 24,
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    } else {
                      trailing = ElevatedButton(
                        onPressed: (_processing || !isCurrent)
                            ? null
                            : () => _request(step.key),
                        child: isCurrentProcessing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Grant'),
                      );
                    }

                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: theme.colorScheme.surfaceVariant.withOpacity(
                          0.2,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bullet,
                            style: TextStyle(
                              fontSize: 28,
                              height: 1.1,
                              color: bulletColor,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(step.title, style: titleStyle),
                                const SizedBox(height: 6),
                                Text(step.description, style: descriptionStyle),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 96,
                            child: Align(
                              alignment: Alignment.topRight,
                              child: trailing,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 12),
              child: Text(
                _error!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  void _applySnapshot(PermissionSnapshot snapshot) {
    _granted
      ..clear()
      ..addAll(
        snapshot.granted.entries
            .where((entry) => entry.value)
            .map((entry) => entry.key),
      );
    _currentIndex = _nextIncompleteStepIndex();
  }

  Future<void> _request(String key) async {
    setState(() {
      _processing = true;
      _error = null;
    });
    try {
      final result = await widget.requestPermissions([key]);
      _snapshot = result.snapshot;
      // Don't show error immediately - the user needs time to grant permission in settings
      // Error will be shown on refresh if still missing after user returns
    } catch (error) {
      _error = 'Failed to open settings. Please try again.';
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _processing = false;
      _currentIndex = _nextIncompleteStepIndex();
    });
    await _refreshSnapshot();
  }

  int _nextIncompleteStepIndex() {
    for (var i = 0; i < widget.steps.length; i++) {
      if (!_granted.contains(widget.steps[i].key)) {
        return i;
      }
    }
    return widget.steps.length - 1;
  }

  Future<void> _refreshSnapshot() async {
    try {
      final snapshot = await widget.loadPermissions();
      if (!mounted) {
        return;
      }
      setState(() {
        _snapshot = snapshot;
        _applySnapshot(_snapshot);
        _processing = false;
      });
      _closeIfComplete();
    } catch (e) {
      if (!mounted) {
        return;
      }
      // Log error for debugging but don't show to user - it's normal for permissions
      // to still be missing if user didn't grant them in settings
      print('[PermissionWizard] Error refreshing permissions: $e');
      setState(() {
        _processing = false;
      });
    }
  }

  void _handleDone() {
    if (_dismissed) {
      return;
    }
    _dismissed = true;
    widget.onComplete?.call();
    Navigator.of(context).pop(true);
  }

  void _closeIfComplete() {
    if (_dismissed) {
      return;
    }
    if (_granted.length == widget.steps.length) {
      _handleDone();
    }
  }
}
