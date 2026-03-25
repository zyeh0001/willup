import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:reorderables/reorderables.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/core/services/native_alarm_service.dart';
import 'package:willup/core/services/system_ringtone_service.dart';
import 'package:willup/core/services/app_asset_sound_service.dart';
import 'package:willup/features/alarm/extensions/alarm_id_extension.dart';
import 'package:willup/features/alarm/models/alarm.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/alarm/models/recurrence_rule.dart';
import 'package:willup/features/alarm/models/snooze_config.dart';
import 'package:willup/features/alarm/models/time_local.dart';
import 'package:willup/features/alarm/models/vibration_config.dart';
import 'package:willup/features/alarm/models/volume_ramp.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';
import 'package:willup/features/alarm/widgets/mission_chip.dart';
import 'package:willup/features/alarm/presentation/widgets/snooze_config_modal.dart';
import 'package:willup/shared/permissions/helpers/sequential_permission_flow.dart';
import 'package:willup/shared/utils/date_time_utils.dart';
import 'package:willup/features/alarm/services/next_trigger_calculator.dart';
import 'package:willup/core/utils/timezone_utils.dart';
import 'package:willup/shared/utils/duration_formatter.dart';
import 'package:willup/shared/widgets/sound_picker_modal.dart';
import 'package:willup/features/alarm/providers/alarms_provider.dart';
import 'package:willup/features/missions/presentation/widgets/mission_configuration_sheet.dart';
import 'package:willup/shared/widgets/time_picker.dart';
import 'package:willup/shared/widgets/day_selector.dart';
import 'package:willup/shared/widgets/option_card.dart';
import 'package:willup/shared/widgets/app_input_field.dart';
import 'package:willup/shared/widgets/fixed_save_button.dart';
import 'package:willup/shared/widgets/confirmation_dialog.dart';
import 'package:willup/shared/widgets/discard_changes_dialog.dart';
import 'package:willup/shared/utils/snackbar_utils.dart';
import 'package:willup/shared/providers/unsaved_changes_provider.dart';

/// CreateEditAlarmScreen for creating or editing alarms
/// - alarm == null: Create mode with default values
/// - alarm != null: Edit mode with pre-filled values
class CreateEditAlarmScreen extends ConsumerStatefulWidget {
  const CreateEditAlarmScreen({super.key, this.alarm});

  final Alarm? alarm;

  @override
  ConsumerState<CreateEditAlarmScreen> createState() =>
      _CreateEditAlarmScreenState();
}

class _CreateEditAlarmScreenState extends ConsumerState<CreateEditAlarmScreen> {
  static const _unsavedChangesKey = 'create_edit_alarm';

  late int _selectedHour; // 1-12
  late int _selectedMinute; // 0-59
  late bool _isAM;
  late Set<int> _selectedDays;
  late AlarmSound _sound;
  late SnoozeConfig _snoozeConfig;
  late bool _vibrationEnabled;
  late bool _volumeRampEnabled;
  final List<MissionRequirement> _selectedMissions = [];
  final List<Map<String, dynamic>> _missionDisplayData = [];

  final _labelController = TextEditingController();
  List<SystemAlarmTone>? _systemAlarmTones;

  // Track if user has made any edits (to prevent auto-save of empty alarms)
  bool _hasEdited = false;
  bool _markedUnsaved = false;
  bool _checkedInProgressLock = false;

