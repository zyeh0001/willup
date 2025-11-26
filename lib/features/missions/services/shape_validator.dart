import 'dart:math';
import 'dart:ui';

import 'package:willup/features/alarm/models/mission_requirement.dart';

/// Result of shape validation
class ShapeValidationResult {
  final double score; // 0.0 to 1.0
  final bool passed;

  const ShapeValidationResult({required this.score, required this.passed});
}

/// Validates drawn shapes using geometric point-distance matching
class ShapeValidator {
  /// Number of points to resample stroke to
  static const int _resampleCount = 64;

  /// Minimum points required for valid stroke
  static const int _minPoints = 10;

  /// Validates a drawn stroke against a target shape
  ///
  /// Returns [ShapeValidationResult] with score (0-1) and pass/fail status
  Future<ShapeValidationResult> validate({
    required List<Offset> points,
    required ShapeType target,
    required double threshold,
  }) async {
    // Empty or too short stroke fails immediately
    if (points.length < _minPoints) {
      return const ShapeValidationResult(score: 0.0, passed: false);
    }

    // Normalize the stroke: center, scale, resample
    final normalized = _normalizeStroke(points);
    final resampled = _resamplePoints(normalized, _resampleCount);

    // Calculate score based on target shape
    final score = _calculateScore(resampled, target);

    return ShapeValidationResult(score: score, passed: score >= threshold);
  }

  /// Normalizes stroke by centering and scaling to unit size
  List<Offset> _normalizeStroke(List<Offset> points) {
    if (points.isEmpty) return points;

    // Calculate centroid
    double sumX = 0, sumY = 0;
    for (final p in points) {
      sumX += p.dx;
      sumY += p.dy;
    }
    final centroid = Offset(sumX / points.length, sumY / points.length);

    // Center points at origin
    final centered = points.map((p) => p - centroid).toList();

    // Find bounding box
    double minX = double.infinity, maxX = double.negativeInfinity;
    double minY = double.infinity, maxY = double.negativeInfinity;
    for (final p in centered) {
      minX = min(minX, p.dx);
      maxX = max(maxX, p.dx);
      minY = min(minY, p.dy);
      maxY = max(maxY, p.dy);
    }

    // Calculate scale to fit in unit square (preserve aspect ratio)
    final width = maxX - minX;
    final height = maxY - minY;
    final scale = max(width, height);

    if (scale < 0.001) return centered; // Avoid division by zero

    // Scale to unit size
    return centered.map((p) => Offset(p.dx / scale, p.dy / scale)).toList();
  }

  /// Resamples points to fixed count with even spacing along path
  List<Offset> _resamplePoints(List<Offset> points, int count) {
    if (points.length < 2) return points;

    // Calculate total path length
    double totalLength = 0;
    for (int i = 1; i < points.length; i++) {
      totalLength += (points[i] - points[i - 1]).distance;
    }

    if (totalLength < 0.001) return points;

    final interval = totalLength / (count - 1);
    final resampled = <Offset>[points.first];

    double accumulated = 0;
    int pointIndex = 1;

    while (resampled.length < count && pointIndex < points.length) {
      final prev = points[pointIndex - 1];
      final curr = points[pointIndex];
      final segmentLength = (curr - prev).distance;

      if (accumulated + segmentLength >= interval) {
        // Interpolate to find exact position
        final t = (interval - accumulated) / segmentLength;
        final newPoint = Offset(
          prev.dx + t * (curr.dx - prev.dx),
          prev.dy + t * (curr.dy - prev.dy),
        );
        resampled.add(newPoint);
        // Insert the new point and continue from there
        points = [newPoint, ...points.sublist(pointIndex)];
        pointIndex = 1;
        accumulated = 0;
      } else {
        accumulated += segmentLength;
        pointIndex++;
      }
    }

    // Fill remaining with last point if needed
    while (resampled.length < count) {
      resampled.add(points.last);
    }

    return resampled;
  }

  /// Calculates accuracy score for resampled points against target shape
  double _calculateScore(List<Offset> points, ShapeType target) {
    switch (target) {
      case ShapeType.circle:
        return _calculateCircleScore(points);
      case ShapeType.triangle:
        return _calculateTriangleScore(points);
      case ShapeType.square:
        return _calculateSquareScore(points);
    }
  }

