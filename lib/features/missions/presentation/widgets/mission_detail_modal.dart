import 'package:flutter/material.dart';
import 'package:willup/app/theme/dark_theme.dart';

/// Reusable bottom sheet modal for mission details and configuration
/// Shows mission example, description, configuration options, and action buttons
class MissionDetailModal extends StatelessWidget {
  /// Icon to display in the example section
  final IconData exampleIcon;

  /// Title of the mission
  final String title;

  /// Optional configuration widget (if mission has configuration options)
  /// If null, shows "Nothing to configure"
  final Widget? configurationWidget;

  /// Callback when "Try Out" button is pressed
  final VoidCallback onTryOut;

  /// Callback when "Save" button is pressed
  final VoidCallback onSave;

  /// Color theme for the example icon
  final Color? iconColor;

  /// Whether to show the confirm action (selection flows only)
  final bool showSaveButton;

  const MissionDetailModal({
    super.key,
    required this.exampleIcon,
    required this.title,
    this.configurationWidget,
    required this.onTryOut,
    required this.onSave,
    this.iconColor,
    this.showSaveButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxConfigHeight = MediaQuery.of(context).size.height * 0.45;
    final effectiveIconColor = iconColor ?? theme.colorScheme.primary;

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Title - draggable to dismiss
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
          ),

          // Example section with large icon - Full width background - draggable to dismiss
          Container(
            padding: const EdgeInsets.symmetric(vertical: 32),
            color: AppColors.surfaceA30,
            child: Center(
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: effectiveIconColor.withValues(alpha: 0.15),
                  border: Border.all(color: effectiveIconColor, width: 3),
                ),
                child: Icon(exampleIcon, size: 60, color: effectiveIconColor),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Scrollable content section - capped height so tall configs scroll
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxConfigHeight),
              child: SingleChildScrollView(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Configuration section
                    if (configurationWidget != null)
                      configurationWidget!
                    else
                      Column(
                        children: [
                          Icon(
                            Icons.settings,
                            size: 48,
                            color: AppColors.surfaceA60,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Nothing to configure',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: AppColors.surfaceA60,
                            ),
                          ),
                        ],
                      ),

                    const SizedBox(height: 24),

                    if (showSaveButton)
                      Row(
                        children: [
                          Expanded(
                            child: _TryOutButton(
                              color: effectiveIconColor,
                              onPressed: onTryOut,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: onSave,
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                backgroundColor: effectiveIconColor,
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Confirm',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      _TryOutButton(
                        color: effectiveIconColor,
                        onPressed: onTryOut,
                      ),

                    // Bottom padding for better spacing in modal
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Helper function to show the mission detail modal
Future<T?> showMissionDetailModal<T>({
  required BuildContext context,
  required IconData exampleIcon,
  required String title,
  Widget? configurationWidget,
  required void Function(BuildContext bottomSheetContext) onTryOut,
  required void Function(BuildContext bottomSheetContext) onSave,
  Color? iconColor,
  bool showSaveButton = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => MissionDetailModal(
      exampleIcon: exampleIcon,
      title: title,
      configurationWidget: configurationWidget,
      onTryOut: () => onTryOut(sheetContext),
      onSave: () => onSave(sheetContext),
      iconColor: iconColor,
      showSaveButton: showSaveButton,
    ),
  );
}

class _TryOutButton extends StatelessWidget {
  const _TryOutButton({required this.color, required this.onPressed});

  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        foregroundColor: color,
        side: BorderSide(color: color, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: const Text(
        'Try Out',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
