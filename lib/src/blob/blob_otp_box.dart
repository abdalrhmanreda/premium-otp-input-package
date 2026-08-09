import 'package:flutter/material.dart';

/// A single slot in the blob OTP input row.
///
/// While the blob travels the row it hands each slot a [consumeProgress] so the
/// digit shrinks away exactly as the mouth closes over it.
class BlobOtpSlot extends StatefulWidget {
  /// The digit shown, or an empty string.
  final String char;

  /// Slot width.
  final double width;

  /// Slot height.
  final double height;

  /// Corner radius of the slot.
  final double borderRadius;

  /// Fill color.
  final Color backgroundColor;

  /// Hairline border color when idle.
  final Color borderColor;

  /// Border color while the slot is focused.
  final Color activeBorderColor;

  /// Color of the glow cast while focused.
  final Color glowColor;

  /// Style of the digit.
  final TextStyle? textStyle;

  /// Whether the caret sits in this slot.
  final bool isFocused;

  /// 0 = untouched, 1 = fully eaten by the blob.
  final double consumeProgress;

  /// Creates a slot.
  const BlobOtpSlot({
    super.key,
    required this.char,
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.backgroundColor,
    required this.borderColor,
    required this.activeBorderColor,
    required this.glowColor,
    this.textStyle,
    this.isFocused = false,
    this.consumeProgress = 0,
  });

  @override
  State<BlobOtpSlot> createState() => _BlobOtpSlotState();
}

class _BlobOtpSlotState extends State<BlobOtpSlot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _caret;

  @override
  void initState() {
    super.initState();
    _caret = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
    if (widget.isFocused) _caret.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant BlobOtpSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isFocused && !_caret.isAnimating) {
      _caret.repeat(reverse: true);
    } else if (!widget.isFocused && _caret.isAnimating) {
      _caret.stop();
      _caret.value = 0;
    }
  }

  @override
  void dispose() {
    _caret.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = widget.textStyle ??
        TextStyle(
          fontSize: widget.height * 0.36,
          fontWeight: FontWeight.w600,
          color: const Color(0xFFF2F0EC),
        );

    final eaten = Curves.easeIn.transform(widget.consumeProgress.clamp(0.0, 1.0));
    final showCaret = widget.isFocused && widget.char.isEmpty;

    return Opacity(
      opacity: 1 - eaten,
      child: Transform.scale(
        scale: 1 - 0.34 * eaten,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: widget.width,
          height: widget.height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.backgroundColor,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(
              color: widget.isFocused ? widget.activeBorderColor : widget.borderColor,
              width: 1.5,
            ),
            boxShadow: widget.isFocused
                ? [
                    BoxShadow(
                      color: widget.glowColor,
                      blurRadius: 18,
                      spreadRadius: -2,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : const [],
          ),
          child: showCaret
              ? FadeTransition(
                  opacity: Tween<double>(begin: 1, end: 0).animate(
                    CurvedAnimation(parent: _caret, curve: Curves.easeInOut),
                  ),
                  child: Container(
                    width: 2,
                    height: widget.height * 0.36,
                    decoration: BoxDecoration(
                      color: baseStyle.color,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                )
              : AnimatedScale(
                  scale: widget.char.isNotEmpty ? 1 : 0.7,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutBack,
                  child: AnimatedOpacity(
                    opacity: widget.char.isNotEmpty ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Text(widget.char, style: baseStyle),
                  ),
                ),
        ),
      ),
    );
  }
}
