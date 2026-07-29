import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Seamless pseudo-noise in the `-1..1` range used to make the electric edges
/// crawl.
///
/// [u] is the normalized position along the shape and [t] the normalized time.
/// Every term uses an integer frequency on both axes, so the noise wraps
/// perfectly around the shape and repeats without a visible seam when the
/// animation loops.
double lightningNoise(double u, double t) {
  return 0.60 * math.sin(2 * math.pi * (3 * u + t)) +
      0.28 * math.sin(2 * math.pi * (7 * u - 2 * t)) +
      0.12 * math.sin(2 * math.pi * (13 * u + 3 * t));
}

/// Paints a rounded rectangle whose outline burns with an electric glow.
///
/// At [energy] `0` only a plain [baseBorderColor] border is drawn. As the
/// energy rises the outline is displaced by [lightningNoise] and painted in
/// four passes (ambient halo, outer glow, inner glow and a white-hot core),
/// which is what gives the box its "charged" look.
class LightningBorderPainter extends CustomPainter {
  /// Corner radius of the box.
  final double borderRadius;

  /// Glow intensity between `0` (resting) and `1` (fully charged).
  final double energy;

  /// Normalized (0..1) looping time driving the edge crawl and the core flicker.
  final double flicker;

  /// Color of the electric discharge.
  final Color glowColor;

  /// Border color used while the box is resting.
  final Color baseBorderColor;

  /// Optional fill painted underneath the border.
  final Color? fillColor;

  /// Stroke width of the resting border.
  final double baseBorderWidth;

  /// Maximum displacement, in logical pixels, of the burning edge.
  final double jitter;

  /// Normalized (0..1) position of a bright spark running around the outline,
  /// or `null` when no spark should be drawn.
  final double? sparkPosition;

  /// Multiplier applied to the blur radii, used to widen the halo during the
  /// success finale.
  final double glowScale;

  /// Creates a [LightningBorderPainter].
  const LightningBorderPainter({
    required this.borderRadius,
    required this.energy,
    required this.flicker,
    required this.glowColor,
    required this.baseBorderColor,
    this.fillColor,
    this.baseBorderWidth = 1.5,
    this.jitter = 1.8,
    this.sparkPosition,
    this.glowScale = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final inset = baseBorderWidth / 2;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(inset, inset, size.width - baseBorderWidth,
          size.height - baseBorderWidth),
      Radius.circular(borderRadius),
    );
    final base = Path()..addRRect(rrect);
    final e = energy.clamp(0.0, 1.0);

    if (fillColor != null) {
      canvas.drawRRect(rrect, Paint()..color = fillColor!);
    }

    // The resting border stays visible underneath the discharge.
    canvas.drawPath(
      base,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = baseBorderWidth
        ..color = Color.lerp(baseBorderColor, glowColor, e)!,
    );

    if (e <= 0.01) return;

    final flame = _electrify(base, jitter * e, flicker);
    final hot = Color.lerp(
      glowColor,
      Colors.white,
      (0.35 + 0.25 * math.sin(2 * math.pi * flicker)).clamp(0.0, 1.0),
    )!;

    void stroke(double width, double blur, Color color) {
      canvas.drawPath(
        flame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = color
          ..maskFilter = blur > 0
              ? MaskFilter.blur(BlurStyle.normal, blur)
              : null,
      );
    }

    // Ambient halo bleeding onto the surface behind the box.
    stroke(12 * glowScale, 10 * glowScale,
        glowColor.withValues(alpha: 0.15 * e));
    // Outer glow.
    stroke(6 * glowScale, 4.5 * glowScale,
        glowColor.withValues(alpha: 0.40 * e));

    // Keep the inside of the box clean: the discharge belongs to the edge, so
    // the blurred passes above are masked back out of the interior.
    if (fillColor != null) {
      canvas.drawRRect(
        rrect.deflate(baseBorderWidth + jitter * e * 0.6),
        Paint()..color = fillColor!,
      );
    }

    // Tight rim right on the outline.
    stroke(3, 2.0, glowColor.withValues(alpha: 0.62 * e));
    // White-hot core.
    stroke(1.6 + 0.8 * e, 0.8, hot.withValues(alpha: 0.95 * e));

    if (sparkPosition != null) {
      _paintSpark(canvas, flame, hot, e);
    }
  }

