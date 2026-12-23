import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// What the slingshot fires, and what it fires at.
enum SlingshotStyle {
  /// Every digit cuts a notch into a key, which is then shot into a padlock.
  key,

  /// Every digit pulls an avatar further back and opens a portal wider; the
  /// avatar is then shot through the portal.
  avatar,
}

/// Fixed geometry of a slingshot stage, in design units.
///
/// Painters work in a space whose origin sits at the top center of the stage
/// and whose height is [height]; [enter] maps a canvas onto it.
class SlingshotRig {
  /// Height of the stage in design units.
  final double height;

  /// Payload position once it has hit the target.
  final double targetY;

  /// Payload position with nothing typed.
  final double restY;

  /// How much further back a complete code pulls the payload.
  final double pullDistance;

  /// Distance from the payload position to its top edge.
  final double payloadTop;

  /// Distance from the payload position to the underside of the pouch.
  final double payloadBottom;

  /// Vertical position of the two posts.
  final double postY;

  /// Where the aim dots stop below the target.
  final double aimEndY;

  /// Center of the target, where bursts originate.
  final double targetCenterY;

  /// How deep the pouch wraps around the payload.
  final double pouchDepth;

  /// Creates a [SlingshotRig].
  const SlingshotRig({
    required this.height,
    required this.targetY,
    required this.restY,
    required this.pullDistance,
    required this.payloadTop,
    required this.payloadBottom,
    required this.postY,
    required this.aimEndY,
    required this.targetCenterY,
    required this.pouchDepth,
  });

  /// Rig of [SlingshotStyle.key]. The payload position is the tip of the key.
  static const key = SlingshotRig(
    height: 386,
    targetY: 66,
    restY: 172,
    pullDistance: 43,
    payloadTop: 0,
    payloadBottom: 164,
    postY: 263,
    aimEndY: 170,
    targetCenterY: 106,
    pouchDepth: 17,
  );

  /// Rig of [SlingshotStyle.avatar]. The payload position is its center.
  static const avatar = SlingshotRig(
    height: 368,
    targetY: 58,
    restY: 214,
    pullDistance: 102,
    payloadTop: -34,
    payloadBottom: 37,
    postY: 205,
    aimEndY: 108,
    targetCenterY: 58,
    pouchDepth: 12,
  );

  /// The rig used by [style].
  static SlingshotRig of(SlingshotStyle style) =>
      style == SlingshotStyle.key ? key : avatar;

  /// Pixels per design unit on a stage of [size].
  double scaleFor(Size size) => size.height / height;

  /// Maps [canvas] onto design space and returns half the stage width in it.
  double enter(Canvas canvas, Size size) {
    final scale = scaleFor(size);
    canvas.translate(size.width / 2, 0);
    canvas.scale(scale);
    return size.width / 2 / scale;
  }
}

/// [color] mixed with white by [t].
Color slingshotTint(Color color, double t) =>
    Color.lerp(color, Colors.white, t)!;

/// [color] mixed with black by [t].
Color slingshotShade(Color color, double t) =>
    Color.lerp(color, Colors.black, t)!;

/// Paints a soft round glow without the cost of a blur filter.
void paintSlingshotGlow(
  Canvas canvas,
  Offset center,
  double radius,
  Color color,
) {
  final rect = Rect.fromCircle(center: center, radius: radius);
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
      ).createShader(rect),
  );
}

/// Paints the elastic: the two bands, or the pouch and posts in front of the
/// payload when [foreground] is true.
class SlingshotBandPainter extends CustomPainter {
  /// Geometry of the stage.
  final SlingshotRig rig;

  /// Lowest point of the pouch, in design units.
  final double pouchY;

  /// Color of the elastic.
  final Color color;

  /// Paints the pouch and posts instead of the bands.
  final bool foreground;

