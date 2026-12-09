import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Compact, zero-dependency live sparkline widget rendered with [CustomPainter].
class Sparkline extends StatelessWidget {
  final List<double> points;
  final Color color;
  final double strokeWidth;
  final bool showFill;
  final double width;
  final double height;

  const Sparkline({
    super.key,
    required this.points,
    required this.color,
    this.strokeWidth = 1.8,
    this.showFill = true,
    this.width = 64,
    this.height = 26,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: SparklinePainter(
            points: points,
            color: color,
            strokeWidth: strokeWidth,
            showFill: showFill,
          ),
        ),
      ),
    );
  }
}

class SparklinePainter extends CustomPainter {
  final List<double> points;
  final Color color;
  final double strokeWidth;
  final bool showFill;

  SparklinePainter({
    required this.points,
    required this.color,
    this.strokeWidth = 1.8,
    this.showFill = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.width <= 0 || size.height <= 0) return;

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (points.length == 1) {
      final midY = size.height / 2;
      canvas.drawLine(Offset(0, midY), Offset(size.width, midY), linePaint);
      canvas.drawCircle(
        Offset(size.width, midY),
        strokeWidth + 0.6,
        Paint()..color = color,
      );
      return;
    }

    var minVal = points.first;
    var maxVal = points.first;
    for (final p in points) {
      if (p < minVal) minVal = p;
      if (p > maxVal) maxVal = p;
    }

    final span = maxVal - minVal;
    const verticalPadding = 3.0;
    final usableHeight = math.max(1.0, size.height - verticalPadding * 2);
    final stepX = size.width / (points.length - 1);

    final path = Path();
    Offset? lastOffset;

    for (var i = 0; i < points.length; i++) {
      final x = i * stepX;
      final normalized = span == 0 ? 0.5 : (points[i] - minVal) / span;
      final y = size.height - verticalPadding - (normalized * usableHeight);
      final pt = Offset(x, y);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
      lastOffset = pt;
    }

    if (showFill && lastOffset != null) {
      final fillPath = Path.from(path)
        ..lineTo(lastOffset.dx, size.height)
        ..lineTo(0, size.height)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.25),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      canvas.drawPath(fillPath, fillPaint);
    }

    canvas.drawPath(path, linePaint);

    if (lastOffset != null) {
      canvas.drawCircle(
        lastOffset,
        strokeWidth + 0.6,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant SparklinePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.showFill != showFill ||
        !listEquals(oldDelegate.points, points);
  }
}
