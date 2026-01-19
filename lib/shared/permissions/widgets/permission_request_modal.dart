/// Permission Request Modal
///
/// A simple, clean modal for requesting a single permission at a time.
/// Shows icon, title, description, and Allow/Maybe Later buttons.
library;

import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';

/// Metadata for displaying a permission request
class PermissionDisplayInfo {
  const PermissionDisplayInfo({
    required this.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  /// Permission key (e.g., 'alarm.notification')
  final String key;

  /// Icon to display
  final IconData icon;

  /// User-facing title (e.g., 'Notification Access')
  final String title;

  /// Description explaining why this permission is needed
  final String description;
}

/// Result of a permission request modal
enum PermissionModalResult {
  /// User tapped "Allow Access"
  allow,

  /// User tapped "Maybe Later" or dismissed
  maybeLater,
}

/// A modal dialog for requesting a single permission
class PermissionRequestModal extends StatelessWidget {
  const PermissionRequestModal({
    super.key,
    required this.info,
  });

  final PermissionDisplayInfo info;

  /// Show the permission request modal
  ///
  /// Returns [PermissionModalResult.allow] if user wants to grant permission,
  /// or [PermissionModalResult.maybeLater] if user declined.
  static Future<PermissionModalResult> show(
    BuildContext context, {
    required PermissionDisplayInfo info,
  }) async {
    final result = await showDialog<PermissionModalResult>(
      context: context,
      barrierDismissible: false,
      barrierColor: AppColorsNew.scrim,
      builder: (context) => PermissionRequestModal(info: info),
    );
    return result ?? PermissionModalResult.maybeLater;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColorsNew.surface100,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.rLg),
      ),
      insetPadding: EdgeInsets.symmetric(horizontal: AppTokens.s6),
      child: Padding(
        padding: EdgeInsets.all(AppTokens.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: AppTokens.s4),
            // Icon with badge
            _buildIconWithBadge(),
            SizedBox(height: AppTokens.s6),
            // Title
            Text(
              info.title,
              style: TextStyle(
                fontSize: AppTokens.fontXl,
                fontWeight: FontWeight.w600,
                color: AppColorsNew.foreground,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppTokens.s3),
            // Description
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppTokens.s2),
              child: Text(
                info.description,
                style: TextStyle(
                  fontSize: AppTokens.fontBase,
                  color: AppColorsNew.foregroundLight,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(height: AppTokens.s7),
            // Allow Access button
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.of(context).pop(PermissionModalResult.allow);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColorsNew.brand,
                  foregroundColor: AppColorsNew.black,
                  padding: EdgeInsets.symmetric(vertical: AppTokens.s4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.rMd),
                  ),
                ),
                child: Text(
                  'Allow Access',
                  style: TextStyle(
                    fontSize: AppTokens.fontBase,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            SizedBox(height: AppTokens.s3),
            // Maybe Later button
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(PermissionModalResult.maybeLater);
              },
              style: TextButton.styleFrom(
                foregroundColor: AppColorsNew.foregroundLight,
                padding: EdgeInsets.symmetric(
                  vertical: AppTokens.s2,
                  horizontal: AppTokens.s4,
                ),
              ),
              child: Text(
                'Maybe Later',
                style: TextStyle(
                  fontSize: AppTokens.fontBase,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            SizedBox(height: AppTokens.s2),
          ],
        ),
      ),
    );
  }

  Widget _buildIconWithBadge() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Main icon circle
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: AppColorsNew.surface200,
            shape: BoxShape.circle,
          ),
          child: Icon(
            info.icon,
            size: 36,
            color: AppColorsNew.brand,
          ),
        ),
        // Badge
        Positioned(
          right: -4,
          bottom: -4,
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColorsNew.brand,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColorsNew.surface100,
                width: 3,
              ),
            ),
            child: Icon(
              Icons.check,
              size: 14,
              color: AppColorsNew.black,
            ),
          ),
        ),
      ],
    );
  }
}