  @override
  void initState() {
    super.initState();
    _loadSystemAlarmTones();

    // Initialize with existing alarm or defaults
    if (widget.alarm != null) {
      final alarm = widget.alarm!;
      final hour24 = alarm.timeLocal.hour;
      final time12 = DateTimeUtils.to12Hour(hour24);
      _isAM = time12.isAM;
      _selectedHour = time12.hour;
      _selectedMinute = alarm.timeLocal.minute;

      _selectedDays = alarm.recurrence.when(
        oneTime: (_) => <int>{},
        weekly: (days) => Set<int>.from(days),
      );
      _labelController.text = alarm.label;
      _sound = alarm.sound;
      _snoozeConfig = alarm.snooze;
      _vibrationEnabled = alarm.vibration.enabled;
      _volumeRampEnabled = alarm.volumeRamp.enabled;

      // Load existing missions
      _selectedMissions.addAll(alarm.missions);
      // Generate display data for existing missions
      for (final mission in alarm.missions) {
        _missionDisplayData.add(_generateDisplayDataForMission(mission));
      }
    } else {
      // Defaults for new alarm - default to 8:00 AM
      _selectedHour = 8;
      _selectedMinute = 0;
      _isAM = true;

      _selectedDays = <int>{};
      _sound = const AlarmSound.systemRingtone(
        ringtoneId: 'default',
        loop: true,
      );
      _snoozeConfig = const SnoozeConfig(
        enabled: false,
        intervalMinutes: 5,
        maxCount: 3,
      );
      _vibrationEnabled = true;
      _volumeRampEnabled = false;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _guardAgainstInProgressAlarm();
    });
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  @override
  void deactivate() {
    // Clear unsaved changes tracking when leaving the screen
    // Done in deactivate() because ref is unsafe in dispose()
    ref.read(unsavedChangesProvider.notifier).markSaved(_unsavedChangesKey);
    super.deactivate();
  }

  /// Dismiss keyboard by unfocusing current input
  void _unfocus() {
    FocusScope.of(context).unfocus();
  }

