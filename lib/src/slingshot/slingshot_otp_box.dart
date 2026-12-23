import 'dart:async';

import 'package:flutter/material.dart';

import 'slingshot_painters.dart';

/// A single digit slot of the slingshot row.
class SlingshotOtpSlot extends StatelessWidget {
  /// Digit shown in the slot, or an empty string.
  final String char;

  /// Width of the slot.
  final double width;

  /// Height of the slot.
  final double height;

  /// Corner radius of the slot.
  final double borderRadius;

  /// Fill color of the slot.
  final Color backgroundColor;

  /// Border color while focused.
  final Color activeBorderColor;

  /// Style of the digit.
  final TextStyle textStyle;

  /// Whether the slot takes the next digit.
  final bool isFocused;

  /// Verdict color blended in by [toneT].
  final Color tone;

  /// Strength of [tone], 0..1.
  final double toneT;

  /// Opacity of the digit.
  final double digitOpacity;

  /// Scale of the digit.
  final double digitScale;

  /// Vertical offset of the digit.
  final double digitDy;

  /// Creates a [SlingshotOtpSlot].
  const SlingshotOtpSlot({
    super.key,
    required this.char,
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.backgroundColor,
    required this.activeBorderColor,
    required this.textStyle,
    required this.tone,
    this.isFocused = false,
    this.toneT = 0,
    this.digitOpacity = 1,
    this.digitScale = 1,
    this.digitDy = 0,
  });

  @override
  Widget build(BuildContext context) {
    final onDark = backgroundColor.computeLuminance() < 0.4;
    final digitTone = onDark
        ? slingshotTint(tone, 0.45)
        : slingshotShade(tone, 0.35);

    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color.lerp(
          backgroundColor,
          Color.alphaBlend(tone.withValues(alpha: 0.12), backgroundColor),
          toneT,
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          width: 1.6,
          color: isFocused
              ? activeBorderColor
              : tone.withValues(alpha: 0.65 * toneT),
        ),
        boxShadow: [
          if (isFocused)
            BoxShadow(
              color: activeBorderColor.withValues(alpha: 0.28),
              blurRadius: 10,
            ),
        ],
      ),
      child: char.isEmpty
          ? (isFocused
                ? _SlingshotCaret(
                    color: activeBorderColor,
                    height: height * 0.4,
                  )
                : null)
          : Opacity(
              opacity: digitOpacity.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, digitDy),
                child: Transform.scale(
                  scale: digitScale,
                  child: Text(
                    char,
                    style: textStyle.copyWith(
                      color: Color.lerp(textStyle.color, digitTone, toneT),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// Blinks on a timer, like the framework's own caret, so a focused row does
/// not keep requesting frames.
class _SlingshotCaret extends StatefulWidget {
  final Color color;
  final double height;

  const _SlingshotCaret({required this.color, required this.height});

  @override
  State<_SlingshotCaret> createState() => _SlingshotCaretState();
}

class _SlingshotCaretState extends State<_SlingshotCaret> {
  late final Timer _timer;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 530), (_) {
      setState(() => _visible = !_visible);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1.8,
      height: widget.height,
      decoration: BoxDecoration(
        color: _visible ? widget.color : widget.color.withValues(alpha: 0),
        borderRadius: BorderRadius.circular(1),
      ),
    );
  }
}
