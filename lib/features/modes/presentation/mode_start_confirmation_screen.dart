import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_schedule_coordinator.dart';
import 'package:willup/features/modes/domain/mode_start_service.dart';
import 'package:willup/features/modes/domain/mode_session_controller.dart';
import 'package:willup/core/services/mode_schedule_native_service.dart';
import 'package:willup/features/modes/presentation/widgets/mode_start_confirmation_dialog.dart';

enum ModeConflictType { none, nonStrict, strict }

class ModeStartConfirmationScreen extends ConsumerStatefulWidget {
  const ModeStartConfirmationScreen({
    super.key,
    this.modeId,
    this.autoStart = false,
    this.conflict = ModeConflictType.none,
    this.activeModeId,
    this.skipOnly = false,
  });

  final String? modeId;
  final bool autoStart;
  final ModeConflictType conflict;
  final String? activeModeId;
  final bool skipOnly;

  @override
  ConsumerState<ModeStartConfirmationScreen> createState() =>
      _ModeStartConfirmationScreenState();
}

class _ModeStartConfirmationScreenState
    extends ConsumerState<ModeStartConfirmationScreen> {
  Mode? _mode;
  Mode? _activeMode;
  bool _dialogShown = false;
  bool _starting = false;
  ModeConflictType _conflict = ModeConflictType.none;
  String? _activeModeId;
  late final bool _skipOnly;

  @override
  void initState() {
    super.initState();
    _conflict = widget.conflict;
    _activeModeId = widget.activeModeId;
    _skipOnly = widget.skipOnly;
    _loadMode();
  }

  Future<void> _loadMode() async {
    await ModesRepository.instance.init();
    _hydrateActiveMode();
    final modeId = widget.modeId;
    if (modeId == null) {
      _showMissingModeMessage();
      return;
    }
    final mode = ModesRepository.instance.getById(modeId);
    setState(() {
      _mode = mode;
    });
    if (mode != null) {
      await ModeScheduleCoordinator.instance.syncMode(mode);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleFlow(mode);
    });
  }

  void _hydrateActiveMode() {
    final controllerState = ref.read(modeSessionControllerProvider);
    final repository = ModesRepository.instance;
    _activeModeId ??= controllerState.active?.modeId;
    _activeMode = _activeModeId != null
        ? repository.getById(_activeModeId!)
        : controllerState.mode;
    if (controllerState.active != null &&
        controllerState.active!.strictMode &&
        _conflict == ModeConflictType.none) {
      _conflict = ModeConflictType.strict;
    } else if (controllerState.active != null &&
        !controllerState.active!.strictMode &&
        _conflict == ModeConflictType.none) {
      _conflict = ModeConflictType.nonStrict;
    }
  }

  void _handleFlow(Mode? mode) {
    if (!mounted) {
      return;
    }
    if (mode == null) {
      _showMissingModeMessage();
      return;
    }
    if (_skipOnly) {
      unawaited(_dismissNotification());
      _close();
      return;
    }
    if (widget.autoStart) {
      unawaited(_handleAutoStart(mode));
      return;
    }
    if (_dialogShown) {
      return;
    }
    _dialogShown = true;
    ModeStartConfirmationDialog.show(
      context: context,
      mode: mode,
      variant: _dialogVariant(),
      activeModeName: _activeMode?.name,
    ).then((confirmed) async {
      if (!mounted) {
        return;
      }
      await _handleDialogResult(mode, confirmed == true);
    });
  }

  Future<void> _startMode(Mode mode) async {
    if (_starting) {
      return;
    }
    setState(() {
      _starting = true;
    });
    await _dismissNotification();
    final result = await ModeStartService.startMode(mode: mode, ref: ref);
    if (!mounted) {
      return;
    }
    setState(() {
      _starting = false;
    });
    if (result.started) {
      final uri = Uri(
        path: '/modes/session',
        queryParameters: <String, String>{
          'modeId': mode.id,
          'source': 'intercept',
        },
      );
      context.go(uri.toString());
      return;
    }
    if (result.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.errorMessage!)),
      );
    }
    _close();
  }

  Future<void> _switchToScheduledMode(Mode mode) async {
    final controller = ref.read(modeSessionControllerProvider.notifier);
    // Stop any existing session first when switching.
    await controller.stop();
    await _startMode(mode);
  }

  Future<void> _handleDialogResult(Mode mode, bool confirmed) async {
    if (_conflict == ModeConflictType.strict) {
      // Strict conflict only supports acknowledging skip.
      await _dismissNotification();
      _close();
      return;
    }
    if (confirmed) {
      if (_conflict == ModeConflictType.nonStrict) {
        await _switchToScheduledMode(mode);
      } else {
        await _startMode(mode);
      }
    } else {
      await _dismissNotification();
      _close();
    }
  }

  Future<void> _handleAutoStart(Mode mode) async {
    if (_conflict == ModeConflictType.strict) {
      await _dismissNotification();
      _close();
      return;
    }
    if (_conflict == ModeConflictType.nonStrict) {
      await _switchToScheduledMode(mode);
      return;
    }
    await _startMode(mode);
  }

  ModeConfirmationVariant _dialogVariant() {
    switch (_conflict) {
      case ModeConflictType.nonStrict:
        return ModeConfirmationVariant.conflictNonStrict;
      case ModeConflictType.strict:
        return ModeConfirmationVariant.conflictStrict;
      case ModeConflictType.none:
        return ModeConfirmationVariant.schedule;
    }
  }

  Future<void> _dismissNotification() async {
    final modeId = _mode?.id;
    if (modeId == null) {
      return;
    }
    try {
      await ModeScheduleNativeService.dismissNotification(modeId);
      // Keep schedule in sync after handling this occurrence.
      final mode = ModesRepository.instance.getById(modeId);
      if (mode != null) {
        await ModeScheduleCoordinator.instance.syncMode(mode);
      }
    } catch (_) {
      // Best-effort; don't block UX.
    }
  }

  void _showMissingModeMessage() {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('We couldn\'t find that mode to start.'),
      ),
    );
    _close();
  }

  void _close() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      context.go('/modes');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: const SizedBox.shrink(),
      // Keep the route lightweight; dialog/auto-start handles user interaction.
    );
  }
}