  /// Creates a [SlingshotBandPainter].
  const SlingshotBandPainter({
    required this.rig,
    required this.pouchY,
    required this.color,
    required this.foreground,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final halfWidth = rig.enter(canvas, size);
    final postX = math.min(112.0, halfWidth - 14);
    final stretch = pouchY - rig.postY;

    // Flat bar when slack, cradle once something sits in it.
    final wrap = (stretch / 34).clamp(0.0, 1.0);
    final pouchHalf = lerpDouble(21, 27, wrap)!;
    final depth = rig.pouchDepth * wrap;
    final left = Offset(-pouchHalf, pouchY - depth);
    final right = Offset(pouchHalf, pouchY - depth);

    final dark = slingshotShade(color, 0.42);

    if (!foreground) {
      // Elastic thins out as it is pulled.
      final width = lerpDouble(8.5, 4.6, (stretch / 120).clamp(0.0, 1.0))!;
      final path = Path()
        ..moveTo(-postX, rig.postY)
        ..lineTo(left.dx, left.dy)
        ..moveTo(postX, rig.postY)
        ..lineTo(right.dx, right.dy);
      canvas.drawPath(
        path.shift(const Offset(0, 4)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = color.withValues(alpha: 0.12),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = color,
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 0.42
          ..color = slingshotTint(color, 0.55),
      );
      return;
    }

    final pouch = Path()
      ..moveTo(left.dx, left.dy)
      ..quadraticBezierTo(0, pouchY + depth, right.dx, right.dy);
    canvas.drawPath(
      pouch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 10
        ..color = dark,
    );
    canvas.drawPath(
      pouch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.6
        ..color = slingshotTint(color, 0.25).withValues(alpha: 0.8),
    );

    for (final x in [-postX, postX]) {
      final center = Offset(x, rig.postY);
      canvas.drawCircle(center, 9, Paint()..color = Colors.white);
      canvas.drawCircle(
        center,
        9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = dark,
      );
    }
  }

  @override
  bool shouldRepaint(SlingshotBandPainter oldDelegate) =>
      oldDelegate.pouchY != pouchY ||
      oldDelegate.color != color ||
      oldDelegate.foreground != foreground ||
      oldDelegate.rig != rig;
}

/// Paints the dotted aim line and the streak behind a payload in flight.
class SlingshotAimPainter extends CustomPainter {
  /// Geometry of the stage.
  final SlingshotRig rig;

  /// Current payload position.
  final double payloadY;

  /// Position of the bright pulse travelling from payload to target, 0..1.
  /// Nothing is highlighted at 0.
  final double pulse;

  /// Strength of the streak, 0..1.
  final double streak;

  /// Color of the dots and streak.
  final Color color;

  /// Creates a [SlingshotAimPainter].
  const SlingshotAimPainter({
    required this.rig,
    required this.payloadY,
    required this.pulse,
    required this.streak,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    rig.enter(canvas, size);

    const gap = 8.5;
    final start = payloadY + rig.payloadTop - 7;
    final span = start - rig.aimEndY;
    if (span > 0) {
      final head = start - span * pulse;
      for (var y = rig.aimEndY; y <= start; y += gap) {
        final near = pulse <= 0 || pulse >= 1
            ? 0.0
            : (1 - (y - head).abs() / (gap * 1.6)).clamp(0.0, 1.0);
        // Dots fade in as the payload clears them rather than popping.
        final fade = ((start - y) / gap).clamp(0.0, 1.0);
        canvas.drawCircle(
          Offset(0, y),
          1.3 + 1.2 * near,
          Paint()..color = color.withValues(alpha: (0.38 + 0.62 * near) * fade),
        );
      }
    }

    if (streak > 0) {
      final top = payloadY + rig.payloadBottom - 14;
      final length = 74 * streak;
      final rect = Rect.fromLTRB(-14, top, 14, top + length);
      canvas.drawPath(
        Path()
          ..moveTo(-14, top)
          ..lineTo(14, top)
          ..lineTo(6, top + length)
          ..lineTo(-6, top + length)
          ..close(),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0.45 * streak),
              color.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(SlingshotAimPainter oldDelegate) =>
      oldDelegate.payloadY != payloadY ||
      oldDelegate.pulse != pulse ||
      oldDelegate.streak != streak ||
      oldDelegate.color != color ||
      oldDelegate.rig != rig;
}

/// Paints the rings and specks thrown off when the payload is judged.
class SlingshotBurstPainter extends CustomPainter {
  /// Geometry of the stage.
  final SlingshotRig rig;

  /// Progress of the burst, 0..1.
  final double t;

  /// Color of the rings and most specks.
  final Color color;

  /// Color of the remaining specks.
  final Color accentColor;

  /// Radius the rings start from.
  final double startRadius;

  /// Radius the rings fade out at.
  final double endRadius;

  /// Creates a [SlingshotBurstPainter].
  const SlingshotBurstPainter({
    required this.rig,
    required this.t,
    required this.color,
    required this.accentColor,
    this.startRadius = 52,
    this.endRadius = 118,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    rig.enter(canvas, size);
    final center = Offset(0, rig.targetCenterY);

    for (var i = 0; i < 3; i++) {
      final local = ((t - i * 0.09) / 0.62).clamp(0.0, 1.0);
      if (local <= 0 || local >= 1) continue;
      final eased = Curves.easeOutCubic.transform(local);
      canvas.drawCircle(
        center,
        lerpDouble(startRadius, endRadius, eased)!,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = lerpDouble(2.4, 0.6, eased)!
          ..color = color.withValues(alpha: 0.6 * (1 - local)),
      );
    }

    // Seeded so every frame throws the same specks.
    final random = math.Random(11);
    const count = 22;
    for (var i = 0; i < count; i++) {
      final angle = 2 * math.pi * i / count + random.nextDouble() * 0.4;
      final reach = 26 + random.nextDouble() * 48;
      final radius = 1.2 + random.nextDouble() * 1.6;
      final eased = Curves.easeOutCubic.transform(t);
      final distance = startRadius + reach * eased;
      canvas.drawCircle(
        center +
            Offset(
              math.cos(angle) * distance,
              math.sin(angle) * distance + 16 * t * t,
            ),
        radius * (1 - 0.5 * t),
        Paint()
          ..color = (i % 4 == 0 ? accentColor : color).withValues(
            alpha: 0.9 * (1 - t),
          ),
      );
    }
  }

  @override
  bool shouldRepaint(SlingshotBurstPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.color != color ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.startRadius != startRadius ||
      oldDelegate.endRadius != endRadius ||
      oldDelegate.rig != rig;
}

/// Paints the portal the avatar is fired through.
class SlingshotPortalPainter extends CustomPainter {
  /// Geometry of the stage.
  final SlingshotRig rig;

  /// How far the portal has opened while typing, 0..1.
  final double openness;

  /// Color of the portal.
  final Color color;

  /// Progress of the cross shown when the avatar is turned away, 0..1.
  final double crossT;

  /// Rotation of the waiting arc in turns, or null while not waiting.
  final double? spin;

  /// Progress of the portal swallowing the stage on success, 0..1.
  final double burstT;

  /// Creates a [SlingshotPortalPainter].
  const SlingshotPortalPainter({
    required this.rig,
    required this.openness,
    required this.color,
    this.crossT = 0,
    this.spin,
    this.burstT = 0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    rig.enter(canvas, size);
    final center = Offset(0, rig.targetCenterY);
    final base = lerpDouble(13, 38, openness.clamp(0.0, 1.1))!;
    final alpha = 1 - burstT;
    if (alpha <= 0) return;

    if (burstT > 0) {
      final radius = lerpDouble(base, 330, burstT)!;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22
          ..color = color.withValues(alpha: 0.22 * alpha),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: 0.5 * alpha),
              color.withValues(alpha: 0.08 * alpha),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
      return;
    }

    paintSlingshotGlow(
      canvas,
      center,
      base * 1.75 + 6,
      color.withValues(alpha: 0.38),
    );

    final rect = Rect.fromCircle(center: center, radius: base);
    canvas.drawCircle(
      center,
      base,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            slingshotShade(color, 0.82),
            slingshotShade(color, 0.35),
            slingshotTint(color, 0.12),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(rect),
    );

    // The empty seat the avatar is meant to fill.
    final seat = ((openness - 0.35) / 0.4).clamp(0.0, 1.0) * (1 - crossT);
    if (seat > 0) {
      canvas.save();
      canvas.clipPath(Path()..addOval(rect));
      final paint = Paint()
        ..color = slingshotTint(color, 0.45).withValues(alpha: 0.32 * seat);
      canvas.drawCircle(center - Offset(0, base * 0.14), base * 0.23, paint);
      canvas.drawOval(
        Rect.fromCenter(
          center: center + Offset(0, base * 0.62),
          width: base * 1.0,
          height: base * 0.86,
        ),
        paint,
      );
      canvas.restore();
    }

    canvas.drawCircle(
      center,
      base,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = slingshotTint(color, 0.7),
    );

    final spin = this.spin;
    if (spin != null) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: base + 7),
        spin * 2 * math.pi,
        math.pi * 0.7,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3
          ..color = color,
      );
    }

    if (crossT > 0) {
      final arm = base * 0.3 * crossT;
      final paint = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = base * 0.12
        ..color = Colors.white.withValues(alpha: crossT);
      canvas.drawLine(
        center - Offset(arm, arm),
        center + Offset(arm, arm),
        paint,
      );
      canvas.drawLine(
        center - Offset(-arm, arm),
        center + Offset(-arm, arm),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(SlingshotPortalPainter oldDelegate) =>
      oldDelegate.openness != openness ||
      oldDelegate.color != color ||
      oldDelegate.crossT != crossT ||
      oldDelegate.spin != spin ||
      oldDelegate.burstT != burstT ||
      oldDelegate.rig != rig;
}
