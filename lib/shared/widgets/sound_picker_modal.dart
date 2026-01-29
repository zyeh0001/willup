import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/core/services/system_ringtone_service.dart';
import 'package:willup/core/services/app_asset_sound_service.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/shared/widgets/primary_button.dart';
import 'package:willup/shared/widgets/option_card.dart';

/// Configuration for sound picker type
enum SoundPickerType {
  alarm, // For alarm sounds - shows system ringtones + app assets + local music
  whiteNoise, // For white noise - shows only app assets (no system ringtones or local music)
}

/// Result from sound picker modal
class SoundPickerResult {
  const SoundPickerResult({required this.sound, required this.volume});

  final AlarmSound sound;
  final double volume; // 0.0 to 1.0

  Map<String, dynamic> toMap() {
    return {'sound': sound, 'volume': volume};
  }
}

/// Optional extra option for custom callers (e.g., external music)
class SoundPickerExtraOption {
  const SoundPickerExtraOption({
    required this.title,
    this.isInitiallySelected = false,
  });

  final String title;
  final bool isInitiallySelected;
}

/// SoundPickerModal bottom sheet for selecting sounds
/// Configurable for different sound types (alarm or white noise)
class SoundPickerModal extends StatefulWidget {
  const SoundPickerModal({
    super.key,
    required this.initialSound,
    this.initialVolume = 0.8,
    this.type = SoundPickerType.alarm,
    this.title,
    this.showExternalOption = false,
    this.onSelectExternal,
    this.initialExternalSelected = false,
    this.extraSectionTitle,
    this.extraOptions,
    this.onExtraOptionSaved,
    this.autoApply = false,
    this.onChanged,
  }) : assert(
         !autoApply || onChanged != null,
         'onChanged must be provided when autoApply is true',
       );

  final AlarmSound initialSound;
  final double initialVolume;
  final SoundPickerType type;
  final String? title;
  final bool showExternalOption;
  final VoidCallback? onSelectExternal;
  final bool initialExternalSelected;
  final String? extraSectionTitle;
  final List<SoundPickerExtraOption>? extraOptions;
  final void Function(SoundPickerExtraOption option)? onExtraOptionSaved;
  final bool autoApply;
  final ValueChanged<SoundPickerResult>? onChanged;

  @override
  State<SoundPickerModal> createState() => _SoundPickerModalState();

  /// Show the sound picker modal and return selected sound and volume
  ///
  /// When invoked during an active Mode session, callers may treat the result
  /// as a session-only override and choose whether to persist it afterward.
  static Future<SoundPickerResult?> show(
    BuildContext context, {
    required AlarmSound initialSound,
    double initialVolume = 0.8,
    SoundPickerType type = SoundPickerType.alarm,
    String? title,
    bool showExternalOption = false,
    VoidCallback? onSelectExternal,
    bool initialExternalSelected = false,
    String? extraSectionTitle,
    List<SoundPickerExtraOption>? extraOptions,
    void Function(SoundPickerExtraOption option)? onExtraOptionSaved,
    bool autoApply = false,
    ValueChanged<SoundPickerResult>? onChanged,
  }) {
    assert(
      !autoApply || onChanged != null,
      'onChanged must be provided when autoApply is true',
    );
    return showModalBottomSheet<SoundPickerResult>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SoundPickerModal(
        initialSound: initialSound,
        initialVolume: initialVolume,
        type: type,
        title: title,
        showExternalOption: showExternalOption,
        onSelectExternal: onSelectExternal,
        initialExternalSelected: initialExternalSelected,
        extraSectionTitle: extraSectionTitle,
        extraOptions: extraOptions,
        onExtraOptionSaved: onExtraOptionSaved,
        autoApply: autoApply,
        onChanged: onChanged,
      ),
    );
  }
}

class _SoundPickerModalState extends State<SoundPickerModal> {
  AlarmSound? _selectedSound;
  AlarmSound?
  _temporarySound; // Temp selection before save in alarm tone screen
  String? _previewingId;
  bool _showSoundList = false; // Navigation state
  List<SystemAlarmTone>? _systemAlarmTones;
  List<AppAssetSound>? _appAssetSounds;
  bool _isLoadingTones = false;
  bool _useExternalMusicSelected = false;
  int? _selectedExtraOptionIndex;

