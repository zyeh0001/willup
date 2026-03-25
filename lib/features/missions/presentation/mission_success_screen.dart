import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/core/services/native_alarm_service.dart';
import 'package:willup/features/alarm/extensions/alarm_id_extension.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/features/missions/services/alarm_config_saver.dart';

/// Mission Success Screen
/// Displays success message and dismisses alarm
///
/// When [previewMode] is true, navigates back to missions page
/// instead of dismissing alarm and going to home
class MissionSuccessScreen extends ConsumerStatefulWidget {
  const MissionSuccessScreen({
    super.key,
    required this.alarmId,
    this.previewMode = false,
    this.isEarlyWake = false,
  });

  final String alarmId;
  final bool previewMode;
  final bool isEarlyWake;

  @override
  ConsumerState<MissionSuccessScreen> createState() =>
      _MissionSuccessScreenState();
}

class _MissionSuccessScreenState extends ConsumerState<MissionSuccessScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    // Setup animation
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
    );

    _animationController.forward();

    // Only dismiss alarm if not in preview mode
    if (!widget.previewMode) {
      _dismissAlarm();
    }

    // Navigate after 2 seconds
    debugPrint('✅ Mission success screen displayed at: ${DateTime.now()}');
    debugPrint('✅ Preview mode: ${widget.previewMode}');
    debugPrint('✅ Early wake: ${widget.isEarlyWake}');
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        if (widget.previewMode) {
          // Preview mode: close success screen so caller can unwind stack
          debugPrint('✅ Preview mode: popping success screen');
          final navigator = Navigator.of(context);
          if (navigator.canPop()) {
            navigator.pop(true);
          }
        } else {
          // Normal mode: navigate to alarms
          debugPrint(
            '✅ Navigating to alarms after 2 seconds delay at: ${DateTime.now()}',
          );
          context.go('/alarms');
        }
      }
    });
  }

  Future<void> _dismissAlarm() async {
    try {
      // Cancel native mission timeout (mission was completed successfully)
      await NativeAlarmService.cancelMissionTimeout(widget.alarmId);
      debugPrint('✅ Mission timeout cancelled on success');

      // Clear saved alarm config (no longer needed after success)
      await AlarmConfigSaver.clearForAlarm(widget.alarmId);

      // Stop alarm sound and vibration (only if this alarm is still active)
      final nativeId = AlarmIdUtils.toNativeId(widget.alarmId);
      await NativeAlarmService.stopAlarmService(alarmId: nativeId);
      debugPrint('✅ Alarm service stopped');

      await NativeAlarmService.clearMissionActive(alarmId: widget.alarmId);

      // Reset snooze count and reschedule for next occurrence
      // This also recalculates nextTriggerAtLocal for recurring alarms
      await ref.read(alarmsProvider.notifier).resetSnoozeCount(widget.alarmId);
      debugPrint('✅ Snooze count reset and alarm rescheduled');
    } catch (e) {
      // Log error but don't block UI
      debugPrint('Failed to stop alarm: $e');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColorsNew.success,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Success icon with animation
              ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  width: AppTokens.s12,
                  height: AppTokens.s12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColorsNew.white,
                    // Using border instead of shadow (per design system)
                    border: Border.all(
                      color: AppColorsNew.white.withValues(alpha: 0.3),
                      width: AppTokens.borderWidthExtra,
                    ),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: AppTokens.iconDisplay,
                    color: AppColorsNew.success,
                  ),
                ),
              ),

              SizedBox(height: AppTokens.s7),

              // Success message (same for both modes)
              Text(
                'All Missions Complete!',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: AppColorsNew.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
