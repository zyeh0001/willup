import 'package:flutter/material.dart';

import 'package:willup/core/services/app_blocker_channel.dart';
import 'package:willup/features/modes/domain/permission_snapshot.dart';
import 'package:willup/features/modes/presentation/app_blocker/permission_steps.dart';

Future<bool?> showAppBlockerPermissionFlow({
  required BuildContext context,
  required PermissionSnapshot initialSnapshot,
  required Future<PermissionRequestResult> Function(List<String>)
  requestPermissions,
  required Future<PermissionSnapshot> Function() loadPermissions,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      return FractionallySizedBox(
        heightFactor: 0.9,
        child: _AppBlockerPermissionFlow(
          initialSnapshot: initialSnapshot,
          requestPermissions: requestPermissions,
          loadPermissions: loadPermissions,
        ),
      );
    },
  );
}

class _AppBlockerPermissionFlow extends StatefulWidget {
  const _AppBlockerPermissionFlow({
    required this.initialSnapshot,
    required this.requestPermissions,
    required this.loadPermissions,
  });

  final PermissionSnapshot initialSnapshot;
  final Future<PermissionRequestResult> Function(List<String>)
  requestPermissions;
  final Future<PermissionSnapshot> Function() loadPermissions;

  @override
  State<_AppBlockerPermissionFlow> createState() =>
      _AppBlockerPermissionFlowState();
}

class _AppBlockerPermissionFlowState extends State<_AppBlockerPermissionFlow>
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
            child: ListView.separated(
              itemCount: defaultAppBlockerPermissionSteps.length,
              separatorBuilder: (context, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final step = defaultAppBlockerPermissionSteps[index];
                final granted = _granted.contains(step.key);
                final isCurrent = index == _currentIndex;
                return ListTile(
                  leading: Icon(
                    granted
                        ? Icons.check_circle
                        : isCurrent
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: granted
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outline,
                  ),
                  title: Text(step.title),
                  subtitle: Text(step.description),
                  trailing: granted
                      ? const Icon(Icons.check, color: Colors.green)
                      : isCurrent
                      ? ElevatedButton(
                          onPressed: _processing
                              ? null
                              : () => _request(step.key),
                          child: _processing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Grant'),
                        )
                      : const SizedBox.shrink(),
                );
              },
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
          FilledButton(
            onPressed:
                _granted.length == defaultAppBlockerPermissionSteps.length
                ? _handleDone
                : null,
            child: const Text('Done'),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  void _applySnapshot(PermissionSnapshot snapshot) {
    _granted
      ..clear()
      ..addAll(<String>[
        if (snapshot.usageAccessGranted) 'usage',
        if (snapshot.notificationListenerGranted) 'notification',
        if (snapshot.accessibilityGranted) 'accessibility',
      ]);
    _currentIndex = _nextIncompleteStepIndex();
  }

  Future<void> _request(String key) async {
    setState(() {
      _processing = true;
      _error = null;
    });
    try {
      final result = await widget.requestPermissions(<String>[key]);
      _snapshot = result.snapshot;
      if (result.missing.contains(key)) {
        _error = 'Looks like the permission is still disabled. Try again.';
      }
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
    for (var i = 0; i < defaultAppBlockerPermissionSteps.length; i++) {
      if (!_granted.contains(defaultAppBlockerPermissionSteps[i].key)) {
        return i;
      }
    }
    return defaultAppBlockerPermissionSteps.length - 1;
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
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _processing = false;
        _error ??= 'Unable to verify permissions. Try again.';
      });
    }
  }

  void _handleDone() {
    if (_dismissed) {
      return;
    }
    _dismissed = true;
    Navigator.of(context).pop(true);
  }

  void _closeIfComplete() {
    if (_dismissed) {
      return;
    }
    if (_granted.length == defaultAppBlockerPermissionSteps.length) {
      _handleDone();
    }
  }
}
