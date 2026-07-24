import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A single OTP box that features premium entry animations:
/// - Focus scale & glow.
/// - Digit drops from different directions, rotates, bounces, and fades in.
class MotionOtpBox extends StatefulWidget {
  final String char;
  final bool isFocused;
  final int index;
  final double width;
  final double height;
  final double borderRadius;
  final Color activeBorderColor;
  final Color inactiveBorderColor;
  final Color boxBackgroundColor;
  final TextStyle? textStyle;

  const MotionOtpBox({
    super.key,
    required this.char,
    required this.isFocused,
    required this.index,
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.activeBorderColor,
    required this.inactiveBorderColor,
    required this.boxBackgroundColor,
    this.textStyle,
  });

  @override
  State<MotionOtpBox> createState() => _MotionOtpBoxState();
}

class _MotionOtpBoxState extends State<MotionOtpBox> with TickerProviderStateMixin {
  late AnimationController _focusController;
  late Animation<double> _focusScale;

  late AnimationController _digitController;
  late Animation<double> _digitOpacity;
  late Animation<double> _digitScale;
  late Animation<Offset> _digitSlide;
  late Animation<double> _digitRotation;

  @override
  void initState() {
    super.initState();

    // 1. Focus Animation: 150–200 ms
    _focusController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );

    _focusScale = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _focusController, curve: Curves.easeOutBack),
    );

    if (widget.isFocused) {
      _focusController.value = 1.0;
    }

    // 2. Digit Animation: 250–350 ms
    _digitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _digitOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _digitController, curve: Curves.easeOut),
    );

    _digitScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.5, end: 1.15).chain(CurveTween(curve: Curves.easeOut)),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.15, end: 1.0).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 40,
      ),
    ]).animate(_digitController);

    // Generate pseudo-random entry directions based on index so it feels staggered and varied
    final random = math.Random(widget.index * 100);
    // Range -0.5 to 0.5 for X, Range -1.0 to -0.2 for Y (falling from above)
    final double startX = (random.nextDouble() - 0.5);
    final double startY = -0.5 - random.nextDouble() * 0.5;

    _digitSlide = Tween<Offset>(begin: Offset(startX, startY), end: Offset.zero).animate(
      CurvedAnimation(parent: _digitController, curve: Curves.easeOutBack),
    );

    // Rotation: -0.1 to 0.1 radians
    final double startRotation = (random.nextDouble() - 0.5) * 0.2;
    _digitRotation = Tween<double>(begin: startRotation, end: 0.0).animate(
      CurvedAnimation(parent: _digitController, curve: Curves.easeOutBack),
    );

    if (widget.char.isNotEmpty) {
      _digitController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant MotionOtpBox oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isFocused && !oldWidget.isFocused) {
      _focusController.forward();
    } else if (!widget.isFocused && oldWidget.isFocused) {
      _focusController.reverse();
    }

    if (widget.char.isNotEmpty && oldWidget.char.isEmpty) {
      _digitController.forward(from: 0.0);
    } else if (widget.char.isEmpty && oldWidget.char.isNotEmpty) {
      _digitController.reset();
    }
  }

  @override
  void dispose() {
    _focusController.dispose();
    _digitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_focusController, _digitController]),
      builder: (context, child) {
        final borderColor = Color.lerp(
          widget.inactiveBorderColor,
          widget.activeBorderColor,
          _focusController.value,
        )!;

        // Subtle shadow when focused
        final glowColor = widget.activeBorderColor.withValues(alpha: 0.3 * _focusController.value);

        return Transform.scale(
          scale: _focusScale.value,
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: widget.boxBackgroundColor,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(
                color: borderColor,
                width: 1.5 + (0.5 * _focusController.value),
              ),
              boxShadow: [
                if (_focusController.value > 0)
                  BoxShadow(
                    color: glowColor,
                    blurRadius: 8 * _focusController.value,
                    spreadRadius: 2 * _focusController.value,
                  ),
              ],
            ),
            alignment: Alignment.center,
            child: widget.char.isNotEmpty
                ? Transform.translate(
                    offset: Offset(
                      _digitSlide.value.dx * widget.width,
                      _digitSlide.value.dy * widget.height,
                    ),
                    child: Transform.rotate(
                      angle: _digitRotation.value,
                      child: Transform.scale(
                        scale: _digitScale.value,
                        child: Opacity(
                          opacity: _digitOpacity.value,
                          child: Text(
                            widget.char,
                            style: widget.textStyle ??
                                TextStyle(
                                  fontSize: widget.height * 0.4,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                          ),
                        ),
                      ),
                    ),
                  )
                : null,
          ),
        );
      },
    );
  }
}
