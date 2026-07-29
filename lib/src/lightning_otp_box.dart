import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'lightning_glow_painter.dart';

/// A single OTP box for the lightning style.
///
/// The box rests as a plain rounded rectangle. As soon as a digit lands in it
/// the outline ignites and keeps burning with an electric glow, and while the
/// code is being verified a bright spark runs around the outline.
class LightningOtpBox extends StatefulWidget {
  /// The character shown inside the box, or an empty string.
  final String char;

  /// Whether this box is the one currently receiving input.
  final bool isFocused;

  /// Position of the box inside the row, used to desynchronize the flicker.
  final int index;

  /// Width of the box.
  final double width;

  /// Height of the box.
  final double height;

  /// Corner radius of the box.
  final double borderRadius;

  /// Color of the electric discharge.
  final Color glowColor;

  /// Border color while the box is empty and unfocused.
  final Color idleBorderColor;

  /// Border color while the box is focused.
  final Color focusedBorderColor;

  /// Fill color of the box.
  final Color boxBackgroundColor;

  /// Style of the digit. Defaults to a bold style scaled to [height].
  final TextStyle? textStyle;

  /// While true a spark runs around the outline (verification in progress).
  final bool isVerifying;

  /// Whether a blinking caret is drawn in the focused empty box.
  final bool showCaret;

  /// Creates a [LightningOtpBox].
  const LightningOtpBox({
    super.key,
    required this.char,
    required this.isFocused,
    required this.index,
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.glowColor,
    required this.idleBorderColor,
    required this.focusedBorderColor,
    required this.boxBackgroundColor,
    this.textStyle,
    this.isVerifying = false,
    this.showCaret = true,
  });

  @override
  State<LightningOtpBox> createState() => _LightningOtpBoxState();
}

class _LightningOtpBoxState extends State<LightningOtpBox>
    with TickerProviderStateMixin {
  /// Charge up when a digit arrives, discharge when it is deleted.
  late AnimationController _ignite;

  /// Smooth transition of the focus border.
  late AnimationController _focus;

  /// Free running edge crawl, slightly different per box.
  late AnimationController _flicker;

  /// Spark travelling around the outline while verifying.
  late AnimationController _spark;

  late Animation<double> _pop;

  @override
  void initState() {
    super.initState();

    _ignite = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      reverseDuration: const Duration(milliseconds: 260),
    );

    _pop = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.08)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.08, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 60,
      ),
    ]).animate(_ignite);

    _focus = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: widget.isFocused ? 1.0 : 0.0,
    );

    _flicker = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1400 + (widget.index % 4) * 130),
    )..repeat();

    _spark = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );

    if (widget.char.isNotEmpty) _ignite.value = 1.0;
    if (widget.isVerifying) _spark.repeat();
  }

  @override
  void didUpdateWidget(covariant LightningOtpBox oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.char.isNotEmpty && oldWidget.char.isEmpty) {
      _ignite.forward(from: 0.0);
    } else if (widget.char.isEmpty && oldWidget.char.isNotEmpty) {
      _ignite.reverse();
    }

    if (widget.isFocused != oldWidget.isFocused) {
      widget.isFocused ? _focus.forward() : _focus.reverse();
    }

    if (widget.isVerifying && !oldWidget.isVerifying) {
      _spark.repeat();
    } else if (!widget.isVerifying && oldWidget.isVerifying) {
      _spark.stop();
      _spark.value = 0.0;
    }
  }

  @override
  void dispose() {
    _ignite.dispose();
    _focus.dispose();
    _flicker.dispose();
    _spark.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_ignite, _focus, _flicker, _spark]),
      builder: (context, _) {
        // A focused empty box only hints at the discharge; a filled one burns.
        final energy = math.max(_ignite.value, _focus.value * 0.18);
        final baseStyle = widget.textStyle ??
            TextStyle(
              fontSize: widget.height * 0.42,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF111827),
            );

        return Transform.scale(
          scale: _pop.value,
          child: SizedBox(
            width: widget.width,
            height: widget.height,
            child: CustomPaint(
              painter: LightningBorderPainter(
                borderRadius: widget.borderRadius,
                energy: energy,
                flicker: _flicker.value,
                glowColor: widget.glowColor,
                baseBorderColor: Color.lerp(
                  widget.idleBorderColor,
                  widget.focusedBorderColor,
                  _focus.value,
                )!,
                fillColor: widget.boxBackgroundColor,
                baseBorderWidth: 1.5 + 0.5 * _focus.value,
                sparkPosition: widget.isVerifying ? _spark.value : null,
              ),
              child: Center(
                child: widget.char.isNotEmpty
                    ? Opacity(
                        opacity: _ignite.value.clamp(0.0, 1.0),
                        child: Text(
                          widget.char,
                          style: baseStyle.copyWith(
                            shadows: [
                              Shadow(
                                color: widget.glowColor
                                    .withValues(alpha: 0.5 * _ignite.value),
                                blurRadius: 14,
                              ),
                            ],
                          ),
                        ),
                      )
                    : _buildCaret(baseStyle),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCaret(TextStyle baseStyle) {
    if (!widget.isFocused || !widget.showCaret) {
      return const SizedBox.shrink();
    }

    // Square wave off the flicker phase, so the caret blinks without needing
    // yet another controller.
    final visible = math.sin(2 * math.pi * _flicker.value) > 0;
    return Opacity(
      opacity: visible ? _focus.value : 0.0,
      child: Container(
        width: 2,
        height: widget.height * 0.42,
        decoration: BoxDecoration(
          color: baseStyle.color ?? const Color(0xFF111827),
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }
}

/// The electric bridge drawn in the gap between two charged boxes.
class LightningOtpLink extends StatefulWidget {
  /// Width of the gap between the two boxes.
  final double width;

  /// Height of the boxes the bolt connects.
  final double height;

  /// Whether the bolt is currently lit.
  final bool isActive;

  /// Color of the discharge.
  final Color glowColor;

  /// Creates a [LightningOtpLink].
  const LightningOtpLink({
    super.key,
    required this.width,
    required this.height,
    required this.isActive,
    required this.glowColor,
  });

  @override
  State<LightningOtpLink> createState() => _LightningOtpLinkState();
}

class _LightningOtpLinkState extends State<LightningOtpLink>
    with TickerProviderStateMixin {
  late AnimationController _flicker;
  late AnimationController _fade;

  @override
  void initState() {
    super.initState();
    _flicker = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
    _fade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      value: widget.isActive ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant LightningOtpLink oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      widget.isActive ? _fade.forward() : _fade.reverse();
    }
  }

  @override
  void dispose() {
    _flicker.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_flicker, _fade]),
      builder: (context, _) {
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: CustomPaint(
            painter: LightningLinkPainter(
              energy: _fade.value,
              flicker: _flicker.value,
              glowColor: widget.glowColor,
            ),
          ),
        );
      },
    );
  }
}
