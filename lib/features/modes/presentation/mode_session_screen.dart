import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:willup/features/modes/domain/app_blocker_session_manager.dart';
import 'package:willup/features/modes/domain/block_attempt_log.dart';
import 'package:willup/features/modes/domain/blocked_target.dart';
import 'package:willup/features/modes/domain/mode.dart';

class ModeSessionScreen extends StatefulWidget {
  const ModeSessionScreen({super.key, required this.mode});

  final Mode mode;

  @override
  State<ModeSessionScreen> createState() => _ModeSessionScreenState();
}

class _ModeSessionScreenState extends State<ModeSessionScreen> {
  static const int _maxRecentBlocks = 20;

  late Duration _remaining;
  Timer? _timer;
  bool _completed = false;
  late final AppBlockerSessionManager _sessionManager;
  StreamSubscription<BlockAttemptLog>? _blockListener;
  List<BlockAttemptLog> _recentBlocks = <BlockAttemptLog>[];
  bool _appBlockerReady = false;
  bool _appBlockerActive = false;
  bool _recentBlocksExpanded = false;
  bool _sessionStopped = false;

  @override
  void initState() {
    super.initState();
    _remaining = widget.mode.duration;
    _sessionManager = AppBlockerSessionManager();
    unawaited(_sessionManager.setDebugLoggingEnabled(kDebugMode));
    _startCountdown();
    _initAppBlocker();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _blockListener?.cancel();
    unawaited(_sessionManager.dispose());
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _remaining -= const Duration(seconds: 1);
        if (_remaining.isNegative || _remaining == Duration.zero) {
          _remaining = Duration.zero;
          _completed = true;
          timer.cancel();
        }
      });
    });
  }

  String _format(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    final buffer = StringBuffer();
    if (hours > 0) {
      buffer.write(hours.toString().padLeft(2, '0'));
      buffer.write(':');
    }
    buffer.write(minutes.toString().padLeft(2, '0'));
    buffer.write(':');
    buffer.write(seconds.toString().padLeft(2, '0'));
    return buffer.toString();
  }

  Future<void> _stopAppBlocker() async {
    if (_sessionStopped) {
      return;
    }
    _sessionStopped = true;
    await _blockListener?.cancel();
    _blockListener = null;
    try {
      await _sessionManager.stopSession(widget.mode.id);
    } catch (error, stackTrace) {
      debugPrint('ModeSessionScreen: stop session failed $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _finishSession() async {
    await _stopAppBlocker();
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(true);
  }

  Future<void> _initAppBlocker() async {
    final bool supported =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    if (!supported) {
      return;
    }
    final settings = widget.mode.appBlocker;
    if (!settings.enabled || settings.blockedTargets.isEmpty) {
      return;
    }
    try {
      final snapshot = await _sessionManager.startSession(
        modeId: widget.mode.id,
        settings: settings,
        strictMode: widget.mode.strictMode,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _appBlockerReady = true;
        _appBlockerActive = snapshot.allGranted;
      });
      if (!snapshot.allGranted) {
        return;
      }
      _blockListener = _sessionManager.events.listen((event) {
        if (!mounted) {
          return;
        }
        setState(() {
          _recentBlocks = <BlockAttemptLog>[event, ..._recentBlocks];
          if (_recentBlocks.length > _maxRecentBlocks) {
            _recentBlocks = _recentBlocks.sublist(0, _maxRecentBlocks);
          }
        });
        _showBlockSnack(event);
      });
    } catch (error, stackTrace) {
      debugPrint('ModeSessionScreen: failed to start App Blocker $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        _appBlockerReady = true;
        _appBlockerActive = false;
      });
    }
  }

  void _showBlockSnack(BlockAttemptLog log) {
    final surface = _surfaceLabel(log.surface);
    final targetLabel = log.targetId;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Blocked $targetLabel ($surface)'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _appBlockerSubtitle() {
    final settings = widget.mode.appBlocker;
    if (!settings.enabled) {
      return 'Disabled';
    }
    if (settings.blockedTargets.isEmpty) {
      return 'Enabled · No selections yet';
    }
    final apps = settings.blockedTargets
        .where((target) => target.type == BlockedTargetType.app)
        .length;
    final websites = settings.blockedTargets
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
    if (!_appBlockerReady) {
      return 'Preparing · $summary';
    }
    if (!_appBlockerActive) {
      return 'Action required · Permissions missing';
    }
    return 'Active · $summary';
  }

  String _surfaceLabel(BlockSurface surface) {
    switch (surface) {
      case BlockSurface.fullScreen:
        return 'full screen';
      case BlockSurface.splitScreen:
        return 'split-screen';
      case BlockSurface.popUp:
        return 'pop-up';
      case BlockSurface.webView:
        return 'webview';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return WillPopScope(
      onWillPop: () async {
        await _stopAppBlocker();
        return true;
      },
      child: Scaffold(
        appBar: AppBar(title: Text(widget.mode.name)),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 24),
                        Center(
                          child: Text(
                            _completed
                                ? 'Session Complete'
                                : 'Session in Progress',
                            style: theme.textTheme.headlineSmall,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: Text(
                            _format(_remaining),
                            style: theme.textTheme.displayMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        _SessionStatusTile(
                          icon: Icons.music_note,
                          title: 'White Noise',
                          enabled: widget.mode.whiteNoise,
                        ),
                        const SizedBox(height: 12),
                        _SessionStatusTile(
                          icon: Icons.block,
                          title: 'App Blocker',
                          enabled:
                              widget.mode.appBlocker.enabled && _appBlockerActive,
                          subtitle: _appBlockerSubtitle(),
                        ),
                        const SizedBox(height: 12),
                        _SessionStatusTile(
                          icon: Icons.notifications_off,
                          title: 'Do Not Disturb',
                          enabled: widget.mode.doNotDisturb,
                        ),
                        const SizedBox(height: 12),
                        _SessionStatusTile(
                          icon: Icons.lock,
                          title: 'Strict Mode',
                          enabled: widget.mode.strictMode,
                          subtitle: widget.mode.strictMode
                              ? 'Stop disabled during strict mode'
                              : 'You may stop anytime',
                        ),
                        _buildRecentBlocksSection(theme),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
                if (!widget.mode.strictMode)
                  FilledButton.tonal(
                    onPressed: () => unawaited(_finishSession()),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Stop'),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Strict Mode enabled — Stop is hidden',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed:
                      _completed ? () => unawaited(_finishSession()) : null,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Finish'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecentBlocksSection(ThemeData theme) {
    if (_recentBlocks.isEmpty) {
      return const SizedBox.shrink();
    }
    final countLabel = _recentBlocks.length > 99
        ? '99+'
        : '${_recentBlocks.length}';
    final chevron = _recentBlocksExpanded
        ? Icons.expand_less
        : Icons.expand_more;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _recentBlocksExpanded = !_recentBlocksExpanded;
            });
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Row(
              children: [
                const Icon(Icons.shield_moon_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Recent blocks',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer.withAlpha(56),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(countLabel, style: theme.textTheme.labelSmall),
                ),
                const SizedBox(width: 8),
                Icon(chevron),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: _recentBlocksExpanded
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const ClampingScrollPhysics(),
                      itemCount: _recentBlocks.length,
                      separatorBuilder: (context, _) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final log = _recentBlocks[index];
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.shield_moon),
                            title: Text(log.targetId),
                            subtitle: Text(
                              '${_surfaceLabel(log.surface)} · ${log.timestamp.toLocal().toString().substring(11, 19)}',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _SessionStatusTile extends StatelessWidget {
  const _SessionStatusTile({
    required this.icon,
    required this.title,
    required this.enabled,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final bool enabled;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: subtitle != null ? Text(subtitle!) : null,
        trailing: Icon(
          enabled ? Icons.check_circle : Icons.cancel,
          color: enabled ? Colors.green : Colors.grey,
        ),
      ),
    );
  }
}
