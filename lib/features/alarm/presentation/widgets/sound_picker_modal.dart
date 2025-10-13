import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:willup/core/services/system_ringtone_service.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';

/// Result from sound picker modal
class SoundPickerResult {
  const SoundPickerResult({required this.sound, required this.volume});

  final AlarmSound sound;
  final double volume; // 0.0 to 1.0

  Map<String, dynamic> toMap() {
    return {'sound': sound, 'volume': volume};
  }
}

/// SoundPickerModal bottom sheet for selecting alarm sound
/// Lists system ringtones and allows local music selection
class SoundPickerModal extends StatefulWidget {
  const SoundPickerModal({
    super.key,
    required this.initialSound,
    this.initialVolume = 0.8,
  });

  final AlarmSound initialSound;
  final double initialVolume;

  @override
  State<SoundPickerModal> createState() => _SoundPickerModalState();

  /// Show the sound picker modal and return selected sound and volume
  static Future<SoundPickerResult?> show(
    BuildContext context, {
    required AlarmSound initialSound,
    double initialVolume = 0.8,
  }) {
    return showModalBottomSheet<SoundPickerResult>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SoundPickerModal(
        initialSound: initialSound,
        initialVolume: initialVolume,
      ),
    );
  }
}

class _SoundPickerModalState extends State<SoundPickerModal> {
  AlarmSound? _selectedSound;
  AlarmSound?
  _temporarySound; // Temp selection before save in alarm tone screen
  String? _previewingId;
  bool _showAlarmToneList = false; // Navigation state
  List<SystemAlarmTone>? _systemAlarmTones;
  bool _isLoadingTones = false;

  @override
  void initState() {
    super.initState();
    _selectedSound = widget.initialSound;
    _loadSystemAlarmTones();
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

  @override
  void dispose() {
    _stopPreview();
    super.dispose();
  }

  Future<void> _stopPreview() async {
    if (_previewingId != null) {
      await SystemRingtoneService.stopRingtone();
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

    sound.when(
      systemRingtone: (id, loop) async {
        // Play using native method channel
        await SystemRingtoneService.playRingtone(id);
      },
      appAsset: (path, loop) async {
        // TODO: Play app asset sound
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

  Widget _buildSystemAlarmTones() {
    // Use temporary sound when in alarm tone list, otherwise use selected sound
    final currentSound = _showAlarmToneList ? _temporarySound : _selectedSound;

    if (_isLoadingTones) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_systemAlarmTones == null || _systemAlarmTones!.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'No system alarm tones available',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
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
                if (_showAlarmToneList) {
                  _temporarySound = AlarmSound.systemRingtone(
                    ringtoneId: tone.uri,
                    loop: true,
                  );
                } else {
                  _selectedSound = AlarmSound.systemRingtone(
                    ringtoneId: tone.uri,
                    loop: true,
                  );
                }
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

  @override
  Widget build(BuildContext context) {
    return _showAlarmToneList
        ? _buildAlarmToneList(context)
        : _buildMainSelection(context);
  }

  // Main selection screen: Alarm tone / Your Music
  Widget _buildMainSelection(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title
            Text(
              'Select Sound',
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Alarm tone option
            Card(
              child: ListTile(
                leading: const Icon(Icons.alarm, size: 32),
                title: const Text('Alarm tone'),
                subtitle: const Text('System default alarm sounds'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  setState(() {
                    _showAlarmToneList = true;
                    _temporarySound = _selectedSound;
                  });
                },
              ),
            ),
            const SizedBox(height: 12),

            // Your Music option
            Card(
              child: ListTile(
                leading: const Icon(Icons.library_music, size: 32),
                title: const Text('Your Music'),
                subtitle: const Text('Select from your music library'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await _selectLocalMusic();
                  if (_selectedSound != null) {
                    _onSave();
                  }
                },
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // Alarm tone list screen with system sounds
  Widget _buildAlarmToneList(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title
            Text(
              'Alarm Tones',
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),

            // Sound options list
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  // System alarm tones from native API
                  _buildSystemAlarmTones(),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Cancel and Save buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _showAlarmToneList = false;
                        _temporarySound = null;
                      });
                    },
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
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
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SoundListTile extends StatelessWidget {
  const _SoundListTile({
    required this.title,
    this.subtitle,
    required this.isSelected,
    this.isPreviewing = false,
    required this.onTap,
    this.onPreview,
  });

  final String title;
  final String? subtitle;
  final bool isSelected;
  final bool isPreviewing;
  final VoidCallback onTap;
  final VoidCallback? onPreview;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle!) : null,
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
