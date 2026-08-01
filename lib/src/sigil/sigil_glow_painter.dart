import 'dart:math' as math;
import 'dart:ui' show PathMetric;
import 'package:flutter/material.dart';

/// Extracts a [length] long slice of [metric] starting at [start], wrapping
/// around the end of the contour.
///
/// The sigil ring is a closed shape and the electron is chased around it
/// forever, so the lit segment regularly straddles the seam where the contour
/// ends and begins again.
Path extractSigilSegment(PathMetric metric, double start, double length) {
  final total = metric.length;
  final path = Path();
  if (total <= 0 || length <= 0) return path;

  final head = start % total;
  final span = math.min(length, total);

  if (head + span <= total) {
    path.addPath(metric.extractPath(head, head + span), Offset.zero);
  } else {
    path.addPath(metric.extractPath(head, total), Offset.zero);
    path.addPath(metric.extractPath(0, head + span - total), Offset.zero);
  }
  return path;
}

/// Paints a resting sigil slot: a dark rounded rectangle with a hairline
/// border and a barely-there gradient that keeps the top edge catching light.
class SigilSlotPainter extends CustomPainter {
  /// Corner radius of the slot.
  final double borderRadius;

  /// Fill color of the slot.
  final Color backgroundColor;

  /// Color of the hairline border.
  final Color borderColor;

  /// Stroke width of the hairline border.
  final double borderWidth;

  /// Creates a [SigilSlotPainter].
  const SigilSlotPainter({
    required this.borderRadius,
    required this.backgroundColor,
    required this.borderColor,
    this.borderWidth = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final inset = borderWidth / 2;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        inset,
        inset,
        size.width - borderWidth,
        size.height - borderWidth,
      ),
      Radius.circular(borderRadius),
    );

    final isLight = backgroundColor.computeLuminance() > 0.5;
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(backgroundColor, isLight ? Colors.black : Colors.white, 0.04)!,
            backgroundColor,
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth
        ..color = borderColor,
    );
  }

  @override
  bool shouldRepaint(covariant SigilSlotPainter old) {
    return old.borderRadius != borderRadius ||
        old.backgroundColor != backgroundColor ||
        old.borderColor != borderColor ||
        old.borderWidth != borderWidth;
  }
}

/// Paints the single travelling ring of the sigil style.
///
/// The ring is one lit rounded rectangle that never blinks — it glides from
/// slot to slot. Around its outline a short bright arc, the *electron*, is
/// chased by [electron]; that arc is the widget's heartbeat and doubles as the
/// loading indicator once the ring stretches over the whole row.
class SigilRingPainter extends CustomPainter {
  /// Corner radius of the ring.
  final double borderRadius;

  /// Color of the ring and of its glow.
  final Color color;

  /// Overall brightness between `0` (invisible) and `1`.
  final double intensity;

  /// Normalized (0..1) position of the electron along the outline, or `null`
  /// while the arc should not be drawn.
  final double? electron;

  /// Length of the electron arc as a fraction of the outline.
  final double electronLength;

  /// Stroke width of the ring itself.
  final double strokeWidth;

  /// Fraction of the outline that is drawn, used to make the ring draw itself
  /// during the success finale.
  final double sweep;

  /// Multiplier applied to the blur radii of the glow passes.
  final double glowScale;

  /// Creates a [SigilRingPainter].
  const SigilRingPainter({
    required this.borderRadius,
    required this.color,
    this.intensity = 1.0,
    this.electron,
    this.electronLength = 0.13,
    this.strokeWidth = 1.6,
    this.sweep = 1.0,
    this.glowScale = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final e = intensity.clamp(0.0, 1.0);
    if (e <= 0.01) return;

    final inset = strokeWidth / 2;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        inset,
        inset,
        size.width - strokeWidth,
        size.height - strokeWidth,
      ),
      Radius.circular(borderRadius),
    );

    final full = Path()..addRRect(rrect);
    final metrics = full.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final total = metric.length;
    if (total <= 0) return;

    final s = sweep.clamp(0.0, 1.0);
    // The ring is drawn from the top-centre outwards so that a partial sweep
    // reads as a ring closing in on itself rather than a stray arc.
    final ring = s >= 1.0
        ? full
        : extractSigilSegment(metric, total * 0.5 * (1 - s), total * s);

