import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/app_blocker_settings.dart';
import 'package:willup/features/modes/domain/blocked_target.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_templates.dart';
import 'package:willup/features/modes/presentation/app_blocker/app_blocker_picker_screen.dart';
import 'package:willup/features/modes/presentation/mode_schedule_screen.dart';
import 'package:willup/features/modes/presentation/mode_session_screen.dart';
import 'package:willup/shared/utils/date_time_utils.dart';
import 'package:willup/shared/utils/duration_formatter.dart';
import 'package:willup/shared/widgets/option_card.dart';
import 'package:willup/shared/widgets/app_input_field.dart';
import 'package:willup/shared/widgets/fixed_save_button.dart';
import 'package:willup/shared/widgets/sound_picker_modal.dart';
import 'package:willup/shared/widgets/discard_changes_dialog.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/core/services/app_asset_sound_service.dart';
import 'package:willup/core/permissions/permission_keys.dart';
import 'package:willup/core/permissions/permission_provider.dart';
import 'package:willup/shared/permissions/widgets/permission_wizard.dart';
import 'package:willup/features/modes/models/mode_permission_steps.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/shared/utils/snackbar_utils.dart';

enum AudioMode { none, whiteNoise, externalMusic }

class ModeSettingScreenArgs {
  const ModeSettingScreenArgs({this.mode, this.draft});

  final Mode? mode;
  final Mode? draft;
}

class ModeSettingScreen extends ConsumerStatefulWidget {
  const ModeSettingScreen({super.key, required this.args});

  final ModeSettingScreenArgs args;

  @override
  ConsumerState<ModeSettingScreen> createState() => _ModeSettingScreenState();
}

class _ModeSettingScreenState extends ConsumerState<ModeSettingScreen> {
  late ModeDraft _draft;
  late TextEditingController _nameController;
  bool _saving = false;

  // Track if user has made any edits (to prevent auto-save of empty modes)
  bool _hasEdited = false;

  // Individual validation error flags
  bool _nameInvalid = false;
  bool _durationInvalid = false;
  bool _scheduleInvalid = false;
  bool _appBlockerInvalid = false;

  // Loading state for app blocker (permission check + navigation)
  bool _appBlockerLoading = false;

  AudioMode get _currentAudioMode {
    if (_draft.externalMusicSource != null) {
      return AudioMode.externalMusic;
    } else if (_draft.whiteNoise && _draft.whiteNoiseSound != null) {
      return AudioMode.whiteNoise;
    } else {
      return AudioMode.none;
    }
  }