  /// Calculates how closely points follow a circle
  double _calculateCircleScore(List<Offset> points) {
    if (points.isEmpty) return 0;

    // Calculate average radius
    double avgRadius = 0;
    for (final p in points) {
      avgRadius += p.distance;
    }
    avgRadius /= points.length;

    if (avgRadius < 0.001) return 0;

    // Calculate variance from average radius (lower is better)
    double variance = 0;
    for (final p in points) {
      final diff = (p.distance - avgRadius).abs();
      variance += diff;
    }
    variance /= points.length;

    // Normalize to 0-1 score (lower variance = higher score)
    final normalizedVariance = variance / avgRadius;
    final radiusScore = max(0.0, 1.0 - normalizedVariance * 2.0);

    // Penalize if corners detected (circles should be smooth)
    final cornerCount = _detectCorners(points);
    final cornerPenalty = cornerCount > 0 ? min(cornerCount * 0.1, 0.3) : 0.0;

    final finalScore = radiusScore * (1.0 - cornerPenalty);
    return finalScore.clamp(0.0, 1.0);
  }

  /// Calculates how closely points follow an equilateral triangle
  double _calculateTriangleScore(List<Offset> points) {
    if (points.isEmpty) return 0;

    // Try multiple rotations to find best fit
    double bestScore = 0;
    for (int rotation = 0; rotation < 12; rotation++) {
      final angle = rotation * pi / 6; // Try every 30 degrees
      final rotated = _rotatePoints(points, angle);
      final score = _calculateTriangleScoreAtRotation(rotated);
      bestScore = max(bestScore, score);
    }

    return bestScore;
  }

  double _calculateTriangleScoreAtRotation(List<Offset> points) {
    // Equilateral triangle vertices inscribed in circle of radius 0.5
    const radius = 0.5;
    final vertices = [
      Offset(0, radius), // Top (pointing up)
      Offset(
        -radius * sin(pi * 2 / 3),
        radius * cos(pi * 2 / 3),
      ), // Bottom left
      Offset(
        radius * sin(pi * 2 / 3),
        radius * cos(pi * 2 / 3),
      ), // Bottom right
    ];

    // Define triangle edges
    final edges = [
      (vertices[0], vertices[1]),
      (vertices[1], vertices[2]),
      (vertices[2], vertices[0]),
    ];

    // Calculate average distance from points to nearest edge
    double totalDistance = 0;
    for (final p in points) {
      double minDist = double.infinity;
      for (final edge in edges) {
        final dist = _pointToLineSegmentDistance(p, edge.$1, edge.$2);
        minDist = min(minDist, dist);
      }
      totalDistance += minDist;
    }

    final avgDistance = totalDistance / points.length;

    // Convert to score (lower distance = higher score)
    final edgeScore = max(0.0, 1.0 - avgDistance * 2.8);

    // Check corner count (should be 3 for triangle)
    final cornerCount = _detectCorners(points);
    final cornerPenalty = (cornerCount - 3).abs() * 0.08;

    final finalScore = edgeScore * (1.0 - min(cornerPenalty, 0.3));
    return finalScore.clamp(0.0, 1.0);
  }

  /// Calculates how closely points follow a square
  double _calculateSquareScore(List<Offset> points) {
    if (points.isEmpty) return 0;

    // Only validate squares in upright orientation to avoid diamonds
    return _calculateSquareScoreAtRotation(points);
  }

