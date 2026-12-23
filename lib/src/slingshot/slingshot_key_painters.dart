import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'slingshot_painters.dart';

/// Outline of the key blade: where the notches sit and how deep they are.
///
/// The padlock pins ride on the same outline, so they rise and fall over the
/// cuts as the key slides past them.
class SlingshotKeyProfile {
  /// Current depth of every notch, from tip to collar.
  final List<double> depths;

  /// Creates a [SlingshotKeyProfile].
  const SlingshotKeyProfile(this.depths);

  /// Half the width of an uncut blade.
  static const double bladeHalf = 11;

  /// Length of the blade from tip to collar.
  static const double bladeLength = 96;

  /// Distance between two neighbouring notches for a code of [count] digits.
  static double pitch(int count) => math.min(16, 84 / count);

  /// Distance of notch [index] from the tip.
  static double notchOffset(int index, int count) =>
      45 + (index - (count - 1) / 2) * pitch(count);

  /// Finished depth of the notch cut for [digit].
  static double depthFor(int digit) => 3.5 + digit * 0.72;

  /// Position of the cut edge at [y] below the tip.
  double edgeAt(double y) {
    if (y < 0) return double.negativeInfinity;
    final taper = y < 10 ? lerpDouble(3, bladeHalf, y / 10)! : bladeHalf;
    final size = pitch(depths.length) / 14;
    var cut = 0.0;
    for (var i = 0; i < depths.length; i++) {
      final distance = (y - notchOffset(i, depths.length)).abs();
      final wall = (1 - (distance - 1.4 * size) / (4.6 * size)).clamp(0.0, 1.0);
      cut = math.max(cut, depths[i] * wall);
    }
    return math.min(taper, bladeHalf - cut);
  }
}

/// Paints the key, including the digit labels and the sparks of a fresh cut.
class SlingshotKeyPainter extends CustomPainter {
  /// Geometry of the stage.
  final SlingshotRig rig;

  /// Position of the tip.
  final double tipY;

  /// Rotation around the bow, in radians.
  final double angle;

  /// Cut state of the blade.
  final SlingshotKeyProfile profile;

  /// Digit shown next to each notch, empty for uncut notches.
  final List<String> labels;

  /// Opacity of the digit labels.
  final double labelOpacity;

  /// Progress of the sparks at each notch; 0 and 1 paint nothing.
  final List<double> sparks;

  /// Base color of the metal.
  final Color color;

  /// Color of the digit labels.
  final Color labelColor;

  /// Style of the digit labels.
  final TextStyle? labelStyle;

  /// Creates a [SlingshotKeyPainter].
  const SlingshotKeyPainter({
    required this.rig,
    required this.tipY,
    required this.profile,
    required this.labels,
    required this.sparks,
    required this.color,
    required this.labelColor,
    this.angle = 0,
    this.labelOpacity = 1,
    this.labelStyle,
  });

  static const _bowCenter = Offset(0, 133);
  static const _bowRadius = 26.0;