  @override
  void initState() {
    super.initState();
    final initial =
        widget.args.draft ?? widget.args.mode ?? createCustomModeDraft();
    _draft = ModeDraft.fromMode(initial, isNew: widget.args.mode == null);
    _nameController = TextEditingController(text: _draft.name);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _openScheduleEditor() async {
    final updated = await context.push<ModeSchedule>(
      '/modes/schedule',
      extra: ModeScheduleScreenArgs(schedule: _draft.schedule),
    );
    if (updated != null && mounted) {
      // Request notification permission before enabling schedule
      final granted = await _requestNotificationPermission();
      if (!granted) {
        if (mounted) {
          showSnackBar(
            context,
            'Notification permission required for scheduled modes',
          );
        }
        return;
      }
      setState(() {
        _hasEdited = true;
        // Auto-enable schedule when user clicks "Save" (not back)
        _draft = _draft.copyWith(schedule: updated.copyWith(enabled: true));
      });
    }
  }

  /// Request notification permission for scheduled modes
  /// Returns true if permission granted, false otherwise
  Future<bool> _requestNotificationPermission() async {
    final service = ref.read(permissionServiceProvider);

    // Check if notification permission is already granted
    final snapshot = await service.checkPermissions([
      PermissionKeys.alarmNotification,
    ]);

    if (snapshot.granted[PermissionKeys.alarmNotification] == true) {
      return true;
    }

    if (!mounted) return false;

    // Show permission wizard to request notification permission
    final granted = await showPermissionWizard(
      context: context,
      steps: scheduledModePermissionSteps,
      initialSnapshot: snapshot,
      requestPermissions: (keys) async {
        return await service.requestPermissions(keys);
      },
      loadPermissions: () async {
        return await service.checkPermissions([
          PermissionKeys.alarmNotification,
        ]);
      },
      dismissible: true,
    );

    return granted == true;
  }

  Future<void> _selectDuration() async {
    final initialHours = _draft.duration.inHours;
    final initialMinutes = _draft.duration.inMinutes.remainder(60);

    int selectedHours = initialHours;
    int selectedMinutes = initialMinutes;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SizedBox(
              height: 320,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppTokens.s4,
                      vertical: AppTokens.s2,
                    ),
                    child: Text(
                      'Duration',
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: AppTokens.s8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Hours picker
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: AppTokens.s5,
                              ),
                              child: CupertinoPicker(
                                scrollController: FixedExtentScrollController(
                                  initialItem: selectedHours,
                                ),
                                itemExtent: 60,
                                diameterRatio: 0.8,
                                squeeze: 1.1,
                                looping: true,
                                onSelectedItemChanged: (index) {
                                  selectedHours = index;
                                  if (mounted) {
                                    setState(() {
                                      _hasEdited = true;
                                      _draft = _draft.copyWith(
                                        duration: Duration(
                                          hours: selectedHours,
                                          minutes: selectedMinutes,
                                        ),
                                      );
                                    });
                                  }
                                },
                                children: List<Widget>.generate(24, (index) {
                                  return Center(
                                    child: Text(
                                      '$index',
                                      style: TextStyle(
                                        fontSize: AppTokens.font2xl,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ),
                          // Hours label
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: AppTokens.s1),
                            child: Text(
                              'hr',
                              style: TextStyle(
                                fontSize: AppTokens.fontXl,
                                fontWeight: FontWeight.w600,
                                color: AppColorsNew.foreground,
                              ),
                            ),
                          ),
                          // Minutes picker
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: AppTokens.s5,
                              ),
                              child: CupertinoPicker(
                                scrollController: FixedExtentScrollController(
                                  initialItem: selectedMinutes,
                                ),
                                itemExtent: 60,
                                diameterRatio: 0.8,
                                squeeze: 1.1,
                                looping: true,
                                onSelectedItemChanged: (index) {
                                  selectedMinutes = index;
                                  if (mounted) {
                                    setState(() {
                                      _hasEdited = true;
                                      _draft = _draft.copyWith(
                                        duration: Duration(
                                          hours: selectedHours,
                                          minutes: selectedMinutes,
                                        ),
                                      );
                                    });
                                  }
                                },
                                children: List<Widget>.generate(60, (index) {
                                  return Center(
                                    child: Text(
                                      index.toString().padLeft(2, '0'),
                                      style: TextStyle(
                                        fontSize: AppTokens.font2xl,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ),
                          // Minutes label
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: AppTokens.s1),
                            child: Text(
                              'min',
                              style: TextStyle(
                                fontSize: AppTokens.fontXl,
                                fontWeight: FontWeight.w600,
                                color: AppColorsNew.foreground,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openAppBlockerSettings() async {
    final updated = await context.push<AppBlockerSettings>(
      '/modes/app-blocker',
      extra: AppBlockerPickerArgs(
        modeId: _draft.id,
        modeName: _draft.name,
        initial: _draft.appBlocker,
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _hasEdited = true;
        _draft = _draft.copyWith(appBlocker: updated);
      });
    }
  }

  Future<void> _onAppBlockerToggle(bool value) async {
    if (!mounted) {
      return;
    }
    if (!value) {
      setState(() {
        _hasEdited = true;
        _draft = _draft.copyWith(
          appBlocker: _draft.appBlocker.copyWith(enabled: false),
        );
      });
      return;
    }
    final bool supported =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    if (!supported) {
      setState(() {
        _hasEdited = true;
        _draft = _draft.copyWith(
          appBlocker: _draft.appBlocker.copyWith(enabled: true),
        );
      });
      return;
    }

    setState(() {
      _appBlockerLoading = true;
    });
    try {
      final bool granted = await _ensureAppBlockerPermissions();
      if (!mounted) {
        return;
      }
      if (!granted) {
        showSnackBar(context, 'Grant App Blocker permissions before enabling.');
        return;
      }
      setState(() {
        _hasEdited = true;
        _draft = _draft.copyWith(
          appBlocker: _draft.appBlocker.copyWith(enabled: true),
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _appBlockerLoading = false;
        });
      }
    }
  }

  Future<bool> _ensureAppBlockerPermissions() async {
    final service = ref.read(permissionServiceProvider);

    // Check if permissions already granted
    final hasAll = await service.hasAppBlockerPermissions();
    if (!mounted) {
      return false;
    }
    if (hasAll) {
      await service.setFeatureOnboarded('appBlocker');
      return true;
    }

    // Load initial permission snapshot
    final initialSnapshot = await service.checkPermissions(
      PermissionKeys.appBlockerPermissions,
    );

    if (!mounted) {
      return false;
    }

    // Show permission wizard
    final bool? granted = await showPermissionWizard(
      context: context,
      steps: service.appBlockerPermissionSteps,
      initialSnapshot: initialSnapshot,
      requestPermissions: (keys) async {
        return await service.requestPermissions(keys);
      },
      loadPermissions: () async {
        return await service.checkPermissions(
          PermissionKeys.appBlockerPermissions,
        );
      },
      onComplete: () async {
        await service.setFeatureOnboarded('appBlocker');
      },
    );

    if (!mounted) {
      return false;
    }

    if (granted == true) {
      final refreshed = await service.hasAppBlockerPermissions();
      return refreshed;
    }
    return false;
  }

  bool _hasScheduleConflict(List<Mode> existing, Mode candidate) {
    final candidateSchedule = candidate.schedule;
    if (!candidateSchedule.enabled) {
      return false;
    }

    List<int> candidateDays;
    if (candidateSchedule.daily) {
      candidateDays = List<int>.generate(7, (index) => index);
    } else {
      candidateDays = candidateSchedule.days;
    }

    final candidateStartMinutes =
        candidateSchedule.time.hour24 * 60 + candidateSchedule.time.minute;
    final candidateEndMinutes =
        candidateStartMinutes + candidate.duration.inMinutes;

    for (final other in existing) {
      if (other.id == candidate.id) {
        continue;
      }
      if (!other.schedule.enabled) {
        continue;
      }
      final otherDays = other.schedule.daily
          ? List<int>.generate(7, (index) => index)
          : other.schedule.days;
      final shared = candidateDays.toSet().intersection(otherDays.toSet());
      if (shared.isEmpty) {
        continue;
      }
      final otherStart =
          other.schedule.time.hour24 * 60 + other.schedule.time.minute;
      final otherEnd = otherStart + other.duration.inMinutes;
      final overlap =
          candidateStartMinutes < otherEnd && otherStart < candidateEndMinutes;
      if (overlap) {
        return true;
      }
    }
    return false;
  }

  Future<void> _save({bool startNow = false}) async {
    // Validate all fields and collect errors
    bool hasErrors = false;
    final trimmedName = _nameController.text.trim();

    // Check name
    final nameIsEmpty = trimmedName.isEmpty;

    // Check duration
    final durationIsInvalid = _draft.duration.inMinutes <= 0;

    // Check schedule conflict
    final allModes = await ModesRepository.instance.getAll();
    bool scheduleHasConflict = false;
    if (_draft.schedule.enabled) {
      final candidate = _draft.copyWith(name: trimmedName).toMode();
      scheduleHasConflict = _hasScheduleConflict(allModes, candidate);
    }

    // Check app blocker
    final appBlockerIsInvalid = _draft.appBlocker.enabled &&
        _draft.appBlocker.blockedTargets.isEmpty;

    // Update all error states at once
    setState(() {
      _nameInvalid = nameIsEmpty;
      _durationInvalid = durationIsInvalid;
      _scheduleInvalid = scheduleHasConflict;
      _appBlockerInvalid = appBlockerIsInvalid;
    });

    // If any validation failed, don't proceed
    hasErrors = nameIsEmpty || durationIsInvalid ||
                scheduleHasConflict || appBlockerIsInvalid;
    if (hasErrors) {
      return;
    }

    final uniqueName = _resolveUniqueName(trimmedName, allModes);

    setState(() {
      _saving = true;
      _draft = _draft.copyWith(name: uniqueName);
    });

    if (_nameController.text != uniqueName) {
      _nameController.text = uniqueName;
    }

    final toPersist = _draft.toMode();
    await ModesRepository.instance.upsert(toPersist);

    if (!mounted) {
      return;
    }

    setState(() {
      _saving = false;
    });

    if (startNow) {
      context.push(
        '/modes/session',
        extra: ModeSessionRouteArgs(
          mode: toPersist,
          entry: ModeSessionEntry.quickStart,
        ),
      );
      return;
    }

    Navigator.of(context).pop(true);
  }

  String _resolveUniqueName(String desiredName, List<Mode> existing) {
    final baseName = desiredName.trim();
    final usedNames = existing
        .where((mode) => mode.id != _draft.id)
        .map((mode) => mode.name.trim().toLowerCase())
        .toSet();

    if (!usedNames.contains(baseName.toLowerCase())) {
      return baseName;
    }

    var counter = 1;
    var candidate = '$baseName ($counter)';
    while (usedNames.contains(candidate.toLowerCase())) {
      counter++;
      candidate = '$baseName ($counter)';
    }
    return candidate;
  }

  String _scheduleSubtitle() {
    if (!_draft.schedule.enabled) {
      return 'Disabled';
    }
    final schedule = _draft.schedule;
    final timeLabel = schedule.time.format();
    if (schedule.daily) {
      return 'Daily \u2022 $timeLabel';
    }
    if (schedule.days.isEmpty) {
      final now = DateTime.now();
      final todayOccurrence = DateTime(
        now.year,
        now.month,
        now.day,
        schedule.time.hour24,
        schedule.time.minute,
      );
      final dayLabel = todayOccurrence.isBefore(now) ? 'Tomorrow' : 'Today';
      return '$dayLabel \u2022 $timeLabel';
    }
    final dayLabels = schedule.days
        .map((day) => DateTimeUtils.getDayName(day, abbreviated: true))
        .join(', ');
    if (dayLabels.isEmpty) {
      return timeLabel;
    }
    return '$dayLabels \u2022 $timeLabel';
  }

  /// Shows combined audio picker (white noise + external music)
  Future<void> _showAudioPicker() async {
    // Get initial sound for picker (default to campfire if none selected)
    final initialSound =
        _draft.whiteNoiseSound ??
        const AlarmSound.appAsset(
          assetPath: 'assets/audio/white_noise/campfire.mp3',
          loop: true,
        );

    await SoundPickerModal.show(
      context,
      title: 'Audio',
      initialSound: initialSound,
      initialVolume: _draft.whiteNoiseVolume,
      type: SoundPickerType.whiteNoise,
      autoApply: true,
      extraSectionTitle: 'Use External Music',
      extraOptions: const [
        SoundPickerExtraOption(title: 'Play from Spotify/YouTube/etc.'),
      ],
      onExtraOptionSaved: (_) {
        // User selected external music - auto-enable audio
        if (!mounted) return;
        setState(() {
          _hasEdited = true;
          _draft = _draft.copyWith(
            whiteNoise: false,
            clearWhiteNoiseSound: true,
            externalMusicSource: const AlarmSound.appAsset(
              assetPath: '', // Placeholder for external music
              loop: true,
            ),
          );
        });
      },
      onChanged: (result) {
        // User selected white noise sound - auto-enable audio and save immediately
        if (!mounted) return;
        setState(() {
          _hasEdited = true;
          _draft = _draft.copyWith(
            whiteNoise: true,
            whiteNoiseSound: result.sound,
            whiteNoiseVolume: result.volume,
            clearExternalMusicSource: true,
          );
        });
      },
      initialExternalSelected: _currentAudioMode == AudioMode.externalMusic,
    );
  }

  String _audioSubtitle() {
    switch (_currentAudioMode) {
      case AudioMode.none:
        return 'Play white noise or external music';
      case AudioMode.whiteNoise:
        final sound = _draft.whiteNoiseSound;
        if (sound == null) {
          return 'Tap to choose a sound';
        }
        return sound.when(
          appAsset: (assetPath, _) {
            final whiteNoiseSounds = AppAssetSoundService.getWhiteNoiseSounds();
            final matchingSound = whiteNoiseSounds.firstWhere(
              (s) => s.assetPath == assetPath,
              orElse: () =>
                  const AppAssetSound(assetPath: '', title: 'Selected sound'),
            );
            return matchingSound.title;
          },
          systemRingtone: (id, loop) => 'System ringtone',
          fileUri: (uri, _) {
            final parts = uri.split('/');
            final name = parts.isNotEmpty ? parts.last : 'Custom sound';
            return name;
          },
        );
      case AudioMode.externalMusic:
        return 'Use external music';
    }
  }

  String _appBlockerSubtitle() {
    if (!_draft.appBlocker.enabled) {
      return 'Disabled';
    }
    final targets = _draft.appBlocker.blockedTargets;
    if (targets.isEmpty) {
      return 'Enabled · No selections yet';
    }
    final apps = targets
        .where((target) => target.type == BlockedTargetType.app)
        .length;
    final websites = targets
        .where((target) => target.type == BlockedTargetType.website)
        .length;
    final parts = <String>[];
    if (apps > 0) {
      parts.add('$apps app${apps == 1 ? '' : 's'}');
    }
    if (websites > 0) {
      parts.add('$websites website${websites == 1 ? '' : 's'}');
    }
    final summary = parts.isEmpty ? 'No selections' : parts.join(', ');
    return 'Enabled · $summary';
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
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = !_draft.isNew;
    final bool appBlockerSupported =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleNavigationAttempt();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(isEditing ? 'Edit Mode' : 'Create Mode')),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: AppTokens.paddingCard,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppTokens.s1),
                      child: AppInputField(
                        controller: _nameController,
                        labelText: 'Mode name',
                        hintText: 'Please fill in the mode name',
                        suffixIcon: const Icon(Icons.clear),
                        errorText: _nameInvalid ? 'Mode name is required' : null,
                        onSuffixIconTap: () {
                          setState(() {
                            _nameController.clear();
                            _hasEdited = true;
                          });
                        },
                        selectAllOnTap: false,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (value) {
                          setState(() {
                            _hasEdited = true;
                            if (_nameInvalid) {
                              _nameInvalid = false;
                            }
                          });
                        },
                      ),
                    ),
                    SizedBox(height: AppTokens.s6),
                    OptionCard(
                      title: 'Schedule',
                      subtitle: _scheduleSubtitle(),
                      hasError: _scheduleInvalid,
                      errorText: _scheduleInvalid
                          ? 'This schedule overlaps with another active mode'
                          : null,
                      onTap: () async {
                        // Clear error when user interacts
                        if (_scheduleInvalid) {
                          setState(() {
                            _scheduleInvalid = false;
                          });
                        }
                        // If disabled, request permission before enabling
                        if (!_draft.schedule.enabled) {
                          final granted =
                              await _requestNotificationPermission();
                          if (!granted) {
                            if (!context.mounted) return;
                            showSnackBar(
                              context,
                              'Notification permission required for scheduled modes',
                            );
                            return;
                          }
                          setState(() {
                            _hasEdited = true;
                            _draft = _draft.copyWith(
                              schedule: _draft.schedule.copyWith(enabled: true),
                            );
                          });
                        } else {
                          await _openScheduleEditor();
                        }
                      },
                      trailing: Switch.adaptive(
                        value: _draft.schedule.enabled,
                        onChanged: (value) async {
                          if (!mounted) {
                            return;
                          }
                          // Clear error when user interacts
                          if (_scheduleInvalid) {
                            setState(() {
                              _scheduleInvalid = false;
                            });
                          }
                          // Request permission when enabling schedule
                          if (value) {
                            final granted =
                                await _requestNotificationPermission();
                            if (!granted) {
                              if (!context.mounted) return;
                              showSnackBar(
                                context,
                                'Notification permission required for scheduled modes',
                              );
                              return;
                            }
                          }
                          setState(() {
                            _hasEdited = true;
                            _draft = _draft.copyWith(
                              schedule: _draft.schedule.copyWith(
                                enabled: value,
                              ),
                            );
                          });
                        },
                      ),
                    ),
                    SizedBox(height: AppTokens.s4),
                    OptionCard(
                      title: 'Duration',
                      subtitle: DurationFormatter.formatDuration(
                        _draft.duration,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      hasError: _durationInvalid,
                      errorText: _durationInvalid
                          ? 'Duration must be greater than zero'
                          : null,
                      onTap: () async {
                        // Clear error when user interacts
                        if (_durationInvalid) {
                          setState(() {
                            _durationInvalid = false;
                          });
                        }
                        await _selectDuration();
                      },
                    ),
                    SizedBox(height: AppTokens.s4),
                    // Audio section
                    OptionCard(
                      icon: Icons.music_note,
                      title: 'Audio',
                      subtitle: _audioSubtitle(),
                      onTap: () async {
                        // If disabled, enable it; if already enabled, open picker
                        if (_currentAudioMode == AudioMode.none) {
                          setState(() {
                            _hasEdited = true;
                            // Enable with default white noise
                            _draft = _draft.copyWith(
                              whiteNoise: true,
                              whiteNoiseSound: const AlarmSound.appAsset(
                                assetPath:
                                    'assets/audio/white_noise/campfire.mp3',
                                loop: true,
                              ),
                            );
                          });
                        } else {
                          await _showAudioPicker();
                        }
                      },
                      trailing: Switch.adaptive(
                        value: _currentAudioMode != AudioMode.none,
                        onChanged: (value) {
                          setState(() {
                            _hasEdited = true;
                            if (!value) {
                              // Disable audio - clear both white noise and external music
                              _draft = _draft.copyWith(
                                whiteNoise: false,
                                clearExternalMusicSource: true,
                              );
                            } else {
                              // Enable with default white noise
                              _draft = _draft.copyWith(
                                whiteNoise: true,
                                whiteNoiseSound: const AlarmSound.appAsset(
                                  assetPath:
                                      'assets/audio/white_noise/campfire.mp3',
                                  loop: true,
                                ),
                                clearExternalMusicSource: true,
                              );
                            }
                          });
                        },
                      ),
                    ),
                    // Sleep-specific explanatory note
                    if (_draft.type == ModeType.preSleep &&
                        _currentAudioMode != AudioMode.none)
                      Padding(
                        padding: EdgeInsets.only(top: AppTokens.s2, left: AppTokens.s1),
                        child: Text(
                          'Sleep mode behavior: Audio will automatically stop when the session ends.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: AppColorsNew.foregroundLight,
                              ),
                        ),
                      ),
                    SizedBox(height: AppTokens.s3),
                    if (appBlockerSupported) ...[
                      OptionCard(
                        icon: Icons.block,
                        title: 'App Blocker',
                        subtitle: _appBlockerLoading
                            ? 'Loading...'
                            : _appBlockerSubtitle(),
                        hasError: _appBlockerInvalid,
                        errorText: _appBlockerInvalid
                            ? 'Add at least one app or website when App Blocker is enabled'
                            : null,
                        onTap: _appBlockerLoading
                            ? null
                            : () async {
                                // Clear error when user interacts
                                if (_appBlockerInvalid) {
                                  setState(() {
                                    _appBlockerInvalid = false;
                                  });
                                }
                                // If disabled, enable it; if already enabled, open settings
                                if (!_draft.appBlocker.enabled) {
                                  await _onAppBlockerToggle(true);
                                } else {
                                  await _openAppBlockerSettings();
                                }
                              },
                        trailing: _appBlockerLoading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Switch.adaptive(
                                value: _draft.appBlocker.enabled,
                                onChanged: (value) async {
                                  // Clear error when user interacts
                                  if (_appBlockerInvalid) {
                                    setState(() {
                                      _appBlockerInvalid = false;
                                    });
                                  }
                                  await _onAppBlockerToggle(value);
                                },
                              ),
                      ),
                      if (_draft.appBlocker.enabled &&
                          _draft.appBlocker.blockedTargets.isEmpty)
                        Padding(
                          padding: EdgeInsets.only(
                            top: AppTokens.s2,
                            left: AppTokens.s3,
                            right: AppTokens.s3,
                          ),
                          child: Text(
                            'No apps selected yet',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColorsNew.foregroundMuted,
                            ),
                          ),
                        ),
                    ],
                    SizedBox(height: AppTokens.s3),
                    OptionCard(
                      icon: Icons.notifications_off,
                      title: 'Do Not Disturb',
                      subtitle: 'Silence notifications during sessions',
                      trailing: Switch.adaptive(
                        value: _draft.doNotDisturb,
                        onChanged: (value) {
                          setState(() {
                            _hasEdited = true;
                            _draft = _draft.copyWith(doNotDisturb: value);
                          });
                        },
                      ),
                      onTap: () {
                        setState(() {
                          _hasEdited = true;
                          _draft = _draft.copyWith(
                            doNotDisturb: !_draft.doNotDisturb,
                          );
                        });
                      },
                    ),
                    SizedBox(height: AppTokens.s3),
                    OptionCard(
                      icon: Icons.lock,
                      title: 'Strict Mode',
                      subtitle: 'Prevent stopping the session early',
                      trailing: Switch.adaptive(
                        value: _draft.strictMode,
                        onChanged: (value) {
                          setState(() {
                            _hasEdited = true;
                            _draft = _draft.copyWith(strictMode: value);
                          });
                        },
                      ),
                      onTap: () {
                        setState(() {
                          _hasEdited = true;
                          _draft = _draft.copyWith(
                            strictMode: !_draft.strictMode,
                          );
                        });
                      },
                    ),
                    SizedBox(height: AppTokens.s8 * 2), // Space for fixed button
                  ],
                ),
              ),
            ),

            // Save Button (Fixed at bottom)
            FixedSaveButton(onPressed: _save, isLoading: _saving),
          ],
        ),
      ),
    );
  }
}

