import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_schedule_coordinator.dart';
import 'package:willup/features/modes/domain/mode_start_service.dart';
import 'package:willup/core/services/mode_schedule_native_service.dart';
import 'package:willup/features/modes/presentation/widgets/mode_start_confirmation_dialog.dart';

class ModeStartConfirmationScreen extends ConsumerStatefulWidget {
  const ModeStartConfirmationScreen({
    super.key,
    this.modeId,
    this.autoStart = false,
  });

  final String? modeId;
  final bool autoStart;

  @override
  ConsumerState<ModeStartConfirmationScreen> createState() =>
      _ModeStartConfirmationScreenState();
}

class _ModeStartConfirmationScreenState
    extends ConsumerState<ModeStartConfirmationScreen> {
  Mode? _mode;
  bool _dialogShown = false;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _loadMode();
  }

  Future<void> _loadMode() async {
    await ModesRepository.instance.init();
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

  void _handleFlow(Mode? mode) {
    if (!mounted) {
      return;
    }
    if (mode == null) {
      _showMissingModeMessage();
      return;
    }
    if (widget.autoStart) {
      _startMode(mode);
      return;
    }
    if (_dialogShown) {
      return;
    }
    _dialogShown = true;
    ModeStartConfirmationDialog.show(
      context: context,
      mode: mode,
      type: ModeConfirmationType.schedule,
    ).then((confirmed) {
      if (!mounted) {
        return;
      }
      if (confirmed == true) {
        _startMode(mode);
      } else {
        _dismissNotification();
        _close();
      }
    });
  }

  Future<void> _startMode(Mode mode) async {
    if (_starting) {
      return;
    }
    setState(() {
      _starting = true;
    });
    _dismissNotification();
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
