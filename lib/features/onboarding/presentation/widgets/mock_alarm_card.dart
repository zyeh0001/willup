import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_tokens.dart';
import 'package:willup/app/theme/dark_theme.dart';

/// Mock alarm card preview for onboarding page 1.
/// Styled as a phone screen with draw mission display.
class MockAlarmCard extends StatelessWidget {
  const MockAlarmCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.05, // Slight rotation like the design
      child: Container(
        width: 220,
        decoration: BoxDecoration(
          color: AppColors.surfaceA20,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: AppColors.surfaceA40, width: 3),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 30,
              offset: const Offset(0, 15),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(29),
          child: Container(
            color: AppColors.surfaceA10,
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.s4,
              vertical: AppTokens.s6,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Time display
                const Text(
                  '06:30',
                  style: TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    letterSpacing: 2,
                    height: 1,
                  ),
                ),
                const SizedBox(height: AppTokens.s1),
                // Label
                Text(
                  'MORNING MISSION',
                  style: TextStyle(
                    fontSize: AppTokens.fontXs,
                    color: AppColors.textSecondary,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: AppTokens.s5),

                // Drawing canvas with circle shape
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceA20,
                    borderRadius: BorderRadius.circular(AppTokens.rLg),
                    border: Border.all(color: AppColors.surfaceA40),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Dotted grid pattern
                      CustomPaint(
                        size: const Size(140, 140),
                        painter: _DottedGridPainter(),
                      ),
                      // Target circle (dashed)
                      CustomPaint(
                        size: const Size(100, 100),
                        painter: _DashedCirclePainter(
                          color: AppColors.surfaceA50,
                        ),
                      ),
                      // Progress circle (partial fill)
                      CustomPaint(
                        size: const Size(100, 100),
                        painter: _ProgressCirclePainter(
                          color: AppColors.missionShape,
                          progress: 0.65,
                        ),
                      ),
                      // Dot indicator at end of progress
                      Positioned(
                        right: 22,
                        top: 50,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          child: Center(
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.missionShape,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.missionShape.withValues(
                                      alpha: 0.8,
                                    ),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppTokens.s5),

                // Mission chip
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppTokens.s3),
                  decoration: BoxDecoration(
                    color: AppColors.missionShape.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTokens.rLg),
                    border: Border.all(
                      color: AppColors.missionShape.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.gesture,
                            size: AppTokens.iconSm,
                            color: AppColors.missionShape,
                          ),
                          const SizedBox(width: AppTokens.s1),
                          Flexible(
                            child: Text(
                              'Draw a circle',
                              style: TextStyle(
                                fontSize: AppTokens.fontSm,
                                fontWeight: FontWeight.w600,
                                color: AppColors.missionShape,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.s2),
                      // Progress bar
                      Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceA40,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: 0.65,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.missionShape,
                              borderRadius: BorderRadius.circular(2),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.missionShape.withValues(
                                    alpha: 0.6,
                                  ),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints a subtle dotted grid pattern
class _DottedGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;

    const spacing = 10.0;
    for (var x = spacing; x < size.width; x += spacing) {
      for (var y = spacing; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Paints a dashed circle
class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;

    // Draw dashed circle
    const dashLength = 8.0;
    const gapLength = 4.0;
    final circumference = 2 * math.pi * radius;
    final dashCount = (circumference / (dashLength + gapLength)).floor();

    for (var i = 0; i < dashCount; i++) {
      final startAngle = (i * (dashLength + gapLength) / radius) - math.pi / 2;
      final sweepAngle = dashLength / radius;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Paints a progress arc on a circle
class _ProgressCirclePainter extends CustomPainter {
  _ProgressCirclePainter({required this.color, required this.progress});

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;

    // Start from top (-90 degrees) and sweep based on progress
    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressCirclePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
