import 'dart:async';

import 'package:flutter/material.dart';

import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/core/services/app_blocker_channel.dart';
import 'package:willup/features/modes/data/app_blocker_store.dart';
import 'package:willup/features/modes/domain/app_blocker_session_manager.dart';
import 'package:willup/features/modes/domain/permission_snapshot.dart';
import 'package:willup/features/modes/presentation/app_blocker/permission_steps.dart';

Future<bool?> showAppBlockerSetupWizard(BuildContext context) {
  return Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => const AppBlockerSetupWizard(),
      fullscreenDialog: true,
    ),
  );
}

class AppBlockerSetupWizard extends StatefulWidget {
  const AppBlockerSetupWizard({super.key});

  @override
  State<AppBlockerSetupWizard> createState() => _AppBlockerSetupWizardState();
}

class _AppBlockerSetupWizardState extends State<AppBlockerSetupWizard>
    with WidgetsBindingObserver {
  final AppBlockerSessionManager _sessionManager = AppBlockerSessionManager();
  final Set<String> _granted = <String>{};
  bool _loading = true;
  bool _processing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  Future<void> _load() async {
    try {
      final snapshot = await _sessionManager.checkPermissions();
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _applySnapshot(snapshot);
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = 'Unable to read permission status. Try again later.';
      });
    }
  }

  @override
  void dispose() {
    unawaited(_sessionManager.dispose());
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
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Setup App Blocker')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'Grant permissions so WillUp can block apps and websites even in split-screen or pop-up views.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppTokens.s4),
                  Expanded(
                    child: ListView.separated(
                      itemCount: defaultAppBlockerPermissionSteps.length,
                      separatorBuilder: (context, _) =>
                          const SizedBox(height: AppTokens.s3),
                      itemBuilder: (context, index) {
                        final step = defaultAppBlockerPermissionSteps[index];
                        final granted = _granted.contains(step.key);
                        final isCurrent = !granted && _granted.length == index;
                        return Card(
                          child: ListTile(
                            title: Text(step.title),
                            subtitle: Text(step.description),
                            leading: Icon(
                              granted
                                  ? Icons.check_circle
                                  : isCurrent
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              color: granted
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outline,
                            ),
                            trailing: granted
                                ? const Icon(Icons.check, color: Colors.green)
                                : ElevatedButton(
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
                                  ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  SafeArea(
                    top: false,
                    child: FilledButton.icon(
                      onPressed:
                          _granted.length ==
                              defaultAppBlockerPermissionSteps.length
                          ? _complete
                          : null,
                      icon: const Icon(Icons.check),
                      label: const Text('Finish'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Future<void> _request(String key) async {
    setState(() {
      _processing = true;
      _error = null;
    });
    try {
      final PermissionRequestResult result = await _sessionManager
          .requestPermissions(<String>[key]);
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
    });
    await _refreshSnapshot();
  }

  void _applySnapshot(PermissionSnapshot snapshot) {
    _granted
      ..clear()
      ..addAll(<String>[
        if (snapshot.usageAccessGranted) 'usage',
        if (snapshot.notificationListenerGranted) 'notification',
        if (snapshot.accessibilityGranted) 'accessibility',
      ]);
  }

  Future<void> _complete() async {
    await AppBlockerStore.instance.setPermissionsOnboarded(true);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(true);
  }

  Future<void> _refreshSnapshot() async {
    try {
      final snapshot = await _sessionManager.checkPermissions();
      if (!mounted) {
        return;
      }
      setState(() {
        _applySnapshot(snapshot);
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error ??= 'Unable to verify permissions. Try again.';
      });
    }
  }
}
