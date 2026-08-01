import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Paints a single node of the nexus lattice: a soft dark rounded rectangle
/// with a hairline border that can be lit by an accent glow.
///
/// While [glow] is `0` only the resting border shows. As it rises the border
/// takes the accent color and a halo builds up underneath the node, which is
/// how the field marks the slot that is about to receive a digit.
class NexusNodePainter extends CustomPainter {
  /// Corner radius of the node.
  final double borderRadius;

  /// Fill color of the node.
  final Color fillColor;

  /// Color of the resting hairline border.
  final Color borderColor;

  /// Stroke width of the border.
  final double borderWidth;

  /// Color of the glow and of the lit border.
  final Color accentColor;

  /// Glow intensity between `0` (resting) and `1` (fully lit).
  final double glow;

  /// Normalized (0..1) position of the pair of arcs chasing each other around
  /// the outline, or `null` when the node carries no arcs.
  final double? arcPosition;

  /// Multiplier applied to the halo radius.
  final double glowScale;

  /// Creates a [NexusNodePainter].
  const NexusNodePainter({
    required this.borderRadius,
    required this.fillColor,
    required this.borderColor,
    required this.accentColor,
    this.borderWidth = 1.4,
    this.glow = 0.0,
    this.arcPosition,
    this.glowScale = 1.0,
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
    final g = glow.clamp(0.0, 1.0);

    // The halo sits under the node and leans downwards, so a lit slot reads as
    // resting on its own light.
    if (g > 0.01) {
      canvas.save();
      canvas.translate(0, size.height * 0.06 * g);
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10 * glowScale
          ..color = accentColor.withValues(alpha: 0.22 * g)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 11 * glowScale),
      );
      canvas.restore();
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4 * glowScale
          ..color = accentColor.withValues(alpha: 0.34 * g)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * glowScale),
      );
    }

    canvas.drawRRect(rrect, Paint()..color = fillColor);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth + 0.4 * g
        ..color = Color.lerp(borderColor, accentColor, g)!,
    );

    if (arcPosition != null) {
      _paintArcs(canvas, Path()..addRRect(rrect));
    }
  }

  /// Two short arcs sitting on opposite ends of the outline, chasing each
  /// other around it while the code is checked.
  void _paintArcs(Canvas canvas, Path outline) {
    final metrics = outline.computeMetrics().toList();
    if (metrics.isEmpty) return;

    final metric = metrics.first;
    final total = metric.length;
    if (total <= 0) return;

    final path = Path();
    for (final offset in const [0.0, 0.5]) {
      final head = ((arcPosition! + offset) % 1.0) * total;
      final tail = total * 0.16;
      if (head + tail <= total) {
        path.addPath(metric.extractPath(head, head + tail), Offset.zero);
      } else {
        path.addPath(metric.extractPath(head, total), Offset.zero);
        path.addPath(metric.extractPath(0, head + tail - total), Offset.zero);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..color = accentColor.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = accentColor,
    );
  }

  @override
  bool shouldRepaint(covariant NexusNodePainter old) {
    return old.borderRadius != borderRadius ||
        old.fillColor != fillColor ||
        old.borderColor != borderColor ||
        old.borderWidth != borderWidth ||
        old.accentColor != accentColor ||
        old.glow != glow ||
        old.arcPosition != arcPosition ||
        old.glowScale != glowScale;
  }
}

/// One edge of the lattice, drawn from [from] to [to] as [progress] runs to 1.
class NexusLink {
  /// Start point of the edge, in the coordinate space of the painter.
  final Offset from;

  /// End point of the edge.
  final Offset to;

  /// How much of the edge has been drawn, between `0` and `1`.
  final double progress;

  /// Creates a [NexusLink].
  const NexusLink({
    required this.from,
    required this.to,
    required this.progress,
  });
}

/// Paints the wires that tie the lattice nodes together.
///
/// Each edge grows out of its start point, led by a bright head that fades
/// once the edge lands on the node at the other end.
class NexusLinkPainter extends CustomPainter {
  /// The edges to draw.
  final List<NexusLink> links;

  /// Color of the settled wire.
  final Color color;

  /// Color of the head leading each wire.
  final Color accentColor;

  /// Global opacity of the lattice, used to fade it out on collapse.
  final double opacity;

