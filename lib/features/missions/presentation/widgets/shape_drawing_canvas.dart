import 'dart:math';

import 'package:flutter/material.dart';
import 'package:willup/features/alarm/models/mission_requirement.dart';

/// A canvas widget for drawing shapes with continuous stroke
class ShapeDrawingCanvas extends StatefulWidget {
  /// The target shape to display as a guide
  final ShapeType targetShape;

  /// Callback when user completes a stroke (lifts finger)
  final void Function(List<Offset> points) onStrokeComplete;

  /// Callback when user starts/updates a stroke (for idle timer reset)
  final VoidCallback? onStrokeActivity;

  /// Whether to clear the canvas (controlled externally)
  final bool shouldClear;

  /// Callback after canvas is cleared
  final VoidCallback? onCleared;

  const ShapeDrawingCanvas({
    super.key,
    required this.targetShape,
    required this.onStrokeComplete,
    this.onStrokeActivity,
    this.shouldClear = false,
    this.onCleared,
  });

  @override
  State<ShapeDrawingCanvas> createState() => _ShapeDrawingCanvasState();
}

class _ShapeDrawingCanvasState extends State<ShapeDrawingCanvas> {
  List<Offset> _currentStroke = [];
  bool _isDrawing = false;

  @override
  void didUpdateWidget(ShapeDrawingCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shouldClear && !oldWidget.shouldClear) {
      setState(() {
        _currentStroke = [];
        _isDrawing = false;
      });
      widget.onCleared?.call();
    }
  }

  void _onPanStart(DragStartDetails details) {
    setState(() {
      _currentStroke = [details.localPosition];
      _isDrawing = true;
    });
    widget.onStrokeActivity?.call();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!_isDrawing) return;
    setState(() {
      _currentStroke.add(details.localPosition);
    });
    widget.onStrokeActivity?.call();
  }

  void _onPanEnd(DragEndDetails details) {
    if (!_isDrawing) return;
    _isDrawing = false;

    // Copy the stroke and pass to callback
    final completedStroke = List<Offset>.from(_currentStroke);
    widget.onStrokeComplete(completedStroke);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.3),
            width: 2,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: CustomPaint(
            painter: _StrokePainter(
              points: _currentStroke,
              strokeColor: theme.colorScheme.primary,
              strokeWidth: 5.0,
              targetShape: widget.targetShape,
              guideColor: theme.colorScheme.primary.withValues(alpha: 0.2),
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

/// Custom painter for rendering the stroke and guide shape
class _StrokePainter extends CustomPainter {
  final List<Offset> points;
  final Color strokeColor;
  final double strokeWidth;
  final ShapeType targetShape;
  final Color guideColor;

  _StrokePainter({
    required this.points,
    required this.strokeColor,
    required this.strokeWidth,
    required this.targetShape,
    required this.guideColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw guide shape first (behind user's stroke)
    _drawGuideShape(canvas, size);

    // Draw user's stroke on top
    if (points.isEmpty) return;

    final paint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (points.length == 1) {
      // Draw a dot for single point
      canvas.drawCircle(points.first, strokeWidth / 2, paint);
      return;
    }

    // Draw path through all points
    final path = Path();
    path.moveTo(points.first.dx, points.first.dy);

    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    canvas.drawPath(path, paint);
  }

  void _drawGuideShape(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = guideColor
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    // Calculate center and scale to fit canvas with padding
    final center = Offset(size.width / 2, size.height / 2);
    final scale = min(size.width, size.height) * 0.6; // 60% of canvas size

    switch (targetShape) {
      case ShapeType.circle:
        _drawCircleGuide(canvas, center, scale, paint);
        break;
      case ShapeType.triangle:
        _drawTriangleGuide(canvas, center, scale, paint);
        break;
      case ShapeType.square:
        _drawSquareGuide(canvas, center, scale, paint);
        break;
    }
  }

  void _drawCircleGuide(
    Canvas canvas,
    Offset center,
    double scale,
    Paint paint,
  ) {
    // Circle with radius 0.5 in normalized space
    final radius = scale * 0.5;
    canvas.drawCircle(center, radius, paint);
  }

  void _drawTriangleGuide(
    Canvas canvas,
    Offset center,
    double scale,
    Paint paint,
  ) {
    // Equilateral triangle vertices (matching validator)
    const radius = 0.5;
    final vertices = [
      Offset(0, radius), // Top
      Offset(
        -radius * sin(pi * 2 / 3),
        radius * cos(pi * 2 / 3),
      ), // Bottom left
      Offset(
        radius * sin(pi * 2 / 3),
        radius * cos(pi * 2 / 3),
      ), // Bottom right
    ];

    // Scale and translate to canvas space
    final scaledVertices = vertices.map((v) {
      return Offset(
        center.dx + v.dx * scale,
        center.dy - v.dy * scale, // Flip y-axis for screen coordinates
      );
    }).toList();

    // Draw triangle
    final path = Path()
      ..moveTo(scaledVertices[0].dx, scaledVertices[0].dy)
      ..lineTo(scaledVertices[1].dx, scaledVertices[1].dy)
      ..lineTo(scaledVertices[2].dx, scaledVertices[2].dy)
      ..close();

    canvas.drawPath(path, paint);
  }

  void _drawSquareGuide(
    Canvas canvas,
    Offset center,
    double scale,
    Paint paint,
  ) {
    // Square vertices (matching validator) - inscribed in circle of radius 0.5
    const halfSize = 0.354; // 0.5 / sqrt(2)
    final vertices = [
      Offset(-halfSize, -halfSize), // Top left
      Offset(halfSize, -halfSize), // Top right
      Offset(halfSize, halfSize), // Bottom right
      Offset(-halfSize, halfSize), // Bottom left
    ];

    // Scale and translate to canvas space
    final scaledVertices = vertices.map((v) {
      return Offset(
        center.dx + v.dx * scale,
        center.dy - v.dy * scale, // Flip y-axis for screen coordinates
      );
    }).toList();

    // Draw square
    final path = Path()
      ..moveTo(scaledVertices[0].dx, scaledVertices[0].dy)
      ..lineTo(scaledVertices[1].dx, scaledVertices[1].dy)
      ..lineTo(scaledVertices[2].dx, scaledVertices[2].dy)
      ..lineTo(scaledVertices[3].dx, scaledVertices[3].dy)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _StrokePainter oldDelegate) {
    // Repaint only if points, colors, or target shape changed
    return points != oldDelegate.points ||
        strokeColor != oldDelegate.strokeColor ||
        guideColor != oldDelegate.guideColor ||
        targetShape != oldDelegate.targetShape ||
        strokeWidth != oldDelegate.strokeWidth;
  }
}
