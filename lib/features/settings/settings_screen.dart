import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:willup/app/theme/accent_color_provider.dart';
import 'package:willup/app/theme/accent_palette.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/shared/widgets/settings_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final selected = ref.watch(accentColorProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.s4),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Accent Color',
                style: theme.textTheme.titleMedium,
              ),
              Flexible(
                child: Text(
                  selected.label,
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: AppTokens.s3),
          SettingsCard(
            padding: const EdgeInsets.all(AppTokens.s3),
            child: Wrap(
              spacing: AppTokens.s3,
              runSpacing: AppTokens.s3,
              children: accentColorOptions.map((option) {
                final isSelected = option.id == selected.id;
                return _AccentColorOption(
                  option: option,
                  isSelected: isSelected,
                  onTap: () => ref
                      .read(accentColorProvider.notifier)
                      .setAccentColor(option),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppTokens.s6),
          // Support section
          Text(
            'Support',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppTokens.s3),
          SettingsCard(
            child: ListTile(
              leading: const Icon(Icons.feedback_outlined),
              title: const Text('Send feedback'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/settings/feedback'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccentColorOption extends StatelessWidget {
  const _AccentColorOption({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  final AccentColorOption option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = isSelected
        ? theme.colorScheme.onSurface
        : AppColorsNew.borderDefault;
    final borderWidth = isSelected ? 3.0 : AppTokens.borderWidth;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.rFull),
      child: SizedBox(
        width: 52,
        height: 52,
        child: Center(
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: option.color,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: borderWidth),
              boxShadow: [
                BoxShadow(
                  color: AppColorsNew.black.withValues(alpha: 0.35),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: isSelected
                ? Icon(
                    Icons.check,
                    color: AppColorsNew.black,
                    size: AppTokens.iconMd,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
