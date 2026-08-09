import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';

// ──────────────────────────────────────────────────────────────────────────────
//  BlobPalette
// ──────────────────────────────────────────────────────────────────────────────

/// The four tones that make up one blob body: the base fill, the outer glow,
/// the lit highlight near the top-left, and the shaded far edge.
@immutable
class BlobPalette {
  /// Base fill of the body.
  final Color color;

  /// Color of the soft halo painted behind the body.
  final Color glow;

  /// Lit tone at the top-left of the radial body gradient.
  final Color highlight;

  /// Shaded tone at the bottom-right of the radial body gradient.
  final Color deep;

  /// Creates a palette from explicit tones.
  const BlobPalette({
    required this.color,
    required this.glow,
    required this.highlight,
    required this.deep,
  });

  /// Derives a full palette from a single accent color.
  factory BlobPalette.fromColor(Color color) => BlobPalette(
        color: color,
        glow: color.withValues(alpha: 0.55),
        highlight: Color.lerp(color, Colors.white, 0.24)!,
        deep: Color.lerp(color, Colors.black, 0.26)!,
      );

  /// Linearly interpolates between two palettes.
  static BlobPalette lerp(BlobPalette a, BlobPalette b, double t) => BlobPalette(
        color: Color.lerp(a.color, b.color, t)!,
        glow: Color.lerp(a.glow, b.glow, t)!,
        highlight: Color.lerp(a.highlight, b.highlight, t)!,
        deep: Color.lerp(a.deep, b.deep, t)!,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BlobPalette &&
          other.color == color &&
          other.glow == glow &&
          other.highlight == highlight &&
          other.deep == deep;

  @override
  int get hashCode => Object.hash(color, glow, highlight, deep);
}

// ──────────────────────────────────────────────────────────────────────────────
//  BlobBodyPainter — chomping body that morphs into the verified squircle
// ──────────────────────────────────────────────────────────────────────────────

/// Paints the blob mascot.
///
/// The body is a circle with a wedge bitten out of its right side; closing the
/// wedge and raising [squircleT] turns it into the rounded square used for the
/// verified state. [sweepPalette] paints the success color washing across the
/// body from the mouth hinge outwards.
class BlobBodyPainter extends CustomPainter {
  /// Tones of the body.
  final BlobPalette palette;

  /// Tones washed over [palette] as [sweepProgress] grows. Null disables it.
  final BlobPalette? sweepPalette;

  /// 0 = no wash, 1 = [sweepPalette] covers the whole body.
  final double sweepProgress;

  /// 0 = mouth shut, 1 = mouth wide open. The wedge always points right.
  final double mouthOpenness;

  /// 0 = circle, 1 = rounded square.
  final double squircleT;

  /// Multiplier on the outer glow radius and opacity.
  final double glowStrength;

  /// Whether to draw the glossy top-left reflection.
  final bool showGloss;

  /// Creates a blob body painter.
  const BlobBodyPainter({
    required this.palette,
    required this.mouthOpenness,
    this.sweepPalette,
    this.sweepProgress = 0,
    this.squircleT = 0,
    this.glowStrength = 1,
    this.showGloss = true,
  });

  /// Widest the mouth ever opens, as a half-angle.
  static const double _maxMouthHalfAngle = 46 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    if (radius <= 0) return;

    final shape = _buildShape(center, radius);
    final bounds = Rect.fromCircle(center: center, radius: radius);

    // Soft halo behind everything.
    final glowColor = sweepPalette == null
        ? palette.glow
        : Color.lerp(palette.glow, sweepPalette!.glow, sweepProgress)!;
    if (glowStrength > 0.01) {
      canvas.drawPath(
        shape,
        Paint()
          ..color = glowColor.withValues(
            alpha: (glowColor.a * glowStrength).clamp(0.0, 1.0),
          )
          ..maskFilter =
              MaskFilter.blur(BlurStyle.normal, 14 * glowStrength.clamp(0.4, 2.0)),
      );
    }

    _paintBody(canvas, shape, bounds, center, radius, palette);

    // Success color washing in from the mouth hinge, with a feathered edge so
    // the two colors bleed into each other instead of meeting at a hard line.
    if (sweepPalette != null && sweepProgress > 0.001) {
      final origin = Offset(center.dx + radius * 0.9, center.dy);
      final reach =
          radius * 2.6 * Curves.easeOutCubic.transform(sweepProgress.clamp(0.0, 1.0));
      final layerBounds = Rect.fromCircle(center: center, radius: radius * 3);

      canvas.saveLayer(layerBounds, Paint());
      canvas.save();
      canvas.clipPath(shape);
      _paintBody(canvas, shape, bounds, center, radius, sweepPalette!);
      canvas.restore();
      canvas.drawRect(
        layerBounds,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = RadialGradient(
            colors: const [Colors.white, Colors.white, Colors.transparent],
            stops: const [0.0, 0.74, 1.0],
          ).createShader(Rect.fromCircle(center: origin, radius: reach)),
      );
      canvas.restore();
    }
  }