  /// Creates a [NexusLinkPainter].
  const NexusLinkPainter({
    required this.links,
    required this.color,
    required this.accentColor,
    this.opacity = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final o = opacity.clamp(0.0, 1.0);
    if (o <= 0.01) return;

    for (final link in links) {
      final p = link.progress.clamp(0.0, 1.0);
      if (p <= 0) continue;

      final head = Offset.lerp(link.from, link.to, p)!;
      canvas.drawLine(
        link.from,
        head,
        Paint()
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: color.a * o),
      );

      // The head only glows while the wire is still travelling.
      if (p < 1.0) {
        canvas.drawCircle(
          head,
          3.0,
          Paint()
            ..color = accentColor.withValues(alpha: 0.55 * o)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        canvas.drawCircle(
          head,
          1.4,
          Paint()..color = accentColor.withValues(alpha: o),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant NexusLinkPainter old) {
    return old.opacity != opacity ||
        old.color != color ||
        old.accentColor != accentColor ||
        old.links.length != links.length ||
        _progressChanged(old.links);
  }

  bool _progressChanged(List<NexusLink> other) {
    for (int i = 0; i < links.length && i < other.length; i++) {
      if (links[i].progress != other[i].progress ||
          links[i].from != other[i].from ||
          links[i].to != other[i].to) {
        return true;
      }
    }
    return false;
  }
}

/// A single shard thrown out by the verified burst.
class NexusParticle {
  /// Direction the shard is thrown in, in radians.
  final double angle;

  /// How far the shard travels, in logical pixels.
  final double distance;

  /// Edge length (squares) or diameter (circles) of the shard.
  final double size;

  /// Rotation the shard picks up along the way, in radians.
  final double spin;

  /// Fraction of the burst the shard waits before taking off.
  final double delay;

  /// Whether the shard is drawn as a circle instead of a rounded square.
  final bool isCircle;

  /// Creates a [NexusParticle].
  const NexusParticle({
    required this.angle,
    required this.distance,
    required this.size,
    required this.spin,
    required this.delay,
    required this.isCircle,
  });

  /// Builds a deterministic spread of [count] shards, so the burst looks
  /// scattered but replays identically.
  static List<NexusParticle> spread(int count, {int seed = 7}) {
    final random = math.Random(seed);
    return List<NexusParticle>.generate(count, (i) {
      final base = 2 * math.pi * i / count;
      return NexusParticle(
        angle: base + (random.nextDouble() - 0.5) * 0.5,
        distance: 52 + random.nextDouble() * 96,
        size: 4 + random.nextDouble() * 9,
        spin: (random.nextDouble() - 0.5) * 4,
        delay: random.nextDouble() * 0.18,
        isCircle: i % 3 == 0,
      );
    });
  }
}

/// Paints the shard burst and the shock ring of the verified state.
class NexusBurstPainter extends CustomPainter {
  /// The shards to draw.
  final List<NexusParticle> particles;

  /// Progress of the burst between `0` and `1`.
  final double progress;

  /// Color of the shards and of the ring.
  final Color color;

  /// Progress of the expanding ring between `0` and `1`.
  final double ringProgress;

  /// Corner radius the ring is drawn with.
  final double ringRadius;

  /// Size of the box the ring expands from.
  final double coreSize;

  /// Creates a [NexusBurstPainter].
  const NexusBurstPainter({
    required this.particles,
    required this.progress,
    required this.color,
    required this.ringProgress,
    required this.ringRadius,
    required this.coreSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final center = Offset(size.width / 2, size.height / 2);

    if (ringProgress > 0 && ringProgress < 1) {
      final t = Curves.easeOutCubic.transform(ringProgress);
      final side = coreSize * (1.0 + 1.4 * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: side, height: side),
          Radius.circular(ringRadius * (1.0 + 0.9 * t)),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = color.withValues(alpha: 0.5 * (1 - t)),
      );
    }

    if (progress <= 0 || progress >= 1) return;

    for (final particle in particles) {
      final span = 1.0 - particle.delay;
      final t = ((progress - particle.delay) / span).clamp(0.0, 1.0);
      if (t <= 0) continue;

      final travelled = Curves.easeOutCubic.transform(t) * particle.distance;
      // A touch of gravity keeps the shards from looking like a flat starburst.
      final pos = center +
          Offset(
            math.cos(particle.angle) * travelled,
            math.sin(particle.angle) * travelled + 26 * t * t,
          );
      final opacity = math.pow(1 - t, 1.4).toDouble();
      final paint = Paint()..color = color.withValues(alpha: opacity);

      if (particle.isCircle) {
        canvas.drawCircle(pos, particle.size / 2, paint);
      } else {
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(particle.spin * t);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: particle.size,
              height: particle.size,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant NexusBurstPainter old) {
    return old.progress != progress ||
        old.ringProgress != ringProgress ||
        old.color != color ||
        old.coreSize != coreSize ||
        old.ringRadius != ringRadius ||
        old.particles != particles;
  }
}

/// Paints the check mark of the verified node as it draws itself.
class NexusCheckPainter extends CustomPainter {
  /// Drawing progress between `0` and `1`.
  final double progress;

  /// Color of the check mark.
  final Color color;

  /// Stroke width of the check mark.
  final double strokeWidth;

  /// Creates a [NexusCheckPainter].
  const NexusCheckPainter({
    required this.progress,
    required this.color,
    this.strokeWidth = 3.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || size.isEmpty) return;

    final full = Path()
      ..moveTo(size.width * 0.29, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.68)
      ..lineTo(size.width * 0.73, size.height * 0.34);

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
        ..strokeWidth = strokeWidth * 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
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
  bool shouldRepaint(covariant NexusCheckPainter old) {
    return old.progress != progress ||
        old.color != color ||
        old.strokeWidth != strokeWidth;
  }
}
