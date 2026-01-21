import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';

/// Mission card widget that displays a mission type with its details
class MissionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final String? status;
  final VoidCallback onTap;

  const MissionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    this.status,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isAvailable = status == null || status == 'Available';

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppTokens.radiusCard,
        child: Padding(
          padding: AppTokens.paddingCard,
          child: Row(
            children: [
              // Mission icon
              Container(
                padding: const EdgeInsets.all(AppTokens.s3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppTokens.rLg),
                ),
                child: Icon(icon, color: color, size: AppTokens.iconXl),
              ),
              const SizedBox(width: AppTokens.s4),
              // Mission details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(title, style: textTheme.titleLarge),
                        ),
                        if (!isAvailable && status != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.s2,
                              vertical: AppTokens.s1,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainer,
                              borderRadius: BorderRadius.circular(
                                AppTokens.rSm,
                              ),
                            ),
                            child: Text(
                              status!,
                              style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.s1),
                    Text(description, style: textTheme.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.s2),
              Icon(
                Icons.arrow_forward_ios,
                color: colorScheme.onSurfaceVariant,
                size: AppTokens.iconSm,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
