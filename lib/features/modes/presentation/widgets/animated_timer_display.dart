import 'package:flutter/material.dart';
import 'package:willup/shared/utils/duration_formatter.dart';

/// Large, centered timer display with optional breathing glow animation.
///
/// This widget serves as the focal point of the mode session screen,
/// displaying the remaining time in a modern, minimal style.
///
/// Animation features:
/// - Breathing glow effect that pulses with time
/// - Pauses when session is paused
/// - Respects system reduced motion preferences
class AnimatedTimerDisplay extends StatefulWidget {
  const AnimatedTimerDisplay({
    super.key,
    required this.remaining,
    this.isPaused = false,
    this.strictMode = false,
  });

  final Duration remaining;
  final bool isPaused;
  final bool strictMode;

  @override
  State<AnimatedTimerDisplay> createState() => _AnimatedTimerDisplayState();
}

class _AnimatedTimerDisplayState extends State<AnimatedTimerDisplay>
    with SingleTickerProviderStateMixin {
  late AnimationController _breathingController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // 2-second breathing cycle (inhale + exhale)
    _breathingController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    // Subtle pulse from 0.95 to 1.05 scale (or glow intensity)
    _pulseAnimation = Tween<double>(
      begin: 0.95,
      end: 1.05,
    ).animate(
      CurvedAnimation(
        parent: _breathingController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void didUpdateWidget(AnimatedTimerDisplay oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Pause animation when session is paused
    if (widget.isPaused && _breathingController.isAnimating) {
      _breathingController.stop();
    } else if (!widget.isPaused && !_breathingController.isAnimating) {
      _breathingController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breathingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 600;
    final timerFontSize = isLargeScreen ? 96.0 : 72.0;

    // Check for reduced motion preference
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    // If reduced motion is enabled, show static timer
    if (reduceMotion) {
      return Center(
        child: _buildTimerText(timerFontSize, theme),
      );
    }

    // Build with animation
    return Center(
      child: AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return CustomPaint(
            painter: _TimerGlowPainter(
              glowIntensity: _pulseAnimation.value,
              isPaused: widget.isPaused,
              primaryColor: theme.colorScheme.primary,
            ),
            child: child,
          );
        },
        child: _buildTimerText(timerFontSize, theme),
      ),
    );
  }

  Widget _buildTimerText(double fontSize, ThemeData theme) {
    return Text(
      DurationFormatter.formatTimer(widget.remaining),
      style: theme.textTheme.displayLarge?.copyWith(
        fontSize: fontSize,
        fontWeight: FontWeight.w200, // Light weight for modern look
        color: Colors.white.withValues(alpha: 0.95), // Soft white, not harsh
        fontFeatures: const [FontFeature.tabularFigures()],
        letterSpacing: 4.0, // Spacious, modern
      ),
    );
  }
}

/// Custom painter that draws a radial gradient glow effect around the timer.
///
/// The glow intensity pulses based on the animation controller, creating
/// a subtle "breathing" effect that shows the timer is actively ticking.
class _TimerGlowPainter extends CustomPainter {
  _TimerGlowPainter({
    required this.glowIntensity,
    required this.isPaused,
    required this.primaryColor,
  });

  final double glowIntensity; // 0.95 to 1.05
  final bool isPaused;
  final Color primaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (isPaused) return; // No glow when paused

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Map glowIntensity (0.95-1.05) to alpha (0.2-0.5)
    final alpha = ((glowIntensity - 0.95) / 0.1 * 0.3 + 0.2).clamp(0.0, 1.0);

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          primaryColor.withValues(alpha: alpha),
          primaryColor.withValues(alpha: 0.0),
        ],
        stops: const [0.3, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 1.5));

    canvas.drawCircle(center, radius * 1.5, paint);
  }

  @override
  bool shouldRepaint(_TimerGlowPainter oldDelegate) {
    return oldDelegate.glowIntensity != glowIntensity ||
        oldDelegate.isPaused != isPaused;
  }
}
