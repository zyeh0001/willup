import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_session_controller.dart';

class ModeStartResult {
  const ModeStartResult({required this.started, this.errorMessage});

  final bool started;
  final String? errorMessage;
}

class ModeStartService {
  static Future<ModeStartResult> startMode({
    required Mode mode,
    required WidgetRef ref,
  }) async {
    if (mode.appBlocker.enabled && mode.appBlocker.blockedTargets.isEmpty) {
      return ModeStartResult(
        started: false,
        errorMessage:
            'Add targets to ${mode.name} before starting App Blocker.',
      );
    }

    final controller = ref.read(modeSessionControllerProvider.notifier);
    await controller.start(mode);
    final state = ref.read(modeSessionControllerProvider);

    if (state.isActive && state.active?.modeId == mode.id) {
      return const ModeStartResult(started: true);
    }

    return ModeStartResult(
      started: false,
      errorMessage:
          state.errorMessage ?? 'Unable to start ${mode.name}. Try again.',
    );
  }
}