class ModeDraft {
  ModeDraft({
    required this.id,
    required this.name,
    required this.type,
    required this.duration,
    required this.whiteNoise,
    this.whiteNoiseSound,
    this.whiteNoiseVolume = 0.8,
    this.externalMusicSource,
    required this.appBlocker,
    required this.doNotDisturb,
    required this.strictMode,
    required this.schedule,
    required this.isBuiltIn,
    required this.createdAt,
    required this.updatedAt,
    required this.isNew,
  });

  final String id;
  final String name;
  final ModeType type;
  final Duration duration;
  final bool whiteNoise;
  final AlarmSound? whiteNoiseSound;
  final double whiteNoiseVolume;
  final AlarmSound? externalMusicSource;
  final AppBlockerSettings appBlocker;
  final bool doNotDisturb;
  final bool strictMode;
  final ModeSchedule schedule;
  final bool isBuiltIn;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool isNew;

  factory ModeDraft.fromMode(Mode mode, {required bool isNew}) {
    return ModeDraft(
      id: mode.id,
      name: mode.name,
      type: mode.type,
      duration: mode.duration,
      whiteNoise: mode.whiteNoise,
      whiteNoiseSound: mode.whiteNoiseSound,
      whiteNoiseVolume: mode.whiteNoiseVolume,
      externalMusicSource: mode.externalMusicSource,
      appBlocker: mode.appBlocker.copyWith(),
      doNotDisturb: mode.doNotDisturb,
      strictMode: mode.strictMode,
      schedule: mode.schedule,
      isBuiltIn: mode.isBuiltIn,
      createdAt: mode.createdAt,
      updatedAt: mode.updatedAt,
      isNew: isNew,
    );
  }

