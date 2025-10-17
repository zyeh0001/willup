import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/app/theme/dark_theme.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_templates.dart';
import 'package:willup/features/modes/presentation/mode_schedule_screen.dart';
import 'package:willup/shared/widgets/option_card.dart';
import 'package:willup/shared/widgets/name_field.dart';
import 'package:willup/shared/widgets/fixed_save_button.dart';
import 'package:willup/shared/widgets/sound_picker_modal.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/core/services/app_asset_sound_service.dart';

class ModeSettingScreenArgs {
  const ModeSettingScreenArgs({this.mode, this.draft});

  final Mode? mode;
  final Mode? draft;
}

class ModeSettingScreen extends StatefulWidget {
  const ModeSettingScreen({super.key, required this.args});

  final ModeSettingScreenArgs args;

  @override
  State<ModeSettingScreen> createState() => _ModeSettingScreenState();
}

class _ModeSettingScreenState extends State<ModeSettingScreen> {
  late ModeDraft _draft;
  late TextEditingController _nameController;
  String? _errorMessage;
  bool _saving = false;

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

  Future<void> _handleTypeSelection(ModeType type) async {
    if (_draft.isBuiltIn || type == _draft.type) {
      return;
    }

    final applyDefaults = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Apply template defaults?'),
          content: const Text(
            'Would you like to apply the template default settings or keep your current values?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Apply'),
            ),
          ],
        );
      },
    );

    if (!mounted) {
      return;
    }

    setState(() {
      if (applyDefaults == true) {
        final applied = applyTemplate(
          type,
          base: _draft.toModePreservingTimestamps(),
        );
        _draft = ModeDraft.fromMode(
          applied.copyWith(isBuiltIn: _draft.isBuiltIn),
          isNew: _draft.isNew,
        );
        _nameController.text = _draft.name;
      } else {
        _draft = _draft.copyWith(type: type);
      }
    });
  }

  Future<void> _openScheduleEditor() async {
    final updated = await context.push<ModeSchedule>(
      '/modes/schedule',
      extra: ModeScheduleScreenArgs(schedule: _draft.schedule),
    );
    if (updated != null && mounted) {
      setState(() {
        _draft = _draft.copyWith(schedule: updated);
      });
    }
  }

  Future<void> _selectDuration() async {
    Duration selected = _draft.duration;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SizedBox(
          height: 280,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Text(
                  'Duration',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Expanded(
                child: CupertinoTimerPicker(
                  mode: CupertinoTimerPickerMode.hm,
                  initialTimerDuration: selected,
                  onTimerDurationChanged: (value) {
                    selected = value;
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Save'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _draft = _draft.copyWith(duration: selected);
    });
  }

  Future<void> _editBlockedApps() async {
    final packages = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return _AppPickerSheet(initial: _draft.blockedPackages);
      },
    );
    if (packages != null && mounted) {
      setState(() {
        _draft = _draft.copyWith(blockedPackages: packages);
      });
    }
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
    final trimmedName = _nameController.text.trim();
    if (trimmedName.isEmpty) {
      setState(() {
        _errorMessage = 'Please fill in the mode name.';
      });
      return;
    }

    final allModes = await ModesRepository.instance.getAll();

    if (_draft.schedule.enabled) {
      if (_draft.duration.inMinutes <= 0) {
        setState(() {
          _errorMessage =
              'Duration must be greater than zero when schedule is enabled.';
        });
        return;
      }
      final candidate = _draft.copyWith(name: trimmedName).toMode();
      if (_hasScheduleConflict(allModes, candidate)) {
        setState(() {
          _errorMessage = 'This schedule overlaps with another active mode.';
        });
        return;
      }
    }

    final uniqueName = _resolveUniqueName(trimmedName, allModes);

    setState(() {
      _saving = true;
      _errorMessage = null;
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
      context.push('/modes/session', extra: toPersist);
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

  String _durationLabel(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0) {
      if (minutes == 0) {
        return '${hours}h';
      }
      return '${hours}h ${minutes}m';
    }
    return '$minutes min';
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
    final dayLabels = schedule.days.map((day) => _dayLabel(day)).join(', ');
    if (dayLabels.isEmpty) {
      return timeLabel;
    }
    return '$dayLabels \u2022 $timeLabel';
  }

  String _dayLabel(int day) {
    switch (day) {
      case 0:
        return 'Sun';
      case 1:
        return 'Mon';
      case 2:
        return 'Tue';
      case 3:
        return 'Wed';
      case 4:
        return 'Thu';
      case 5:
        return 'Fri';
      case 6:
        return 'Sat';
      default:
        return 'Day';
    }
  }

  String _whiteNoiseSubtitle() {
    if (!_draft.whiteNoise) {
      return 'Play soothing sound during session';
    }

    final sound = _draft.whiteNoiseSound;
    if (sound == null) {
      return 'Play soothing sound during session';
    }

    // Try to get the name from app assets
    return sound.when(
      appAsset: (assetPath, _) {
        // Find the sound in the white noise sounds list
        final whiteNoiseSounds = AppAssetSoundService.getWhiteNoiseSounds();
        final matchingSound = whiteNoiseSounds.firstWhere(
          (s) => s.assetPath == assetPath,
          orElse: () => const AppAssetSound(
            assetPath: '',
            title: 'Selected sound',
          ),
        );
        return matchingSound.title;
      },
      systemRingtone: (id, loop) => 'System ringtone',
      fileUri: (uri, _) {
        // Extract filename from URI
        final parts = uri.split('/');
        return parts.isNotEmpty ? parts.last : 'Custom sound';
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = !_draft.isNew;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit Mode' : 'Create Mode')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Type', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  IgnorePointer(
                    ignoring: _draft.isBuiltIn,
                    child: Opacity(
                      opacity: _draft.isBuiltIn ? 0.6 : 1,
                      child: SegmentedButton<ModeType>(
                        segments: const <ButtonSegment<ModeType>>[
                          ButtonSegment(
                            value: ModeType.preSleep,
                            label: Text('Pre-Sleep'),
                          ),
                          ButtonSegment(
                            value: ModeType.focus,
                            label: Text('Focus'),
                          ),
                          ButtonSegment(
                            value: ModeType.custom,
                            label: Text('Custom'),
                          ),
                        ],
                        selected: <ModeType>{_draft.type},
                        onSelectionChanged: (selection) {
                          if (selection.isNotEmpty) {
                            _handleTypeSelection(selection.first);
                          }
                        },
                      ),
                    ),
                  ),
                  if (_draft.isBuiltIn)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Built-in modes keep their original type.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  const SizedBox(height: 24),
                  NameField(
                    controller: _nameController,
                    labelText: 'Mode name',
                    hintText: 'Please fill in the mode name',
                    suffixIcon: const Icon(Icons.clear),
                    selectAllOnTap: false,
                    onChanged: (value) {
                      if (_errorMessage != null) {
                        setState(() {
                          _errorMessage = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 24),
                  OptionCard(
                    title: 'Schedule',
                    subtitle: _scheduleSubtitle(),
                    subtitleColor: AppColors.surfaceA60,
                    onTap: _draft.schedule.enabled ? _openScheduleEditor : null,
                    trailing: Switch.adaptive(
                      value: _draft.schedule.enabled,
                      onChanged: (value) async {
                        if (!mounted) {
                          return;
                        }
                        setState(() {
                          _draft = _draft.copyWith(
                            schedule: _draft.schedule.copyWith(enabled: value),
                          );
                        });
                        if (value) {
                          await _openScheduleEditor();
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  OptionCard(
                    title: 'Duration',
                    subtitle: _durationLabel(_draft.duration),
                    subtitleColor: AppColors.surfaceA60,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _selectDuration,
                  ),
                  const SizedBox(height: 16),
                  OptionCard(
                    icon: Icons.music_note,
                    title: 'White Noise',
                    subtitle: _whiteNoiseSubtitle(),
                    subtitleColor: AppColors.surfaceA60,
                    onTap: () async {
                      // Open sound picker modal for white noise selection
                      final result = await SoundPickerModal.show(
                        context,
                        initialSound:
                            _draft.whiteNoiseSound ??
                            const AlarmSound.appAsset(
                              assetPath:
                                  'assets/audio/white_noise/campfire.mp3',
                              loop: true,
                            ),
                        initialVolume: _draft.whiteNoiseVolume,
                        type: SoundPickerType.whiteNoise,
                      );

                      if (result != null && mounted) {
                        setState(() {
                          _draft = _draft.copyWith(
                            whiteNoiseSound: result.sound,
                            whiteNoiseVolume: result.volume,
                            whiteNoise:
                                true, // Enable white noise when a sound is selected
                          );
                        });
                      }
                    },
                    trailing: Switch.adaptive(
                      value: _draft.whiteNoise,
                      onChanged: (value) {
                        setState(() {
                          _draft = _draft.copyWith(whiteNoise: value);
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  OptionCard(
                    icon: Icons.block,
                    title: 'App Blocker',
                    subtitle: _draft.blockedPackages.isEmpty
                        ? 'No apps selected'
                        : '${_draft.blockedPackages.length} apps selected',
                    subtitleColor: AppColors.surfaceA60,
                    onTap: _editBlockedApps,
                    trailing: Switch.adaptive(
                      value: _draft.appBlockerEnabled,
                      onChanged: (value) {
                        setState(() {
                          _draft = _draft.copyWith(appBlockerEnabled: value);
                        });
                      },
                    ),
                  ),
                  if (_draft.appBlockerEnabled &&
                      _draft.blockedPackages.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(
                        top: 8,
                        left: 12,
                        right: 12,
                      ),
                      child: Text(
                        'No apps selected yet',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  OptionCard(
                    icon: Icons.notifications_off,
                    title: 'Do Not Disturb',
                    subtitle:
                        'Silence notifications (Android DND; stub for now)',
                    subtitleColor: AppColors.surfaceA60,
                    trailing: Switch.adaptive(
                      value: _draft.doNotDisturb,
                      onChanged: (value) {
                        setState(() {
                          _draft = _draft.copyWith(doNotDisturb: value);
                        });
                      },
                    ),
                    onTap: () {
                      setState(() {
                        _draft = _draft.copyWith(
                          doNotDisturb: !_draft.doNotDisturb,
                        );
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  OptionCard(
                    icon: Icons.lock,
                    title: 'Strict Mode',
                    subtitle: 'Prevent stopping early (UI-only in MVP)',
                    subtitleColor: AppColors.surfaceA60,
                    trailing: Switch.adaptive(
                      value: _draft.strictMode,
                      onChanged: (value) {
                        setState(() {
                          _draft = _draft.copyWith(strictMode: value);
                        });
                      },
                    ),
                    onTap: () {
                      setState(() {
                        _draft = _draft.copyWith(
                          strictMode: !_draft.strictMode,
                        );
                      });
                    },
                  ),
                  const SizedBox(height: 24),
                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        _errorMessage!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 80), // Space for fixed button
                ],
              ),
            ),
          ),

          // Save Button (Fixed at bottom)
          FixedSaveButton(onPressed: _save, isLoading: _saving),
        ],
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
    required this.appBlockerEnabled,
    required this.blockedPackages,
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
  final bool appBlockerEnabled;
  final List<String> blockedPackages;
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
      appBlockerEnabled: mode.appBlockerEnabled,
      blockedPackages: List<String>.from(mode.blockedPackages),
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
      appBlockerEnabled: appBlockerEnabled,
      blockedPackages: List<String>.from(blockedPackages),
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
      appBlockerEnabled: appBlockerEnabled,
      blockedPackages: List<String>.from(blockedPackages),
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
    double? whiteNoiseVolume,
    bool? appBlockerEnabled,
    List<String>? blockedPackages,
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
      whiteNoiseSound: whiteNoiseSound ?? this.whiteNoiseSound,
      whiteNoiseVolume: whiteNoiseVolume ?? this.whiteNoiseVolume,
      appBlockerEnabled: appBlockerEnabled ?? this.appBlockerEnabled,
      blockedPackages:
          blockedPackages ?? List<String>.from(this.blockedPackages),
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

class _AppPickerSheet extends StatefulWidget {
  const _AppPickerSheet({required this.initial});

  final List<String> initial;

  @override
  State<_AppPickerSheet> createState() => _AppPickerSheetState();
}

class _AppPickerSheetState extends State<_AppPickerSheet> {
  late List<String> _packages;
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _packages = List<String>.from(widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _addPackage() {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      return;
    }
    setState(() {
      if (!_packages.contains(value)) {
        _packages.add(value);
      }
      _controller.clear();
    });
  }

  void _removePackage(String package) {
    setState(() {
      _packages.remove(package);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Select apps to block',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: const InputDecoration(
                    hintText: 'Enter package name',
                  ),
                  onSubmitted: (_) => _addPackage(),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(onPressed: _addPackage, child: const Text('Add')),
            ],
          ),
          const SizedBox(height: 16),
          if (_packages.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('No apps selected'),
            )
          else
            SizedBox(
              height: 240,
              child: ListView.separated(
                itemBuilder: (context, index) {
                  final package = _packages[index];
                  return ListTile(
                    title: Text(package),
                    trailing: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => _removePackage(package),
                    ),
                  );
                },
                separatorBuilder: (context, _) => const Divider(height: 1),
                itemCount: _packages.length,
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_packages),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