  // Audio player for app asset preview playback
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _selectedSound = widget.initialSound;
    _useExternalMusicSelected = widget.initialExternalSelected;
    if (_useExternalMusicSelected) {
      _selectedSound = null;
      // If external music is selected, set the first extra option as selected
      if (widget.extraOptions != null && widget.extraOptions!.isNotEmpty) {
        _selectedExtraOptionIndex = 0;
      }
    }
    if (widget.extraOptions != null && widget.extraOptions!.isNotEmpty) {
      final initialIndex = widget.extraOptions!.indexWhere(
        (option) => option.isInitiallySelected,
      );
      if (initialIndex != -1) {
        _selectedExtraOptionIndex = initialIndex;
        _selectedSound = null;
      }
    }
    if (widget.type == SoundPickerType.alarm) {
      _loadSystemAlarmTones();
    }
    _loadAppAssetSounds();
  }

  Future<void> _loadSystemAlarmTones() async {
    if (!mounted) return;

    setState(() {
      _isLoadingTones = true;
    });

    try {
      final tones = await SystemRingtoneService.getSystemAlarmTones();
      if (mounted) {
        setState(() {
          _systemAlarmTones = tones;
          _isLoadingTones = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _systemAlarmTones = [];
          _isLoadingTones = false;
        });
      }
    }
  }

  void _loadAppAssetSounds() {
    _appAssetSounds = widget.type == SoundPickerType.alarm
        ? AppAssetSoundService.getAlarmSounds()
        : AppAssetSoundService.getWhiteNoiseSounds();
  }

  @override
  void dispose() {
    _stopPreview();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _stopPreview() async {
    if (_previewingId != null) {
      await SystemRingtoneService.stopRingtone();
      await _audioPlayer.stop();
      if (mounted) {
        setState(() {
          _previewingId = null;
        });
      }
    }
  }

  Future<void> _previewSound(AlarmSound sound) async {
    await _stopPreview();

    if (!mounted) return;

    setState(() {
      _previewingId = sound.when(
        systemRingtone: (id, _) => id,
        appAsset: (path, _) => path,
        fileUri: (uri, _) => uri,
      );
    });

    await sound.when(
      systemRingtone: (id, loop) async {
        // Play using native method channel
        await SystemRingtoneService.playRingtone(id);
      },
      appAsset: (path, loop) async {
        // Play app asset sound using just_audio
        try {
          debugPrint('Attempting to play asset: $path');

          // Reset player to clean state
          await _audioPlayer.stop();

          // Set loop mode
          await _audioPlayer.setLoopMode(loop ? LoopMode.one : LoopMode.off);

          // Load and play the asset (just_audio expects full asset path)
          await _audioPlayer.setAsset(path);
          await _audioPlayer.play();
          debugPrint('Asset playback started successfully');
        } catch (e, stackTrace) {
          // Handle error (e.g., asset not found)
          debugPrint('Error playing asset sound: $e');
          debugPrint('Stack trace: $stackTrace');
          if (mounted) {
            setState(() {
              _previewingId = null;
            });
          }
        }
      },
      fileUri: (uri, loop) async {
        // Play using native method channel
        await SystemRingtoneService.playRingtone(uri);
      },
    );
  }

  Future<void> _selectLocalMusic() async {
    await _stopPreview();

    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) {
      return;
    }

    final file = result.files.first;
    if (file.path == null) {
      return;
    }

    if (!mounted) return;

    setState(() {
      _selectedSound = AlarmSound.fileUri(uri: file.path!, loop: true);
    });
  }

  void _onSave() {
    if (_selectedSound != null) {
      Navigator.of(context).pop(
        SoundPickerResult(sound: _selectedSound!, volume: widget.initialVolume),
      );
    }
  }

  SoundPickerResult _resultForSound(AlarmSound sound) {
    return SoundPickerResult(sound: sound, volume: widget.initialVolume);
  }

  void _handleSoundSelection(AlarmSound sound, {bool fromList = false}) {
    setState(() {
      if (fromList) {
        _temporarySound = sound;
        if (widget.autoApply) {
          _selectedSound = sound;
        }
      } else {
        _selectedSound = sound;
      }
      _useExternalMusicSelected = false;
      _selectedExtraOptionIndex = null;
    });

    if (widget.autoApply) {
      widget.onChanged?.call(_resultForSound(sound));
    }
  }

  Widget _buildSystemAlarmTones() {
    // Use temporary sound when in alarm tone list, otherwise use selected sound
    final currentSound = _showSoundList ? _temporarySound : _selectedSound;

    if (_isLoadingTones) {
      return const Padding(
        padding: EdgeInsets.all(AppTokens.s6),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_systemAlarmTones == null || _systemAlarmTones!.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(AppTokens.s6),
        child: Text(
          'No system alarm tones available',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColorsNew.foregroundMuted),
        ),
      );
    }

    return Column(
      children: _systemAlarmTones!.map((tone) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _SoundListTile(
            title: tone.title,
            isSelected:
                currentSound?.when(
                  systemRingtone: (id, _) => id == tone.uri,
                  appAsset: (_, _) => false,
                  fileUri: (_, _) => false,
                ) ??
                false,
            isPreviewing: _previewingId == tone.uri,
            onTap: () {
              setState(() {
                _handleSoundSelection(
                  AlarmSound.systemRingtone(ringtoneId: tone.uri, loop: true),
                  fromList: _showSoundList,
                );
              });
            },
            onPreview: () {
              // If already previewing this tone, stop it. Otherwise play it.
              if (_previewingId == tone.uri) {
                _stopPreview();
              } else {
                _previewSound(
                  AlarmSound.systemRingtone(ringtoneId: tone.uri, loop: true),
                );
              }
            },
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAppAssetSounds() {
    // Use temporary sound when in sound list, otherwise use selected sound
    final currentSound = _showSoundList ? _temporarySound : _selectedSound;

    if (_appAssetSounds == null || _appAssetSounds!.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: _appAssetSounds!.map((sound) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _SoundListTile(
            title: sound.title,
            isSelected:
                currentSound?.when(
                  systemRingtone: (_, _) => false,
                  appAsset: (path, _) => path == sound.assetPath,
                  fileUri: (_, _) => false,
                ) ??
                false,
            isPreviewing: _previewingId == sound.assetPath,
            onTap: () {
              setState(() {
                _handleSoundSelection(
                  AlarmSound.appAsset(assetPath: sound.assetPath, loop: true),
                  fromList: _showSoundList,
                );
              });
            },
            onPreview: () {
              // If already previewing this sound, stop it. Otherwise play it.
              if (_previewingId == sound.assetPath) {
                _stopPreview();
              } else {
                _previewSound(
                  AlarmSound.appAsset(assetPath: sound.assetPath, loop: true),
                );
              }
            },
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    // For white noise, show the sound list directly (no main selection screen)
    if (widget.type == SoundPickerType.whiteNoise) {
      return _buildSoundList(context);
    }

    // For alarm sounds, show main selection or sound list based on navigation state
    return _showSoundList
        ? _buildSoundList(context)
        : _buildMainSelection(context);
  }

  // Main selection screen: Alarm tone / Your Music (only for alarm type)
  Widget _buildMainSelection(BuildContext context) {
    final theme = Theme.of(context);
    final screenHeight = MediaQuery.of(context).size.height;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: screenHeight * 0.6, // Limit to 60% of screen height
        ),
        child: Padding(
          padding: AppTokens.paddingCard,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title
              Text(
                widget.title ?? 'Select Sound',
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTokens.s6),

              OptionCard(
                icon: Icons.alarm,
                iconSize: AppTokens.iconXl,
                title: 'Alarm tone',
                subtitle: 'System and app alarm sounds',
                backgroundColor: AppColorsNew.surface100,
                trailing: const Icon(Icons.chevron_right),
                margin: EdgeInsets.zero,
                onTap: () {
                  setState(() {
                    _showSoundList = true;
                    _temporarySound = _selectedSound;
                  });
                },
              ),
              const SizedBox(height: AppTokens.s3),

              // Your Music option
              OptionCard(
                icon: Icons.library_music,
                iconSize: AppTokens.iconXl,
                title: 'Your Music',
                subtitle: 'Select from your music library',
                backgroundColor: AppColorsNew.surface100,
                trailing: const Icon(Icons.chevron_right),
                margin: EdgeInsets.zero,
                onTap: () async {
                  await _selectLocalMusic();
                  if (_selectedSound != null) {
                    if (widget.autoApply) {
                      widget.onChanged?.call(_resultForSound(_selectedSound!));
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                    } else {
                      _onSave();
                    }
                  }
                },
              ),
              const SizedBox(height: AppTokens.s6),
            ],
          ),
        ),
      ),
    );
  }

  // Sound list screen with app and system sounds
  Widget _buildSoundList(BuildContext context) {
    final theme = Theme.of(context);
    final isWhiteNoise = widget.type == SoundPickerType.whiteNoise;
    final screenHeight = MediaQuery.of(context).size.height;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: screenHeight * 0.6, // Limit to 60% of screen height
        ),
        child: Padding(
          padding: AppTokens.paddingCard,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title
              Text(
                widget.title ?? (isWhiteNoise ? 'White Noise' : 'Alarm Tones'),
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTokens.s2),

              // Sound options list
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    if (isWhiteNoise &&
                        widget.showExternalOption &&
                        widget.onSelectExternal != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppTokens.s2,
                          left: AppTokens.s2,
                        ),
                        child: Text(
                          'Use External Music',
                          style: const TextStyle(
                            fontSize: AppTokens.fontBase,
                            fontWeight: FontWeight.w600,
                            color: AppColorsNew.foregroundMuted,
                          ),
                        ),
                      ),
                      _SoundListTile(
                        title: 'Play from Spotify/YouTube/etc.',
                        isSelected: _useExternalMusicSelected,
                        onTap: () {
                          setState(() {
                            _useExternalMusicSelected = true;
                            _selectedSound = null;
                            _selectedExtraOptionIndex = null;
                          });
                        },
                      ),
                      const SizedBox(height: AppTokens.s2),
                    ],

                    if (widget.extraOptions != null &&
                        widget.extraOptions!.isNotEmpty) ...[
                      if (widget.extraSectionTitle != null)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppTokens.s2,
                            left: AppTokens.s2,
                          ),
                          child: Text(
                            widget.extraSectionTitle!,
                            style: const TextStyle(
                              fontSize: AppTokens.fontBase,
                              fontWeight: FontWeight.w600,
                              color: AppColorsNew.foregroundMuted,
                            ),
                          ),
                        ),
                      ...widget.extraOptions!.asMap().entries.map((entry) {
                        final index = entry.key;
                        final option = entry.value;
                        final isSelected = _selectedExtraOptionIndex == index;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _SoundListTile(
                            title: option.title,
                            isSelected: isSelected,
                            onTap: () {
                              setState(() {
                                _selectedExtraOptionIndex = index;
                                _useExternalMusicSelected = false;
                                _selectedSound = null;
                              });
                              // In autoApply mode, immediately call the callback
                              if (widget.autoApply &&
                                  widget.onExtraOptionSaved != null) {
                                widget.onExtraOptionSaved!(option);
                              }
                            },
                          ),
                        );
                      }),
                      const SizedBox(height: AppTokens.s2),
                    ],

                    // App asset sounds
                    if (_appAssetSounds != null &&
                        _appAssetSounds!.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppTokens.s2,
                          left: AppTokens.s2,
                        ),
                        child: Text(
                          isWhiteNoise ? 'Available Sounds' : 'Willup Sounds',
                          style: const TextStyle(
                            fontSize: AppTokens.fontBase,
                            fontWeight: FontWeight.w600,
                            color: AppColorsNew.foregroundMuted,
                          ),
                        ),
                      ),
                      _buildAppAssetSounds(),
                      if (!isWhiteNoise) const SizedBox(height: AppTokens.s4),
                    ],

                    // System alarm tones from native API (only for alarm type)
                    if (!isWhiteNoise &&
                        _systemAlarmTones != null &&
                        _systemAlarmTones!.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.only(
                          bottom: AppTokens.s2,
                          left: AppTokens.s2,
                        ),
                        child: Text(
                          'System Sounds',
                          style: TextStyle(
                            fontSize: AppTokens.fontBase,
                            fontWeight: FontWeight.w600,
                            color: AppColorsNew.foregroundMuted,
                          ),
                        ),
                      ),
                      _buildSystemAlarmTones(),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.s4),

              // Cancel and Save buttons (or just Save for white noise)
              if (!widget.autoApply)
                if (isWhiteNoise)
                  PrimaryButton(
                    label: 'Save',
                    size: PrimaryButtonSize.compact,
                    onPressed: () {
                      if (_useExternalMusicSelected) {
                        widget.onSelectExternal?.call();
                        Navigator.of(context).pop();
                      } else if (_selectedExtraOptionIndex != null &&
                          widget.extraOptions != null &&
                          widget.onExtraOptionSaved != null) {
                        final option =
                            widget.extraOptions![_selectedExtraOptionIndex!];
                        widget.onExtraOptionSaved!(option);
                        Navigator.of(context).pop();
                      } else if (_selectedSound != null) {
                        Navigator.of(context).pop(
                          SoundPickerResult(
                            sound: _selectedSound!,
                            volume: widget.initialVolume,
                          ),
                        );
                      }
                    },
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: PrimaryButton(
                          label: 'Cancel',
                          variant: PrimaryButtonVariant.outlined,
                          size: PrimaryButtonSize.compact,
                          onPressed: () {
                            setState(() {
                              _showSoundList = false;
                              _temporarySound = null;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: AppTokens.s3),
                      Expanded(
                        child: PrimaryButton(
                          label: 'Save',
                          size: PrimaryButtonSize.compact,
                          onPressed: () {
                            if (_temporarySound != null) {
                              Navigator.of(context).pop(
                                SoundPickerResult(
                                  sound: _temporarySound!,
                                  volume: widget.initialVolume,
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoundListTile extends StatelessWidget {
  const _SoundListTile({
    required this.title,
    required this.isSelected,
    this.isPreviewing = false,
    required this.onTap,
    this.onPreview,
  });

  final String title;
  final bool isSelected;
  final bool isPreviewing;
  final VoidCallback onTap;
  final VoidCallback? onPreview;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onPreview != null)
            IconButton(
              icon: Icon(isPreviewing ? Icons.stop_circle : Icons.play_circle),
              onPressed: onPreview,
            ),
          Icon(
            isSelected ? Icons.check_circle : Icons.circle_outlined,
            color: isSelected ? Theme.of(context).colorScheme.primary : null,
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}