    void stroke(Path path, double width, double blur, Color paintColor) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = paintColor
          ..maskFilter =
              blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null,
      );
    }

    // Ambient wash bleeding onto the card behind the ring.
    stroke(ring, 10 * glowScale, 12 * glowScale,
        color.withValues(alpha: 0.16 * e));
    // Halo hugging the outline.
    stroke(ring, strokeWidth * 3.0, 5.0 * glowScale,
        color.withValues(alpha: 0.30 * e));
    // The ring itself.
    stroke(ring, strokeWidth, 0, color.withValues(alpha: 0.90 * e));

    if (electron == null || s < 1.0) return;

    // The dash is the electron: one lit segment on the dark track.
    final arc = extractSigilSegment(
      metric,
      electron! * total,
      total * electronLength.clamp(0.02, 1.0),
    );
    final hot = Color.lerp(color, Colors.white, 0.55)!;

    stroke(arc, strokeWidth * 5.0, 7.0 * glowScale,
        color.withValues(alpha: 0.45 * e));
    stroke(arc, strokeWidth * 1.9, 1.6, hot.withValues(alpha: 0.95 * e));
  }

  @override
  bool shouldRepaint(covariant SigilRingPainter old) {
    return old.borderRadius != borderRadius ||
        old.color != color ||
        old.intensity != intensity ||
        old.electron != electron ||
        old.electronLength != electronLength ||
        old.strokeWidth != strokeWidth ||
        old.sweep != sweep ||
        old.glowScale != glowScale;
  }
}

/// Paints the spark that flashes along the bottom edge of a slot the moment
/// its digit lands.
class SigilSparkPainter extends CustomPainter {
  /// Progress of the flash between `0` and `1`.
  final double progress;

  /// Color of the spark.
  final Color color;

  /// Creates a [SigilSparkPainter].
  const SigilSparkPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0.0 || p >= 1.0 || size.isEmpty) return;

    // Grow fast, fade slow: the spark is a strike, not a slide.
    final width = size.width * 0.62 * Curves.easeOutCubic.transform(
          (p / 0.35).clamp(0.0, 1.0),
        );
    final alpha = 1.0 - Curves.easeIn.transform(p);
    final y = size.height - 1.5;
    final half = width / 2;

    canvas.drawLine(
      Offset(size.width / 2 - half, y),
      Offset(size.width / 2 + half, y),
      Paint()
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: 0.45 * alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawLine(
      Offset(size.width / 2 - half, y),
      Offset(size.width / 2 + half, y),
      Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = Color.lerp(color, Colors.white, 0.4)!
            .withValues(alpha: 0.95 * alpha),
    );
  }

  @override
  bool shouldRepaint(covariant SigilSparkPainter old) {
    return old.progress != progress || old.color != color;
  }
}

/// Paints the concentric halo that keeps breathing around the verified box.
class SigilHaloPainter extends CustomPainter {
  /// Breathing progress between `0` and `1`.
  final double progress;

  /// Color of the halo.
  final Color color;

  /// Corner radius of the box the halo wraps.
  final double borderRadius;

  /// Number of rings pushed outwards.
  final int rings;

  /// Creates a [SigilHaloPainter].
  const SigilHaloPainter({
    required this.progress,
    required this.color,
    required this.borderRadius,
    this.rings = 2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final center = Offset(size.width / 2, size.height / 2);

    // Soft radial bloom sitting under the rings.
    canvas.drawCircle(
      center,
      size.width * (0.85 + 0.10 * progress),
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.26),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: center, radius: size.width * 0.95),
        ),
    );

    for (int i = 0; i < rings; i++) {
      // Each ring starts a little later than the one before it.
      final t = (progress + i / rings) % 1.0;
      final spread = 1.0 + 0.55 * t;
      final alpha = (1.0 - t) * 0.34;
      if (alpha <= 0.01) continue;

      final rect = Rect.fromCenter(
        center: center,
        width: size.width * spread,
        height: size.height * spread,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(borderRadius * spread)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = color.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant SigilHaloPainter old) {
    return old.progress != progress ||
        old.color != color ||
        old.borderRadius != borderRadius ||
        old.rings != rings;
  }
}

/// Paints the check mark that draws itself inside the verified box.
class SigilCheckPainter extends CustomPainter {
  /// Drawing progress of the stroke between `0` and `1`.
  final double progress;

  /// Color of the check mark and of its glow.
  final Color color;

  /// Stroke width of the check mark.
  final double strokeWidth;

  /// Creates a [SigilCheckPainter].
  const SigilCheckPainter({
    required this.progress,
    required this.color,
    this.strokeWidth = 3.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0 || size.isEmpty) return;

    final full = Path()
      ..moveTo(size.width * 0.30, size.height * 0.52)
      ..lineTo(size.width * 0.45, size.height * 0.68)
      ..lineTo(size.width * 0.72, size.height * 0.34);

    final drawn = Path();
    for (final metric in full.computeMetrics()) {
      drawn.addPath(metric.extractPath(0, metric.length * p), Offset.zero);
    }

    canvas.drawPath(
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color.withValues(alpha: 0.40)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Color.lerp(color, Colors.white, 0.25)!,
    );
  }

  @override
  bool shouldRepaint(covariant SigilCheckPainter old) {
    return old.progress != progress ||
        old.color != color ||
        old.strokeWidth != strokeWidth;
  }
}
