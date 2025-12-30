import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

/// Scaffold with bottom navigation bar for primary feature pages
///
/// This widget wraps Alarms, Missions, Sleep Timer, Modes, and Settings pages
/// with a clean, minimal bottom navigation bar using theme colors exclusively.
///
/// Design: Clean, flat aesthetic with no elevation or indicators.
/// All colors are derived from Theme.of(context) - NO hardcoded colors.
class ScaffoldWithNavBar extends StatelessWidget {
  /// The navigation shell provided by StatefulShellRoute
  final StatefulNavigationShell navigationShell;
  static const MethodChannel _platformChannel =
      MethodChannel('com.example.willup/alarm');

  const ScaffoldWithNavBar({
    super.key,
    required this.navigationShell,
  });

  /// Navigate to a specific tab by index
  void _goBranch(int index) {
    navigationShell.goBranch(
      index,
      // Preserve the current location when switching branches
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  Future<bool> _backgroundAppIfPossible() async {
    if (!Platform.isAndroid) {
      return false;
    }
    try {
      await _platformChannel.invokeMethod('moveTaskToBack');
      return true;
    } catch (_) {
      // Ignore errors; fallback to default behavior.
      return false;
    }
  }

  Future<void> _handlePop(BuildContext context, bool didPop) async {
    // If the pop already happened (router could pop), just return
    if (didPop) {
      return;
    }

    // Otherwise, try to background the app on Android
    await _backgroundAppIfPossible();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final router = GoRouter.of(context);

    return PopScope(
      canPop: router.canPop(),
      onPopInvokedWithResult: (didPop, result) => _handlePop(context, didPop),
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: Theme(
          data: theme.copyWith(
            splashFactory: InkRipple.splashFactory,
            splashColor: theme.colorScheme.primary.withValues(alpha: 0.2),
            highlightColor: Colors.transparent,
          ),
          child: BottomNavigationBar(
            type: BottomNavigationBarType.fixed, // Keeps icons stable
            backgroundColor:
                theme.scaffoldBackgroundColor, // Theme-based background
            selectedItemColor:
                theme.colorScheme.primary, // Active tab from theme
            unselectedItemColor:
                theme.colorScheme.onSurface.withValues(alpha: 0.6), // Theme-based muted
            selectedFontSize: 12,
            unselectedFontSize: 12,
            elevation: 0, // Flat design, no shadow
            enableFeedback: false, // Disable haptic feedback
            currentIndex: navigationShell.currentIndex,
            onTap: _goBranch,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.alarm),
                label: 'Alarms',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.flag),
                label: 'Missions',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.bedtime),
                label: 'Sleep',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.tune),
                label: 'Modes',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
