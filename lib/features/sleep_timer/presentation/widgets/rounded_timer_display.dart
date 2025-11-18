import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:willup/app/theme/dark_theme.dart';

/// Circular timer display widget with progress animation
///
/// Shows remaining time in MM:SS format (or HH:MM:SS if over 1 hour)
/// with an animated circular progress stroke.
///
/// When not active, displays the configured duration.
/// When active, displays remaining time and animates progress.
class RoundedTimerDisplay extends StatefulWidget {
  const RoundedTimerDisplay({
    super.key,
    required this.duration,
    required this.remaining,
    required this.progress,
    required this.isActive,
    required this.onTap,
    this.enabled = true,
    this.onDurationDragged,
  });

  /// Total duration of the timer
  final Duration duration;

  /// Remaining time (when active) or duration (when idle)
  final Duration remaining;

  /// Progress from 0.0 to 1.0
  final double progress;

  /// Whether the timer is currently active
  final bool isActive;

  /// Callback when timer is tapped (for opening duration picker)
  final VoidCallback? onTap;

  /// Whether tapping is enabled (disabled during active state)
  final bool enabled;

  /// Callback when user drags to change duration (idle only)
  final ValueChanged<Duration>? onDurationDragged;

  @override
  State<RoundedTimerDisplay> createState() => _RoundedTimerDisplayState();
}

class _RoundedTimerDisplayState extends State<RoundedTimerDisplay> {
  static const double _size = 260;
  static const double _strokeWidth = 10;
  static const double _handleRadius = 16;
  static const double _maxHours = 12;

  double _dragAccumulatedRadians = 0;
  double _lastAngle = -math.pi / 2;
  double _baseMinutes = 0;
  bool _isDragging = false;
  bool get _canDrag =>
      widget.enabled && !widget.isActive && widget.onDurationDragged != null;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.enabled ? widget.onTap : null,
      onPanStart: _canDrag ? _handlePanStart : null,
      onPanUpdate: _canDrag ? _handlePanUpdate : null,
      onPanEnd: _canDrag ? _resetHandle : null,
      onPanCancel: _canDrag ? _resetHandle : null,
      child: SizedBox(
        width: _size,
        height: _size,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            final center = Offset(size.width / 2, size.height / 2);
            final radius =
                math.min(size.width, size.height) / 2 - _strokeWidth - 2;
            final handleAngle = _currentHandleAngle();
            final handleOffset = Offset(
              center.dx + radius * math.cos(handleAngle),
              center.dy + radius * math.sin(handleAngle),
            );

            return Stack(
              clipBehavior: Clip.none,
              children: [
                CustomPaint(
                  painter: _CircularTimerPainter(
                    progress: widget.progress.clamp(0.0, 1.0).toDouble(),
                    isActive: widget.isActive,
                    strokeWidth: _strokeWidth,
                  ),
                  child: SizedBox.expand(
                    child: Center(
                      child: FittedBox(
                        child: Text(
                          _formatDuration(widget.remaining),
                          softWrap: false,
                          style: Theme.of(context).textTheme.displayMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(), // Monospace numbers
                                ],
                                fontWeight: FontWeight.w300,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_canDrag)
                  Positioned(
                    left: handleOffset.dx - _handleRadius,
                    top: handleOffset.dy - _handleRadius,
                    child: _DragHandle(radius: _handleRadius),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Formats duration as HH:MM:SS
  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);

    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  void _handlePanStart(DragStartDetails details) {
    _baseMinutes = widget.duration.inMinutes.toDouble();
    _dragAccumulatedRadians = 0;
    _lastAngle = _angleFromCenter(details.localPosition);
    _isDragging = true;
    setState(() {}); // Update handle position
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    final angle = _angleFromCenter(details.localPosition);
    final delta = _normalizeDelta(angle - _lastAngle);
    _dragAccumulatedRadians += delta;
    _lastAngle = angle;

    final turns = _dragAccumulatedRadians / (2 * math.pi);
    final minutesDelta = turns * 60.0;
    final newMinutes = (_baseMinutes + minutesDelta)
        .clamp(0, _maxHours * 60)
        .round();

    widget.onDurationDragged?.call(Duration(minutes: newMinutes));
    setState(() {
      // Anchor the handle to drag angle while dragging
      _lastAngle = angle;
    });
  }

  void _resetHandle([DragEndDetails? _]) {
    _dragAccumulatedRadians = 0;
    _lastAngle = _angleForDuration(widget.duration);
    _isDragging = false;
    setState(() {});
  }

  double _angleFromCenter(Offset localPosition) {
    const center = Offset(_size / 2, _size / 2);
    return math.atan2(
      localPosition.dy - center.dy,
      localPosition.dx - center.dx,
    );
  }

  double _angleForDuration(Duration duration) {
    final minutes = duration.inMinutes % 60;
    final fraction = minutes / 60.0;
    return -math.pi / 2 + 2 * math.pi * fraction;
  }

  double _normalizeDelta(double delta) {
    while (delta <= -math.pi) {
      delta += 2 * math.pi;
    }
    while (delta > math.pi) {
      delta -= 2 * math.pi;
    }
    return delta;
  }

  double _currentHandleAngle() =>
      _isDragging ? _lastAngle : _angleForDuration(widget.duration);
}

/// Custom painter for circular progress ring
class _CircularTimerPainter extends CustomPainter {
  _CircularTimerPainter({
    required this.progress,
    required this.isActive,
    required this.strokeWidth,
  });

  final double progress;
  final bool isActive;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - strokeWidth - 2;

    // Background circle stroke
    final bgPaint = Paint()
      ..color = AppColors.primaryA10.withOpacity(0.2)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Progress stroke (only when active)
    if (isActive) {
      final remaining = (1 - progress).clamp(0.0, 1.0).toDouble();
      if (remaining <= 0) return;

      final progressPaint = Paint()
        ..color = AppColors.primaryA10
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      // Start at the top (-90 degrees) and sweep clockwise
      const startAngle = -math.pi / 2;
      final sweepAngle = 2 * math.pi * remaining;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_CircularTimerPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isActive != isActive ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle({required this.radius});

  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        color: AppColors.primaryA10,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryA10.withOpacity(0.3),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      ),
    );
  }
}