  @override
  void paint(Canvas canvas, Size size) {
    rig.enter(canvas, size);
    canvas.translate(0, tipY);
    if (angle != 0) {
      canvas.translate(_bowCenter.dx, _bowCenter.dy);
      canvas.rotate(angle);
      canvas.translate(-_bowCenter.dx, -_bowCenter.dy);
    }

    final light = slingshotTint(color, 0.45);
    final deep = slingshotShade(color, 0.28);
    final edge = slingshotShade(color, 0.42);

    // Blade.
    const half = SlingshotKeyProfile.bladeHalf;
    const length = SlingshotKeyProfile.bladeLength;
    final blade = Path()..moveTo(-3, 0);
    for (var y = 0.0; y <= length; y += 0.8) {
      blade.lineTo(profile.edgeAt(y), y);
    }
    blade
      ..lineTo(half, length)
      ..lineTo(-half, length)
      ..lineTo(-half, 10)
      ..close();
    canvas.drawPath(
      blade,
      Paint()
        ..shader = LinearGradient(
          colors: [deep, light, color, slingshotShade(color, 0.12)],
          stops: const [0, 0.28, 0.6, 1],
        ).createShader(const Rect.fromLTRB(-half, 0, half, length)),
    );
    canvas.drawPath(
      blade,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = edge.withValues(alpha: 0.7),
    );
    // Milled groove along the uncut side.
    canvas.drawRRect(
      RRect.fromLTRBR(-7.6, 12, -5, length, const Radius.circular(1.3)),
      Paint()..color = edge.withValues(alpha: 0.75),
    );

    // Bow.
    final bowRect = Rect.fromCircle(center: _bowCenter, radius: _bowRadius);
    final bow = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(bowRect)
      ..addOval(
        Rect.fromCircle(center: _bowCenter + const Offset(0, 2), radius: 9.5),
      );
    canvas.drawPath(
      bow.shift(const Offset(0, 3)),
      Paint()..color = Colors.black.withValues(alpha: 0.10),
    );
    canvas.drawPath(
      bow,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, color, deep],
        ).createShader(bowRect),
    );
    canvas.drawCircle(
      _bowCenter,
      _bowRadius - 3,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = light.withValues(alpha: 0.7),
    );
    canvas.drawCircle(
      _bowCenter + const Offset(0, 2),
      9.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = edge.withValues(alpha: 0.7),
    );

    // Collar.
    final collar = RRect.fromLTRBR(
      -18,
      length - 1,
      18,
      length + 12,
      const Radius.circular(4),
    );
    canvas.drawRRect(
      collar,
      Paint()
        ..shader = LinearGradient(
          colors: [deep, light, color, deep],
          stops: const [0, 0.3, 0.65, 1],
        ).createShader(collar.outerRect),
    );

    _paintLabels(canvas);
    _paintSparks(canvas);
  }

  void _paintLabels(Canvas canvas) {
    if (labelOpacity <= 0) return;
    final count = profile.depths.length;
    for (var i = 0; i < count; i++) {
      final depth = profile.depths[i];
      if (depth <= 0 || labels[i].isEmpty) continue;
      final alpha = labelOpacity * (depth / 3.5).clamp(0.0, 1.0);
      final y = SlingshotKeyProfile.notchOffset(i, count);
      canvas.drawLine(
        Offset(SlingshotKeyProfile.bladeHalf - depth + 2, y),
        Offset(27, y),
        Paint()
          ..strokeWidth = 0.8
          ..color = labelColor.withValues(alpha: 0.45 * alpha),
      );
      final painter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: (labelStyle ?? const TextStyle()).copyWith(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: labelColor.withValues(alpha: alpha),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset(30, y - painter.height / 2));
      painter.dispose();
    }
  }

  void _paintSparks(Canvas canvas) {
    final count = profile.depths.length;
    for (var i = 0; i < count; i++) {
      final t = sparks[i];
      if (t <= 0 || t >= 1) continue;
      final origin = Offset(
        SlingshotKeyProfile.bladeHalf - 2,
        SlingshotKeyProfile.notchOffset(i, count),
      );
      paintSlingshotGlow(
        canvas,
        origin,
        15 * (1 - 0.4 * t),
        const Color(0xFFFF9A3D).withValues(alpha: 0.85 * (1 - t) * (1 - t)),
      );
      final random = math.Random(i * 31 + 7);
      for (var s = 0; s < 14; s++) {
        final heading = -0.9 + random.nextDouble() * 1.9;
        final speed = 26 + random.nextDouble() * 38;
        final tilt = random.nextDouble() * math.pi;
        final travel = Curves.easeOut.transform(t) * speed;
        final at =
            origin +
            Offset(
              math.cos(heading) * travel,
              math.sin(heading) * travel + 34 * t * t,
            );
        final direction = Offset.fromDirection(heading + tilt * t, 1.9);
        canvas.drawLine(
          at - direction,
          at + direction,
          Paint()
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 1.3
            ..color = (s.isEven ? color : slingshotTint(color, 0.4)).withValues(
              alpha: 1 - t,
            ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(SlingshotKeyPainter oldDelegate) => true;
}

/// Paints the padlock with its cutaway: shackle, status lights and the spring
/// loaded pins that ride over the key.
class SlingshotLockPainter extends CustomPainter {
  /// Geometry of the stage.
  final SlingshotRig rig;

  /// Color of the body.
  final Color color;

  /// Brightness of each status light, 0..1.
  final List<double> lights;

  /// Position of the key tip.
  final double keyTipY;

  /// Cut state of the key.
  final SlingshotKeyProfile profile;

  /// How far the shackle has sprung open, 0..1.
  final double openT;

  /// Blends the pins to [pinColor] and lines them up on, or knocks them off,
  /// the shear line, 0..1.
  final double verdictT;

  /// Whether the verdict was a match.
  final bool matched;

  /// Color of the pins once judged.
  final Color pinColor;

  /// Position within the waiting loop in turns, or null while not waiting.
  final double? jiggle;

  /// Creates a [SlingshotLockPainter].
  const SlingshotLockPainter({
    required this.rig,
    required this.color,
    required this.lights,
    required this.keyTipY,
    required this.profile,
    required this.pinColor,
    this.openT = 0,
    this.verdictT = 0,
    this.matched = false,
    this.jiggle,
  });

  static const _body = Rect.fromLTRB(-55, 52, 55, 160);
  static const _shearX = 24.0;
  static const _springEnd = 44.0;
  static const _gold = Color(0xFFF2BC45);

  @override
  void paint(Canvas canvas, Size size) {
    rig.enter(canvas, size);
    final lit = lights.isEmpty
        ? 0.0
        : lights.reduce((a, b) => a + b) / lights.length;

    paintSlingshotGlow(
      canvas,
      _body.center,
      100,
      color.withValues(alpha: 0.12 + 0.22 * lit),
    );

    _paintShackle(canvas);
    _paintBody(canvas);
    _paintPins(canvas);
  }

  void _paintShackle(Canvas canvas) {
    final lift = 13 * openT;
    final path = Path()
      ..moveTo(-32, 78)
      ..lineTo(-32, 40 - lift)
      ..arcToPoint(Offset(32, 40 - lift), radius: const Radius.circular(32))
      ..lineTo(32, 58 - lift);
    const bounds = Rect.fromLTRB(-39, 0, 39, 60);

    void stroke(double width, List<Color> colors) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..shader = LinearGradient(colors: colors).createShader(bounds),
      );
    }

    stroke(13.5, const [
      Color(0xFF85859C),
      Color(0xFFB4B4C6),
      Color(0xFF85859C),
    ]);
    stroke(10, const [Color(0xFFB9B9CA), Color(0xFFE2E2EC), Color(0xFFB0B0C4)]);
    stroke(3.5, const [
      Color(0xFFF4F4FA),
      Color(0xFFFFFFFF),
      Color(0xFFE6E6F0),
    ]);
  }

  void _paintBody(Canvas canvas) {
    final body = RRect.fromRectAndRadius(_body, const Radius.circular(20));
    canvas.drawRRect(
      body.shift(const Offset(0, 6)),
      Paint()
        ..color = color.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            slingshotTint(color, 0.32),
            color,
            slingshotShade(color, 0.32),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(_body),
    );
    canvas.drawRRect(
      body.deflate(0.8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = slingshotTint(color, 0.45).withValues(alpha: 0.6),
    );

    // Cutaway, open at the bottom so the key can slide in.
    final window = Path()
      ..addRRect(RRect.fromLTRBR(-18, 65, 47, 152, const Radius.circular(8)))
      ..addRect(const Rect.fromLTRB(-14, 140, 14, 160));
    canvas.drawPath(window, Paint()..color = const Color(0xFF0B0A18));

    final count = lights.length;
    for (var i = 0; i < count; i++) {
      final center = Offset(-36.5, _rowY(i));
      final glow = lights[i];
      if (glow > 0) {
        paintSlingshotGlow(
          canvas,
          center,
          8,
          Colors.white.withValues(alpha: 0.5 * glow),
        );
      }
      canvas.drawCircle(
        center,
        3.1,
        Paint()
          ..color = Color.lerp(
            slingshotShade(color, 0.45),
            Colors.white,
            glow,
          )!,
      );
    }
  }

  double _rowY(int i) =>
      rig.targetY + SlingshotKeyProfile.notchOffset(i, lights.length);

  void _paintPins(Canvas canvas) {
    final count = lights.length;
    final size = math.min(1.0, SlingshotKeyProfile.pitch(count) / 14);
    final half = 3.8 * size;

    for (var y = 68.0; y < 150; y += 5) {
      canvas.drawLine(
        Offset(_shearX, y),
        Offset(_shearX, y + 2.4),
        Paint()
          ..strokeWidth = 0.8
          ..color = Colors.white.withValues(alpha: 0.28),
      );
    }

    for (var i = 0; i < count; i++) {
      final y = _rowY(i);
      // Resting pins sit at uneven depths, like a real cylinder.
      final restTip = const [-3.0, 1.0, -2.0, 2.0, -1.0, 0.5][i % 6];
      final restLength = const [15.0, 18.0, 14.0, 17.0, 16.0, 15.0][i % 6];

      final edge = profile.edgeAt(y - keyTipY);
      var tip = math.max(restTip, edge);
      if (jiggle != null) {
        tip +=
            1.6 *
            (0.5 + 0.5 * math.sin((jiggle! * 2 + i * 0.23) * 2 * math.pi));
      }

      // Which pins jam is purely decorative: the widget is told that the code
      // was wrong, never which digit.
      final jams = !matched && i >= count ~/ 2;
      final aligned = _shearX - tip;
      final judged = jams ? aligned + (i.isEven ? 6.0 : -5.0) : aligned;
      final length = lerpDouble(restLength, judged, verdictT)!;
      final fill = matched || jams
          ? Color.lerp(_gold, pinColor, verdictT)!
          : _gold;

      final joint = tip + length;
      final pin = Path()
        ..moveTo(tip, y)
        ..lineTo(tip + 4, y - half)
        ..lineTo(joint, y - half)
        ..lineTo(joint, y + half)
        ..lineTo(tip + 4, y + half)
        ..close();
      final rect = Rect.fromLTRB(tip, y - half, joint, y + half);
      canvas.drawPath(
        pin,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              slingshotTint(fill, 0.45),
              fill,
              slingshotShade(fill, 0.25),
            ],
          ).createShader(rect),
      );

      final driverEnd = math.min(joint + 6.5, _springEnd - 3);
      canvas.drawRRect(
        RRect.fromLTRBR(
          joint + 0.6,
          y - half,
          driverEnd,
          y + half,
          const Radius.circular(1),
        ),
        Paint()..color = const Color(0xFFD9D9E6),
      );

      const coils = 7;
      final spring = Path()..moveTo(driverEnd, y);
      for (var c = 1; c <= coils * 2; c++) {
        spring.lineTo(
          lerpDouble(driverEnd, _springEnd, c / (coils * 2))!,
          y + (c.isOdd ? -half * 0.7 : half * 0.7),
        );
      }
      canvas.drawPath(
        spring,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..color = Colors.white.withValues(alpha: 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(SlingshotLockPainter oldDelegate) => true;
}
