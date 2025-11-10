import 'package:flutter/material.dart';

/// Reusable banner widget for displaying full-screen permission request
///
/// This is a temporary widget that will be migrated to the onboarding flow
/// in the future. It is designed to be modular and easy to remove/relocate.
///
/// Usage:
/// ```dart
/// FullScreenPermissionBanner(
///   onRequestPermission: () async {
///     // Handle permission request
///   },
/// )
/// ```
///
/// TODO: Remove when onboarding flow is implemented
class FullScreenPermissionBanner extends StatelessWidget {
  /// Callback triggered when user taps the banner to request permission
  final VoidCallback onRequestPermission;

  const FullScreenPermissionBanner({
    super.key,
    required this.onRequestPermission,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.orange.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onRequestPermission,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.orange,
                size: 32,
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Permission Required',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Grant full-screen permission for alarms to work in background',
                      style: TextStyle(fontSize: 13, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: Colors.orange,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
