import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/features/modes/data/modes_repository.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/mode_templates.dart';
import 'package:willup/features/modes/presentation/mode_setting_screen.dart';

class ModesPage extends StatefulWidget {
  const ModesPage({super.key});

  @override
  State<ModesPage> createState() => _ModesPageState();
}

class _ModesPageState extends State<ModesPage> {
  final ModesRepository _repository = ModesRepository.instance;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await _repository.init();
    setState(() {
      _loading = false;
    });
  }

  IconData _iconForMode(Mode mode) {
    switch (mode.type) {
      case ModeType.preSleep:
        return Icons.nightlight_round;
      case ModeType.focus:
        return Icons.school;
      case ModeType.custom:
        return Icons.tune;
    }
  }

  String _subtitleForMode(Mode mode) {
    final durationMinutes = mode.duration.inMinutes;
    final hours = durationMinutes ~/ 60;
    final minutes = durationMinutes % 60;
    final parts = <String>[];
    if (hours > 0) {
      parts.add('${hours}h');
    }
    if (minutes > 0 || hours == 0) {
      parts.add('$minutes min');
    }
    if (mode.whiteNoise) {
      parts.add('White noise');
    }
    const separator = ' \u2022 ';
    return parts.join(separator);
  }

  Future<void> _openMode(Mode mode) async {
    final result = await context.push<bool>(
      '/modes/edit',
      extra: ModeSettingScreenArgs(mode: mode),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${mode.name} updated')));
    }
  }

  Future<void> _deleteMode(Mode mode) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete mode?'),
        content: Text('Delete "${mode.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    try {
      await _repository.delete(mode.id);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${mode.name} deleted')));
    } on StateError catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _startMode(Mode mode) {
    context.push('/modes/session', extra: mode);
  }

  Future<void> _createMode() async {
    final template = await showModalBottomSheet<ModeType>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TemplateCard(
                  icon: Icons.nightlight_round,
                  title: 'Pre-Sleep',
                  subtitle: 'Wind down with white noise',
                  onTap: () => Navigator.of(context).pop(ModeType.preSleep),
                ),
                const SizedBox(height: 12),
                _TemplateCard(
                  icon: Icons.school,
                  title: 'Focus',
                  subtitle: 'Block distractions and lock in',
                  onTap: () => Navigator.of(context).pop(ModeType.focus),
                ),
                const SizedBox(height: 12),
                _TemplateCard(
                  icon: Icons.tune,
                  title: 'Custom',
                  subtitle: 'Start from scratch',
                  onTap: () => Navigator.of(context).pop(ModeType.custom),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (template == null || !mounted) {
      return;
    }

    Mode draft;
    switch (template) {
      case ModeType.preSleep:
        draft = applyTemplate(ModeType.preSleep);
        break;
      case ModeType.focus:
        draft = applyTemplate(ModeType.focus);
        break;
      case ModeType.custom:
        draft = applyTemplate(ModeType.custom);
        break;
    }

    final result = await context.push<bool>(
      '/modes/edit',
      extra: ModeSettingScreenArgs(draft: draft),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Mode saved')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Modes')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ValueListenableBuilder<List<Mode>>(
                valueListenable: _repository.modes,
                builder: (context, modes, _) {
                  if (modes.isEmpty) {
                    return const Center(child: Text('No modes yet'));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemBuilder: (context, index) {
                      final mode = modes[index];
                      return _ModeListTile(
                        mode: mode,
                        icon: _iconForMode(mode),
                        subtitle: _subtitleForMode(mode),
                        onTap: () => _openMode(mode),
                        onStart: () => _startMode(mode),
                        onDelete: mode.isBuiltIn
                            ? null
                            : () => _deleteMode(mode),
                      );
                    },
                    separatorBuilder: (context, _) =>
                        const SizedBox(height: 12),
                    itemCount: modes.length,
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createMode,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _ModeListTile extends StatelessWidget {
  const _ModeListTile({
    required this.mode,
    required this.icon,
    required this.subtitle,
    required this.onTap,
    required this.onStart,
    this.onDelete,
  });

  final Mode mode;
  final IconData icon;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback onStart;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canDelete = onDelete != null;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(radius: 24, child: Icon(icon, size: 28)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(mode.name, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(subtitle, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  if (canDelete)
                    PopupMenuButton<String>(
                      onSelected: (_) => onDelete?.call(),
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Spacer(),
                  FilledButton.tonal(
                    onPressed: onStart,
                    child: const Text('Start Now'),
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

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
