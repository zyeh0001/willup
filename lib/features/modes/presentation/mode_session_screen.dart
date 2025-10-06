import 'dart:async';

import 'package:flutter/material.dart';
import 'package:willup/features/modes/domain/mode.dart';

class ModeSessionScreen extends StatefulWidget {
  const ModeSessionScreen({super.key, required this.mode});

  final Mode mode;

  @override
  State<ModeSessionScreen> createState() => _ModeSessionScreenState();
}

class _ModeSessionScreenState extends State<ModeSessionScreen> {
  late Duration _remaining;
  Timer? _timer;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _remaining = widget.mode.duration;
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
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

  void _finishSession() {
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.mode.name)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 48),
              Text(
                _completed ? 'Session Complete' : 'Session in Progress',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 24),
              Text(
                _format(_remaining),
                style: theme.textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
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
                enabled: widget.mode.appBlockerEnabled,
                subtitle: widget.mode.blockedPackages.isEmpty
                    ? 'No apps selected'
                    : '${widget.mode.blockedPackages.length} apps blocked',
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
              const Spacer(),
              if (!widget.mode.strictMode)
                FilledButton.tonal(
                  onPressed: _finishSession,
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
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              FilledButton(
                onPressed: _completed ? _finishSession : null,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Finish'),
              ),
            ],
          ),
        ),
      ),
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