  /// Circle → rounded square, with the mouth wedge cut away.
  Path _buildShape(Offset center, double radius) {
    final corner = lerpDouble(radius, radius * 0.42, squircleT.clamp(0.0, 1.0))!;
    Path shape = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center,
            width: radius * 2,
            height: radius * 2,
          ),
          Radius.circular(corner),
        ),
      );

    // Below this the wedge degenerates into a hairline crack across the body,
    // so the lips just snap shut instead.
    if (mouthOpenness > 0.12) {
      final half = _maxMouthHalfAngle * mouthOpenness.clamp(0.0, 1.0);
      final reach = radius * 2.6;
      // The hinge sits slightly behind center so the lips meet cleanly when the
      // mouth is nearly shut.
      final hinge = Offset(center.dx - radius * 0.06, center.dy);
      final wedge = Path()
        ..moveTo(hinge.dx, hinge.dy)
        ..lineTo(hinge.dx + reach * math.cos(-half), hinge.dy + reach * math.sin(-half))
        ..lineTo(hinge.dx + reach * math.cos(half), hinge.dy + reach * math.sin(half))
        ..close();
      shape = Path.combine(PathOperation.difference, shape, wedge);
    }

    return shape;
  }

  void _paintBody(
    Canvas canvas,
    Path shape,
    Rect bounds,
    Offset center,
    double radius,
    BlobPalette tones,
  ) {
    canvas.drawPath(
      shape,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.44),
          radius: 0.95,
          colors: [tones.highlight, tones.color, tones.deep],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(bounds),
    );

    if (showGloss) {
      // A diffuse sheen, not a hard dot — a crisp oval here reads as an eye.
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx - radius * 0.3, center.dy - radius * 0.44),
          width: radius * 0.8,
          height: radius * 0.42,
        ),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.16)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.14),
      );
    }
  }

  @override
  bool shouldRepaint(covariant BlobBodyPainter oldDelegate) {
    return oldDelegate.palette != palette ||
        oldDelegate.sweepPalette != sweepPalette ||
        oldDelegate.sweepProgress != sweepProgress ||
        oldDelegate.mouthOpenness != mouthOpenness ||
        oldDelegate.squircleT != squircleT ||
        oldDelegate.glowStrength != glowStrength ||
        oldDelegate.showGloss != showGloss;
  }
}

// ──────────────────────────────────────────────────────────────────────────────
//  BlobCheckPainter — stroke-drawn tick
// ──────────────────────────────────────────────────────────────────────────────

/// Draws the verified tick as a stroke that writes itself in.
class BlobCheckPainter extends CustomPainter {
  /// How much of the stroke is drawn, 0..1.
  final double progress;

  /// Stroke color.
  final Color color;

  /// Stroke width in logical pixels.
  final double strokeWidth;

  /// Creates a check painter.
  const BlobCheckPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.001) return;

    final path = Path()
      ..moveTo(size.width * 0.26, size.height * 0.53)
      ..lineTo(size.width * 0.43, size.height * 0.71)
      ..lineTo(size.width * 0.75, size.height * 0.32);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (progress >= 0.999) {
      canvas.drawPath(path, paint);
      return;
    }

    for (final metric in path.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * progress),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant BlobCheckPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}

// ──────────────────────────────────────────────────────────────────────────────
//  BlobParticle & BlobParticlePainter — success confetti
// ──────────────────────────────────────────────────────────────────────────────

/// One piece of confetti thrown out by the success burst.
class BlobParticle {
  /// Horizontal travel at full progress.
  final double dx;

  /// Vertical travel at full progress.
  final double dy;

  /// Edge length (squares/diamonds) or diameter (circles).
  final double size;

  /// Fraction of the burst spent waiting before this piece launches.
  final double delay;

  /// Whether the piece is drawn as a dot.
  final bool isCircle;

  /// Whether a square piece is rotated 45° at rest.
  final bool isDiamond;

  /// Turns the piece makes over its lifetime.
  final double spin;

  /// Fill color.
  final Color color;

  /// Creates a confetti piece.
  BlobParticle({
    required this.dx,
    required this.dy,
    required this.size,
    required this.delay,
    required this.isCircle,
    required this.color,
    this.isDiamond = false,
    this.spin = 0,
  });
}

/// Paints the outward confetti burst of the verified state.
class BlobParticlePainter extends CustomPainter {
  /// The pieces to draw.
  final List<BlobParticle> particles;

  /// Overall burst progress, 0..1.
  final double t;

  /// Creates a particle painter.
  const BlobParticlePainter({required this.particles, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);

    for (final p in particles) {
      final localT = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (localT <= 0) continue;

      final travel = Curves.easeOutCubic.transform(localT);
      // A touch of gravity so the pieces arc instead of flying dead straight.
      final pos = center +
          Offset(p.dx * travel, p.dy * travel + p.size * 2.4 * travel * travel);
      final opacity = (1 - Curves.easeInCubic.transform(localT)).clamp(0.0, 1.0);
      final scale =
          0.4 + 0.6 * Curves.easeOutBack.transform((localT * 2.4).clamp(0.0, 1.0));

      final paint = Paint()..color = p.color.withValues(alpha: opacity);

      if (p.isCircle) {
        canvas.drawCircle(pos, (p.size / 2) * scale, paint);
        continue;
      }

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate((p.isDiamond ? math.pi / 4 : 0) + p.spin * travel);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size * scale,
            height: p.size * scale,
          ),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant BlobParticlePainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.particles != particles;
}