  Mode toMode() {
    return Mode(
      id: id,
      name: name,
      type: type,
      duration: duration,
      whiteNoise: whiteNoise,
      whiteNoiseSound: whiteNoiseSound,
      whiteNoiseVolume: whiteNoiseVolume,
      externalMusicSource: externalMusicSource,
      appBlockerSettings: appBlocker.copyWith(
        blockedTargets: appBlocker.blockedTargets
            .map((target) => target.copyWith())
            .toList(),
      ),
      doNotDisturb: doNotDisturb,
      strictMode: strictMode,
      schedule: schedule,
      isBuiltIn: isBuiltIn,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  Mode toModePreservingTimestamps() {
    return Mode(
      id: id,
      name: name,
      type: type,
      duration: duration,
      whiteNoise: whiteNoise,
      whiteNoiseSound: whiteNoiseSound,
      whiteNoiseVolume: whiteNoiseVolume,
      externalMusicSource: externalMusicSource,
      appBlockerSettings: appBlocker.copyWith(
        blockedTargets: appBlocker.blockedTargets
            .map((target) => target.copyWith())
            .toList(),
      ),
      doNotDisturb: doNotDisturb,
      strictMode: strictMode,
      schedule: schedule,
      isBuiltIn: isBuiltIn,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  ModeDraft copyWith({
    String? id,
    String? name,
    ModeType? type,
    Duration? duration,
    bool? whiteNoise,
    AlarmSound? whiteNoiseSound,
    bool clearWhiteNoiseSound = false,
    double? whiteNoiseVolume,
    AlarmSound? externalMusicSource,
    bool clearExternalMusicSource = false,
    AppBlockerSettings? appBlocker,
    bool? doNotDisturb,
    bool? strictMode,
    ModeSchedule? schedule,
    bool? isBuiltIn,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isNew,
  }) {
    return ModeDraft(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      duration: duration ?? this.duration,
      whiteNoise: whiteNoise ?? this.whiteNoise,
      whiteNoiseSound: clearWhiteNoiseSound
          ? null
          : (whiteNoiseSound ?? this.whiteNoiseSound),
      whiteNoiseVolume: whiteNoiseVolume ?? this.whiteNoiseVolume,
      externalMusicSource: clearExternalMusicSource
          ? null
          : (externalMusicSource ?? this.externalMusicSource),
      appBlocker:
          appBlocker ??
          this.appBlocker.copyWith(
            blockedTargets: this.appBlocker.blockedTargets
                .map((target) => target.copyWith())
                .toList(),
          ),
      doNotDisturb: doNotDisturb ?? this.doNotDisturb,
      strictMode: strictMode ?? this.strictMode,
      schedule: schedule ?? this.schedule,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isNew: isNew ?? this.isNew,
    );
  }
}
