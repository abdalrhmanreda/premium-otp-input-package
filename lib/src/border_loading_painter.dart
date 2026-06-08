import 'package:flutter/material.dart';

/// A custom painter that draws a rotating/progress border segment on a rounded rectangle.
/// It is used to show a loading/verification indicator state around an OTP box.
class BorderLoadingPainter extends CustomPainter {
  /// The current rotation progress value, ranging from 0.0 to 1.0.
  final double rotationValue;

  /// The color of the rotating border segment.
  final Color color;

  /// The stroke width of the border segment.
  final double strokeWidth;

  /// The border radius of the rounded rectangle.
  final double borderRadius;

  /// Creates a [BorderLoadingPainter] with the specified properties.
  BorderLoadingPainter({
    required this.rotationValue,
    required this.color,
    this.strokeWidth = 2.0,
    this.borderRadius = 16.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(borderRadius));
    
    final path = Path()..addRRect(rrect);
    final pathMetrics = path.computeMetrics();
    
    for (final metric in pathMetrics) {
      final totalLength = metric.length;
      final arcLength = totalLength * 0.25; // 25% of the border is glowing
      final startOffset = totalLength * rotationValue;
      
      // Extract the path segment. If it wraps around, we draw two segments
      if (startOffset + arcLength <= totalLength) {
        final segment = metric.extractPath(startOffset, startOffset + arcLength);
        canvas.drawPath(segment, paint);
      } else {
        final segment1 = metric.extractPath(startOffset, totalLength);
        final segment2 = metric.extractPath(0, (startOffset + arcLength) % totalLength);
        canvas.drawPath(segment1, paint);
        canvas.drawPath(segment2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(BorderLoadingPainter oldDelegate) {
    return oldDelegate.rotationValue != rotationValue ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.borderRadius != borderRadius;
  }
}