  /// Displaces [base] along its normals with [lightningNoise] so the outline
  /// looks like a burning filament instead of a clean rectangle.
  Path _electrify(Path base, double amplitude, double t) {
    if (amplitude <= 0.05) return base;

    final metrics = base.computeMetrics().toList();
    if (metrics.isEmpty) return base;
    final metric = metrics.first;
    if (metric.length <= 0) return base;

    const samples = 84;
    final result = Path();
    for (int i = 0; i <= samples; i++) {
      final u = i / samples;
      final tangent = metric.getTangentForOffset(metric.length * u.clamp(0.0, 1.0));
      if (tangent == null) continue;

      // Outward normal of the outline.
      final normal = Offset(tangent.vector.dy, -tangent.vector.dx);
      final offset = tangent.position + normal * (lightningNoise(u, t) * amplitude);

      if (i == 0) {
        result.moveTo(offset.dx, offset.dy);
      } else {
        result.lineTo(offset.dx, offset.dy);
      }
    }
    result.close();
    return result;
  }

  /// Draws a bright discharge running around the outline (loading state).
  void _paintSpark(Canvas canvas, Path flame, Color hot, double e) {
    final metrics = flame.computeMetrics().toList();
    if (metrics.isEmpty) return;

    final metric = metrics.first;
    final total = metric.length;
    if (total <= 0) return;

    final head = (sparkPosition! % 1.0) * total;
    final tail = total * 0.20;
    final path = Path();
    if (head + tail <= total) {
      path.addPath(metric.extractPath(head, head + tail), Offset.zero);
    } else {
      path.addPath(metric.extractPath(head, total), Offset.zero);
      path.addPath(metric.extractPath(0, head + tail - total), Offset.zero);
    }

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..color = glowColor.withValues(alpha: 0.55 * e)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = Color.lerp(hot, Colors.white, 0.4)!.withValues(alpha: e),
    );
  }

  @override
  bool shouldRepaint(covariant LightningBorderPainter old) {
    return old.borderRadius != borderRadius ||
        old.energy != energy ||
        old.flicker != flicker ||
        old.glowColor != glowColor ||
        old.baseBorderColor != baseBorderColor ||
        old.fillColor != fillColor ||
        old.baseBorderWidth != baseBorderWidth ||
        old.jitter != jitter ||
        old.sparkPosition != sparkPosition ||
        old.glowScale != glowScale;
  }
}

/// Paints the jagged bolt that bridges two charged boxes.
class LightningLinkPainter extends CustomPainter {
  /// Brightness of the bolt between `0` (hidden) and `1`.
  final double energy;

  /// Normalized (0..1) looping time driving the zig-zag.
  final double flicker;

  /// Color of the discharge.
  final Color glowColor;

  /// Creates a [LightningLinkPainter].
  const LightningLinkPainter({
    required this.energy,
    required this.flicker,
    required this.glowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final e = energy.clamp(0.0, 1.0);
    if (e <= 0.01 || size.isEmpty) return;

    const segments = 7;
    final amplitude = size.height * 0.16 * e;
    final midY = size.height / 2;

    final path = Path()..moveTo(0, midY);
    for (int i = 1; i <= segments; i++) {
      final u = i / segments;
      // Pin both ends to the box edges so the bolt looks connected.
      final taper = math.sin(math.pi * u);
      path.lineTo(
        size.width * u,
        midY + lightningNoise(u * 1.5, flicker) * amplitude * taper,
      );
    }

    void stroke(double width, double blur, Color color) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = color
          ..maskFilter =
              blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null,
      );
    }

    stroke(7, 6, glowColor.withValues(alpha: 0.30 * e));
    stroke(3, 2, glowColor.withValues(alpha: 0.55 * e));
    stroke(
      1.3,
      0,
      Color.lerp(glowColor, Colors.white, 0.55)!.withValues(alpha: 0.9 * e),
    );
  }

  @override
  bool shouldRepaint(covariant LightningLinkPainter old) {
    return old.energy != energy ||
        old.flicker != flicker ||
        old.glowColor != glowColor;
  }
}

/// Paints a glowing check mark that draws itself as [progress] goes to `1`.
class LightningCheckPainter extends CustomPainter {
  /// Drawing progress of the check stroke between `0` and `1`.
  final double progress;

  /// Color of the check mark and of its glow.
  final Color color;

  /// Stroke width of the check mark.
  final double strokeWidth;

  /// Creates a [LightningCheckPainter].
  const LightningCheckPainter({
    required this.progress,
    required this.color,
    this.strokeWidth = 4.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || size.isEmpty) return;

    final full = Path()
      ..moveTo(size.width * 0.27, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.70)
      ..lineTo(size.width * 0.75, size.height * 0.33);

    final drawn = Path();
    for (final metric in full.computeMetrics()) {
      drawn.addPath(
        metric.extractPath(0, metric.length * progress.clamp(0.0, 1.0)),
        Offset.zero,
      );
    }

    canvas.drawPath(
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant LightningCheckPainter old) {
    return old.progress != progress ||
        old.color != color ||
        old.strokeWidth != strokeWidth;
  }
}