  /// Mark screen as having unsaved changes for bottom nav guard
  void _markUnsaved() {
    if (_hasEdited && !_markedUnsaved) {
      _markedUnsaved = true;
      // Defer provider update to avoid modifying during build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref
              .read(unsavedChangesProvider.notifier)
              .markUnsaved(_unsavedChangesKey);
        }
      });
    }
  }

  Future<void> _loadSystemAlarmTones() async {
    try {
      final tones = await SystemRingtoneService.getSystemAlarmTones();
      if (mounted) {
        setState(() {
          _systemAlarmTones = tones;
        });
      }
    } catch (e) {
      // System tones unavailable - will show default name
      debugPrint('Failed to load system alarm tones: $e');
    }
  }

  Future<void> _guardAgainstInProgressAlarm() async {
    if (!mounted || widget.alarm == null || _checkedInProgressLock) return;
    _checkedInProgressLock = true;

    final alarms = await _loadAlarmsSnapshot();
    if (!mounted) return;

    final editingAlarm = alarms
        .where((alarm) => alarm.id == widget.alarm!.id)
        .firstOrNull;

    final activeId = await NativeAlarmService.getActiveAlarmId();
    if (!mounted) return;

    final isActive = activeId != -1 && widget.alarm!.nativeId == activeId;
    final activeMissionId = await NativeAlarmService.getActiveMissionId();
    if (!mounted) return;
    final isMissionActive =
        activeMissionId != -1 && widget.alarm!.nativeId == activeMissionId;
    final isPendingSnooze =
        editingAlarm != null &&
        editingAlarm.currentSnoozeCount > 0 &&
        editingAlarm.nextTriggerAtLocal != null &&
        editingAlarm.nextTriggerAtLocal!.isAfter(DateTime.now());

    if (!(isActive || isMissionActive || isPendingSnooze)) {
      return;
    }

    await showConfirmationDialog(
      context: context,
      title: 'Alarm In Progress',
      message:
          'This alarm is currently active. Please dismiss it before editing.',
      confirmText: 'OK',
      showCancelButton: false,
    );

    if (mounted) {
      context.pop();
    }
  }

  Future<List<Alarm>> _loadAlarmsSnapshot() async {
    var asyncValue = ref.read(alarmsProvider);
    if (asyncValue.hasValue) {
      return asyncValue.value ?? const [];
    }

    await ref.read(alarmsProvider.notifier).refresh();
    asyncValue = ref.read(alarmsProvider);
    return asyncValue.value ?? const [];
  }

  /// Generate display data for a mission requirement
  Map<String, dynamic> _generateDisplayDataForMission(
    MissionRequirement mission,
  ) {
    return mission.when(
      selfie:
          (
            requireMirror,
            unusedSuccessThreshold,
            unusedSelfieTimeoutSeconds,
            unusedSkipAfterAttempts,
            unusedDisableSkip,
          ) => {
            'type': 'Selfie',
            'color': AppColorsNew.missionSelfie,
            'icon': Icons.sentiment_satisfied_alt,
            'name': 'Selfie',
            'configSummary': requireMirror ? 'With mirror' : 'With smile',
          },
      shape:
          (
            eligibleShapes,
            passingScore,
            unusedShapeTimeoutSeconds,
            unusedSkipAfterAttempts,
            unusedDisableSkip,
          ) => {
            'type': 'Perfect Shape',
            'color': AppColorsNew.missionShape,
            'icon': Icons.gesture,
            'name': 'Perfect Shape',
            'configSummary': '${(passingScore * 100).toInt()}% accuracy',
          },
      shake: (targetCount, unusedShakeTimeoutSeconds, unusedSensitivity) => {
        'type': 'Shake Phone',
        'color': AppColorsNew.missionShake,
        'icon': Icons.phone_android,
        'name': 'Shake Phone',
        'configSummary': '$targetCount time${targetCount == 1 ? '' : 's'}',
      },
    );
  }

  Future<void> _selectSound() async {
    await SoundPickerModal.show(
      context,
      initialSound: _sound,
      autoApply: true,
      onChanged: (result) {
        setState(() {
          _hasEdited = true;
          _sound = result.sound;
        });
      },
    );
  }

  Future<void> _configureSnooze() async {
    await SnoozeConfigModal.show(
      context,
      initialConfig: _snoozeConfig,
      autoApply: true,
      onConfigChanged: (config) {
        setState(() {
          _hasEdited = true;
          _snoozeConfig = config;
        });
      },
    );
  }

  Future<void> _addMission() async {
    if (_selectedMissions.length >= 3) {
      return;
    }

    final missionDefinition = await _showMissionPicker();
    if (!mounted || missionDefinition == null) {
      return;
    }

    final result = await showMissionConfigurationSheet(
      context: context,
      mission: missionDefinition,
      onTryOut: (requirement) async {
        await context.push(
          '/missions/preview',
          extra: {
            'alarmId': widget.alarm?.id ?? 'preview',
            'missionRequirement': requirement,
          },
        );
      },
    );

    if (result != null && mounted) {
      final newMission = result['missionRequirement'] as MissionRequirement;

      // Check if this mission type already exists
      // For selfie missions, allow both regular and mirror selfie
      final hasDuplicate = _selectedMissions.any((existing) {
        // For selfie missions, check both type and requireMirror parameter
        if (existing is SelfieMission && newMission is SelfieMission) {
          return existing.requireMirror == newMission.requireMirror;
        }

        // For other mission types (shake, shape), just check the runtime type
        return existing.runtimeType == newMission.runtimeType;
      });

      if (hasDuplicate) {
        showSnackBar(context, 'This mission type is already in your list');
        return;
      }

      setState(() {
        _hasEdited = true;
        _selectedMissions.add(newMission);
        _missionDisplayData.add(result['displayData'] as Map<String, dynamic>);
      });
    }
  }

  String _getSoundDisplayName() {
    return _sound.when(
      systemRingtone: (id, _) {
        // Look up the ringtone title from the loaded system tones
        if (_systemAlarmTones != null) {
          final tone = _systemAlarmTones!.firstWhere(
            (tone) => tone.uri == id,
            orElse: () =>
                const SystemAlarmTone(title: 'System ringtone', uri: ''),
          );
          return tone.title;
        }
        return 'System ringtone';
      },
      appAsset: (path, _) {
        // Look up the app asset sound title
        final allAssetSounds = [
          ...AppAssetSoundService.getAlarmSounds(),
          ...AppAssetSoundService.getWhiteNoiseSounds(),
        ];

        final sound = allAssetSounds.firstWhere(
          (sound) => sound.assetPath == path,
          orElse: () => const AppAssetSound(assetPath: '', title: 'App Sound'),
        );
        return sound.title;
      },
      fileUri: (uri, _) => uri.split('/').last,
    );
  }

  /// Checks if an alarm already exists at the exact same time.
  ///
  /// Returns the formatted time string (e.g., "8:00 AM") if a conflict exists,
  /// or null if no conflict.
  Future<String?> _findExactTimeConflict(Alarm alarm) async {
    final nextTrigger = NextTriggerCalculator.calculateNext(alarm);
    if (nextTrigger == null) {
      return null;
    }

    // Get all existing alarms
    final alarms = await _loadAlarmsSnapshot();

    for (final existingAlarm in alarms) {
      // Skip disabled alarms
      if (!existingAlarm.enabled) continue;

      // Skip the alarm we're editing
      if (widget.alarm != null && existingAlarm.id == widget.alarm!.id) continue;

      // Compute the next trigger for existing alarm (don't rely on stored value)
      final existingTrigger = NextTriggerCalculator.calculateNext(existingAlarm);
      if (existingTrigger == null) continue;

      if (existingTrigger.hour == nextTrigger.hour &&
          existingTrigger.minute == nextTrigger.minute &&
          existingTrigger.year == nextTrigger.year &&
          existingTrigger.month == nextTrigger.month &&
          existingTrigger.day == nextTrigger.day) {
        // Format the time for display (e.g., "8:00 AM")
        final hour = nextTrigger.hour;
        final minute = nextTrigger.minute;
        final isAM = hour < 12;
        final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
        final period = isAM ? 'AM' : 'PM';
        return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
      }
    }

    return null;
  }

  Future<void> _save() async {
    // Check permissions before saving
    final hasPermissions = await ensurePermissions(
      context: context,
      ref: ref,
      permissionKeys: PermissionKeys.basicAlarmPermissions,
    );

    if (!hasPermissions) {
      // User declined permissions - cannot save
      return;
    }

    if (!mounted) return;

    // Convert to 24-hour format
    final hour24 = DateTimeUtils.to24Hour(_selectedHour, _isAM);

    // For one-time alarms, determine the correct date
    // If the selected time has already passed today, use tomorrow
    // Use timezone-aware TZDateTime to avoid race conditions at midnight boundary
    final now = TimezoneUtils.nowLocal();
    DateTime oneTimeDate = now;
    if (_selectedDays.isEmpty) {
      final alarmTimeToday = TimezoneUtils.localDateTime(
        now.year,
        now.month,
        now.day,
        hour24,
        _selectedMinute,
      );
      if (alarmTimeToday.isBefore(now) ||
          alarmTimeToday.isAtSameMomentAs(now)) {
        oneTimeDate = now.add(const Duration(days: 1));
      }
    }

    final alarm = Alarm(
      id: widget.alarm?.id ?? const Uuid().v4(),
      label: _labelController.text.trim(),
      timeLocal: TimeLocal(hour: hour24, minute: _selectedMinute),
      timezone: tz.local.name,
      recurrence: _selectedDays.isEmpty
          ? RecurrenceRule.oneTime(dateLocal: oneTimeDate)
          : RecurrenceRule.weekly(days: _selectedDays),
      enabled: true, // Always enable alarm when saving
      snooze: _snoozeConfig,
      volumeRamp: VolumeRamp(
        enabled: _volumeRampEnabled,
        startVolume: 0.3,
        maxVolume: 1.0,
        durationSeconds: 30,
      ),
      vibration: VibrationConfig(
        enabled: _vibrationEnabled,
        patternMs: const [0, 500, 200, 500],
        intensity: 0.8,
      ),
      sound: _sound,
      missions: _selectedMissions,
      createdAt: widget.alarm?.createdAt,
      updatedAt: DateTime.now(),
    );

    // Check for exact time conflict - if another alarm exists at same time, don't save
    final conflictTime = await _findExactTimeConflict(alarm);
    if (conflictTime != null) {
      if (!mounted) return;

      // Show conflict message and pop without saving
      showSnackBar(context, 'Alarm already set for $conflictTime');

      // Clear unsaved changes before navigating away
      ref.read(unsavedChangesProvider.notifier).markSaved(_unsavedChangesKey);
      context.pop();
      return;
    }

    if (!mounted) return;

    try {
      await ref.read(alarmsProvider.notifier).upsert(alarm);

      if (!mounted) return;

      // Calculate time until alarm using the proper scheduler logic
      final nextAlarmTime = NextTriggerCalculator.calculateNext(alarm);

      final String message;
      if (nextAlarmTime == null) {
        // Fallback: should not happen for enabled alarms, but handle gracefully
        message = 'Alarm saved';
      } else {
        final difference = nextAlarmTime.difference(DateTime.now());
        final totalMinutes = difference.inMinutes;

        if (totalMinutes < 1) {
          message = 'Alarm set to ring in less than a minute';
        } else if (difference.inHours >= 24) {
          // Show day and time for alarms more than 24 hours away
          final formattedTime = DurationFormatter.formatFutureDateTime(
            nextAlarmTime,
          );
          message = 'Alarm set for $formattedTime';
        } else {
          final timeUntil = DurationFormatter.formatTimeUntil(difference);
          message = 'Alarm will ring in $timeUntil';
        }
      }

      showSnackBar(context, message);

      // Clear unsaved changes before navigating away
      ref.read(unsavedChangesProvider.notifier).markSaved(_unsavedChangesKey);

      context.pop(true);
    } catch (error) {
      if (!mounted) return;

      showSnackBar(context, 'Error saving alarm: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Update unsaved changes provider for bottom nav guard
    _markUnsaved();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        await _handleNavigationAttempt();
      },
      child: Listener(
        onPointerDown: (_) => _unfocus(),
        child: Scaffold(
          appBar: AppBar(
            title: Text(widget.alarm == null ? 'Set Alarm' : 'Edit Alarm'),
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    AppTokens.s4,
                    AppTokens.s3,
                    AppTokens.s4,
                    AppTokens.s4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Time Selector
                      _buildTimeSelector(),
                      SizedBox(height: AppTokens.s6),

                      // Day Selector
                      _buildDaySelector(),
                      SizedBox(height: AppTokens.s6),

                      // Alarm Name Input
                      _buildAlarmNameInput(),
                      SizedBox(height: AppTokens.s6),

                      // Wake-up Missions
                      _buildWakeupMissions(),
                      SizedBox(height: AppTokens.s6),

                      // Alarm Options
                      _buildAlarmOptions(),
                      SizedBox(
                        height: AppTokens.s8 * 2,
                      ), // Space for fixed button
                    ],
                  ),
                ),
              ),

              // Save Button (Fixed at bottom)
              FixedSaveButton(onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleNavigationAttempt() async {
    if (!_hasEdited) {
      if (mounted) {
        context.pop();
      }
      return;
    }

    final shouldDiscard = await showDiscardChangesDialog(context);
    if (shouldDiscard == true && mounted) {
      ref.read(unsavedChangesProvider.notifier).markSaved(_unsavedChangesKey);
      context.pop();
    }
  }

  Widget _buildTimeSelector() {
    return TimePicker(
      initialHour: _selectedHour,
      initialMinute: _selectedMinute,
      initialIsAM: _isAM,
      onTimeChanged: (timeValue) {
        setState(() {
          _hasEdited = true;
          _selectedHour = timeValue.hour;
          _selectedMinute = timeValue.minute;
          _isAM = timeValue.isAM;
        });
      },
    );
  }

  Widget _buildDaySelector() {
    return DaySelector(
      initialSelectedDays: _selectedDays,
      onDaysChanged: (days) {
        setState(() {
          _hasEdited = true;
          _selectedDays = days;
        });
      },
    );
  }

  Widget _buildAlarmNameInput() {
    return Padding(
      padding: const EdgeInsets.all(AppTokens.s1),
      child: AppInputField(
        controller: _labelController,
        labelText: 'Alarm name',
        hintText: 'Alarm name (optional)',
        textCapitalization: TextCapitalization.sentences,
        onChanged: (value) {
          if (!_hasEdited) {
            setState(() {
              _hasEdited = true;
            });
          }
        },
      ),
    );
  }

  Widget _buildWakeupMissions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Wake-up mission',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
            Text(
              '${_selectedMissions.length}/3',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColorsNew.foregroundLight,
              ),
            ),
          ],
        ),
        SizedBox(height: AppTokens.s4),
        ReorderableWrap(
          spacing: AppTokens.s2 + 2,
          runSpacing: AppTokens.s3,
          needsLongPressDraggable: true,
          onReorder: _onMissionReorder,
          footer: _selectedMissions.length < 3
              ? _buildAddMissionButton()
              : null,
          children: List.generate(_selectedMissions.length, (index) {
            final mission = _selectedMissions[index];
            final displayData = _missionDisplayData[index];
            return KeyedSubtree(
              key: ValueKey('mission-${identityHashCode(mission)}'),
              child: _buildMissionChip(displayData, index),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildMissionChip(Map<String, dynamic> mission, int index) {
    final color = mission['color'] as Color;
    final icon = mission['icon'] as IconData;
    final defaultName = mission['name'] as String? ?? mission['type'] as String;
    final requirement = _selectedMissions[index];
    final name = _missionChipNameFor(requirement, defaultName);
    final configSummary = _missionChipConfigFor(
      requirement,
      mission['configSummary'] as String?,
    );

    return MissionChip(
      color: color,
      icon: icon,
      name: name,
      configSummary: configSummary,
      onTap: () => _editMission(index),
      onRemove: () => _removeMission(index),
    );
  }

  Widget _buildAddMissionButton() {
    return AddMissionButton(onTap: _addMission);
  }

  String _missionChipNameFor(MissionRequirement requirement, String fallback) {
    return requirement.maybeMap(
      selfie: (_) => 'Selfie',
      shape: (_) => 'Draw',
      shake: (_) => 'Shake',
      orElse: () => fallback,
    );
  }

  String? _missionChipConfigFor(
    MissionRequirement requirement,
    String? fallback,
  ) {
    return requirement.maybeMap(
      shape: (shapeMission) =>
          _formatShapeSelection(shapeMission.eligibleShapes),
      orElse: () => fallback,
    );
  }

  String _formatShapeSelection(List<ShapeType> shapes) {
    if (shapes.isEmpty) {
      return 'Custom shape';
    }

    if (shapes.length == ShapeType.values.length) {
      return 'Any shape';
    }

    final orderedShapes = [
      if (shapes.contains(ShapeType.circle)) ShapeType.circle,
      if (shapes.contains(ShapeType.triangle)) ShapeType.triangle,
      if (shapes.contains(ShapeType.square)) ShapeType.square,
    ];

    final labels = orderedShapes.map(_shapeDisplayName).toList();
    return labels.join(', ');
  }

  String _shapeDisplayName(ShapeType type) {
    switch (type) {
      case ShapeType.circle:
        return 'Circle';
      case ShapeType.triangle:
        return 'Triangle';
      case ShapeType.square:
        return 'Square';
    }
  }

  void _removeMission(int index) {
    setState(() {
      _hasEdited = true;
      _selectedMissions.removeAt(index);
      _missionDisplayData.removeAt(index);
    });
  }

  Future<void> _editMission(int index) async {
    final missionRequirement = _selectedMissions[index];
    final missionDefinition = missionDefinitionFromRequirement(
      missionRequirement,
    );

    // Fallback to missions page if definition is missing (unexpected types)
    if (missionDefinition == null) {
      final result = await context.push<Map<String, dynamic>>(
        '/missions?selection=true',
        extra: {'initialMission': missionRequirement},
      );

      if (result != null && result['missionRequirement'] != null) {
        setState(() {
          _hasEdited = true;
          _selectedMissions[index] =
              result['missionRequirement'] as MissionRequirement;
          _missionDisplayData[index] =
              result['displayData'] as Map<String, dynamic>;
        });
      }
      return;
    }

    final result = await showMissionConfigurationSheet(
      context: context,
      mission: missionDefinition,
      initialMission: missionRequirement,
      onTryOut: (requirement) async {
        await context.push(
          '/missions/preview',
          extra: {
            'alarmId': widget.alarm?.id ?? 'preview',
            'missionRequirement': requirement,
          },
        );
      },
    );

    if (result != null && mounted) {
      setState(() {
        _hasEdited = true;
        _selectedMissions[index] =
            result['missionRequirement'] as MissionRequirement;
        _missionDisplayData[index] =
            result['displayData'] as Map<String, dynamic>;
      });
    }
  }

  void _onMissionReorder(int oldIndex, int newIndex) {
    setState(() {
      _hasEdited = true;
      final mission = _selectedMissions.removeAt(oldIndex);
      final display = _missionDisplayData.removeAt(oldIndex);
      _selectedMissions.insert(newIndex, mission);
      _missionDisplayData.insert(newIndex, display);
    });
  }

  Future<MissionDefinition?> _showMissionPicker() {
    return showModalBottomSheet<MissionDefinition>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppTokens.s4,
              AppTokens.s3,
              AppTokens.s4,
              AppTokens.s6,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose a mission',
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
                SizedBox(height: AppTokens.s3),
                ...missionCatalog.map((mission) {
                  final supported = _missionSupportsConfiguration(mission);
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: mission.color.withValues(alpha: 0.15),
                      child: Icon(mission.icon, color: mission.color),
                    ),
                    title: Text(mission.title),
                    subtitle: Text(mission.description),
                    trailing: supported
                        ? null
                        : const Text(
                            'Soon',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                    enabled: supported,
                    onTap: supported
                        ? () => Navigator.of(sheetContext).pop(mission)
                        : null,
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  bool _missionSupportsConfiguration(MissionDefinition mission) {
    return mission.kind == MissionKind.selfie ||
        mission.kind == MissionKind.shake ||
        mission.kind == MissionKind.shape;
  }

  Widget _buildAlarmOptions() {
    return Column(
      children: [
        OptionCard(
          title: 'Alarm Tone',
          subtitle: _getSoundDisplayName(),
          icon: Icons.music_note,
          onTap: _selectSound,
        ),
        SizedBox(height: AppTokens.s3),
        OptionCard(
          title: 'Vibration',
          subtitle: _vibrationEnabled ? 'Enabled' : 'Disabled',
          icon: Icons.vibration,
          trailing: Switch(
            value: _vibrationEnabled,
            onChanged: (value) {
              setState(() {
                _hasEdited = true;
                _vibrationEnabled = value;
              });
            },
          ),
          onTap: () {
            setState(() {
              _hasEdited = true;
              _vibrationEnabled = !_vibrationEnabled;
            });
          },
        ),
        SizedBox(height: AppTokens.s3),
        OptionCard(
          title: 'Snooze',
          subtitle: _snoozeConfig.enabled
              ? '${_snoozeConfig.intervalMinutes} min, ${_snoozeConfig.maxCount} times'
              : 'Disabled',
          icon: Icons.snooze,
          trailing: Switch(
            value: _snoozeConfig.enabled,
            onChanged: (value) {
              setState(() {
                _hasEdited = true;
                _snoozeConfig = SnoozeConfig(
                  enabled: value,
                  intervalMinutes: _snoozeConfig.intervalMinutes,
                  maxCount: _snoozeConfig.maxCount,
                );
              });
            },
          ),
          onTap: () {
            // Only show config modal if snooze is enabled
            // If disabled, just toggle it on
            if (_snoozeConfig.enabled) {
              _configureSnooze();
            } else {
              setState(() {
                _hasEdited = true;
                _snoozeConfig = SnoozeConfig(
                  enabled: true,
                  intervalMinutes: _snoozeConfig.intervalMinutes,
                  maxCount: _snoozeConfig.maxCount,
                );
              });
            }
          },
        ),
        SizedBox(height: AppTokens.s3),
        OptionCard(
          title: 'Extra Loud',
          subtitle: _volumeRampEnabled ? 'Overwrite to max volume' : 'Disabled',
          icon: Icons.volume_up,
          trailing: Switch(
            value: _volumeRampEnabled,
            onChanged: (value) {
              setState(() {
                _hasEdited = true;
                _volumeRampEnabled = value;
              });
            },
          ),
          onTap: () {
            setState(() {
              _hasEdited = true;
              _volumeRampEnabled = !_volumeRampEnabled;
            });
          },
        ),
      ],
    );
  }
}