  double _calculateSquareScoreAtRotation(List<Offset> points) {
    if (points.length < 2) return 0;

    double minX = double.infinity, maxX = double.negativeInfinity;
    double minY = double.infinity, maxY = double.negativeInfinity;
    for (final p in points) {
      minX = min(minX, p.dx);
      maxX = max(maxX, p.dx);
      minY = min(minY, p.dy);
      maxY = max(maxY, p.dy);
    }

    final width = maxX - minX;
    final height = maxY - minY;
    final maxSide = max(width, height);
    if (maxSide < 0.001) return 0;

    final ratio = (width <= 0 || height <= 0)
        ? 0.0
        : min(width, height) / max(width, height);
    final ratioScore = ratio.clamp(0.0, 1.0);

    final gap = (points.first - points.last).distance;
    final closureScore = max(0.0, 1.0 - gap * 3.0);

    final centerX = (maxX + minX) / 2;
    final centerY = (maxY + minY) / 2;
    final halfSide = maxSide / 2;
    final vertices = [
      Offset(centerX - halfSide, centerY - halfSide),
      Offset(centerX + halfSide, centerY - halfSide),
      Offset(centerX + halfSide, centerY + halfSide),
      Offset(centerX - halfSide, centerY + halfSide),
    ];

    final edges = [
      (vertices[0], vertices[1]),
      (vertices[1], vertices[2]),
      (vertices[2], vertices[3]),
      (vertices[3], vertices[0]),
    ];

    double totalDistance = 0;
    for (final p in points) {
      double minDist = double.infinity;
      for (final edge in edges) {
        final dist = _pointToLineSegmentDistance(p, edge.$1, edge.$2);
        minDist = min(minDist, dist);
      }
      totalDistance += minDist;
    }
    final avgDistance = totalDistance / points.length;
    final edgeScore = max(0.0, 1.0 - avgDistance * 1.5);

    final alignmentScore = _axisAlignmentScore(points);

    final cornerCount = _detectCorners(points);
    double cornerScore;
    if (cornerCount >= 4) {
      cornerScore = 1.0;
    } else if (cornerCount == 3) {
      cornerScore = 0.75;
    } else {
      cornerScore = 0.5;
    }

    final weightedScore =
        (edgeScore * 0.35) +
        (ratioScore * 0.2) +
        (closureScore * 0.15) +
        (alignmentScore * 0.15) +
        (cornerScore * 0.15);

    return weightedScore.clamp(0.0, 1.0);
  }

  double _axisAlignmentScore(List<Offset> points) {
    if (points.length < 2) return 0;

    double totalLength = 0;
    double alignedContribution = 0;

    for (int i = 1; i < points.length; i++) {
      final segment = points[i] - points[i - 1];
      final length = segment.distance;
      if (length < 0.001) continue;

      totalLength += length;
      final angle = atan2(segment.dy, segment.dx).abs();
      final normalized = angle % (pi / 2);
      final deviation = min(normalized, (pi / 2) - normalized);
      final segmentScore = max(0.0, 1.0 - deviation / (pi / 9));
      alignedContribution += segmentScore * length;
    }

    if (totalLength < 0.001) return 0;
    return (alignedContribution / totalLength).clamp(0.0, 1.0);
  }

  /// Detects the number of corners in a stroke by finding sharp angle changes
  int _detectCorners(List<Offset> points) {
    if (points.length < 10) return 0;

    int cornerCount = 0;
    const angleThreshold = 0.8; // ~45 degrees in radians (pi/4 ≈ 0.785)
    const minDistanceBetweenCorners = 5; // Minimum points between corners

    int lastCornerIndex = -minDistanceBetweenCorners;

    for (int i = 3; i < points.length - 3; i++) {
      // Skip if too close to last detected corner
      if (i - lastCornerIndex < minDistanceBetweenCorners) continue;

      // Calculate vectors before and after this point
      final before = points[i] - points[i - 3];
      final after = points[i + 3] - points[i];

      // Calculate angle between vectors
      final dotProduct = before.dx * after.dx + before.dy * after.dy;
      final magnitudes = before.distance * after.distance;

      if (magnitudes < 0.001) continue;

      final cosAngle = dotProduct / magnitudes;
      final angle = acos(cosAngle.clamp(-1.0, 1.0));

      // If angle is sharp enough, count as corner
      if (angle > angleThreshold) {
        cornerCount++;
        lastCornerIndex = i;
      }
    }

    return cornerCount;
  }

  /// Rotates points around origin by given angle
  List<Offset> _rotatePoints(List<Offset> points, double angle) {
    final cosA = cos(angle);
    final sinA = sin(angle);
    return points.map((p) {
      return Offset(p.dx * cosA - p.dy * sinA, p.dx * sinA + p.dy * cosA);
    }).toList();
  }

  /// Calculates distance from point to line segment
  double _pointToLineSegmentDistance(
    Offset point,
    Offset lineStart,
    Offset lineEnd,
  ) {
    final dx = lineEnd.dx - lineStart.dx;
    final dy = lineEnd.dy - lineStart.dy;
    final lengthSquared = dx * dx + dy * dy;

    if (lengthSquared < 0.0001) {
      // Line segment is a point
      return (point - lineStart).distance;
    }

    // Project point onto line, clamping to segment
    var t =
        ((point.dx - lineStart.dx) * dx + (point.dy - lineStart.dy) * dy) /
        lengthSquared;
    t = t.clamp(0.0, 1.0);

    final projection = Offset(lineStart.dx + t * dx, lineStart.dy + t * dy);

    return (point - projection).distance;
  }
}
