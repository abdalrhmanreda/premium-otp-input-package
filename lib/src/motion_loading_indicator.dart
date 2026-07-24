import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A premium loading indicator featuring 8 circles arranged in an octagon,
/// with an optional center widget (e.g. a logo or icon).
/// The circles pulse in a circular wave pattern.
class MotionLoadingIndicator extends StatefulWidget {
  final double size;
  final Color color;
  final Widget? centerWidget;

  const MotionLoadingIndicator({
    super.key,
    this.size = 60.0,
    required this.color,
    this.centerWidget,
  });

  @override
  State<MotionLoadingIndicator> createState() => _MotionLoadingIndicatorState();
}

class _MotionLoadingIndicatorState extends State<MotionLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.centerWidget != null) widget.centerWidget!,
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _MotionLoadingPainter(
                  progress: _controller.value,
                  color: widget.color,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MotionLoadingPainter extends CustomPainter {
  final double progress;
  final Color color;

  _MotionLoadingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    // We want the small circles to sit inside the bounds
    final dotRadius = size.width * 0.08;
    final ringRadius = radius - dotRadius;

    final dotCount = 8;
    
    final paint = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5;

    for (int i = 0; i < dotCount; i++) {
      // Angle for the dot (starting from top, going clockwise)
      final angle = (i * 2 * math.pi / dotCount) - (math.pi / 2);
      
      final dx = center.dx + ringRadius * math.cos(angle);
      final dy = center.dy + ringRadius * math.sin(angle);
      
      // Calculate opacity/scale pulse based on progress
      // progress goes from 0.0 to 1.0. 
      // Dot i should be at peak when progress == i / dotCount
      double distance = (progress - (i / dotCount)).abs();
      // Handle wrap-around
      if (distance > 0.5) distance = 1.0 - distance;
      
      // distance is now between 0.0 and 0.5. 
      // We want opacity 1.0 when distance is 0, fading to 0.3 when distance is 0.5
      final double intensity = math.max(0.0, 1.0 - (distance * 2));
      
      paint.color = color.withValues(alpha: 0.2 + 0.8 * intensity);
      
      // We can also scale the dot radius slightly
      final currentDotRadius = dotRadius * (0.8 + 0.4 * intensity);
      
      canvas.drawCircle(Offset(dx, dy), currentDotRadius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MotionLoadingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
