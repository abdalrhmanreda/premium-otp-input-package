import 'package:flutter/material.dart';
import 'sigil_glow_painter.dart';

/// A single slot of the sigil style.
///
/// The slot itself is deliberately quiet — a dark rounded rectangle with a
/// hairline border. It owns no highlight of its own: the focus ring is a
/// separate widget that glides across the whole row. All a slot does is catch
/// its digit, which rises into place while a spark strikes along the bottom
/// edge.
class SigilOtpSlot extends StatefulWidget {
  /// The character shown inside the slot, or an empty string.
  final String char;

  /// Width of the slot.
  final double width;

  /// Height of the slot.
  final double height;

  /// Corner radius of the slot.
  final double borderRadius;

  /// Fill color of the slot.
  final Color backgroundColor;

  /// Color of the hairline border.
  final Color borderColor;

  /// Color of the spark that strikes when the digit lands.
  final Color accentColor;

  /// Style of the digit. Defaults to a style scaled to [height].
  final TextStyle? textStyle;

  /// Whether this slot is the one the ring currently sits on.
  final bool isActive;

  /// Creates a [SigilOtpSlot].
  const SigilOtpSlot({
    super.key,
    required this.char,
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.backgroundColor,
    required this.borderColor,
    required this.accentColor,
    this.textStyle,
    this.isActive = false,
  });

  @override
  State<SigilOtpSlot> createState() => _SigilOtpSlotState();
}

class _SigilOtpSlotState extends State<SigilOtpSlot>
    with TickerProviderStateMixin {
  /// The digit rising into the slot, reversed when it is deleted.
  late AnimationController _enter;

  /// The spark striking the bottom edge as the digit lands.
  late AnimationController _spark;

  @override
  void initState() {
    super.initState();

    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      reverseDuration: const Duration(milliseconds: 180),
      value: widget.char.isEmpty ? 0.0 : 1.0,
    );

    _spark = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void didUpdateWidget(covariant SigilOtpSlot oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.char.isNotEmpty && oldWidget.char.isEmpty) {
      _enter.forward(from: 0.0);
      _spark.forward(from: 0.0);
    } else if (widget.char.isEmpty && oldWidget.char.isNotEmpty) {
      _enter.reverse();
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _spark.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLightBg = widget.backgroundColor.computeLuminance() > 0.5;
    final baseStyle = widget.textStyle ??
        TextStyle(
          fontSize: widget.height * 0.42,
          fontWeight: FontWeight.w600,
          color: isLightBg ? const Color(0xFF0F172A) : const Color(0xFFE7E7F2),
        );

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedBuilder(
        animation: Listenable.merge([_enter, _spark]),
        builder: (context, _) {
          final t = Curves.easeOutCubic.transform(_enter.value.clamp(0.0, 1.0));

          return CustomPaint(
            painter: SigilSlotPainter(
              borderRadius: widget.borderRadius,
              // The slot the ring sits on is tinted just enough to read as
              // "next", even before the ring finishes gliding over.
              backgroundColor: widget.isActive
                  ? Color.lerp(
                      widget.backgroundColor, widget.accentColor, 0.08)!
                  : widget.backgroundColor,
              borderColor: widget.borderColor,
            ),
            foregroundPainter: SigilSparkPainter(
              progress: _spark.value,
              color: widget.accentColor,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              child: Center(
                child: widget.char.isEmpty && _enter.isDismissed
                    ? const SizedBox.shrink()
                    : Transform.translate(
                        // The digit is thrown up into the slot from below.
                        offset: Offset(0, widget.height * 0.34 * (1 - t)),
                        child: Opacity(
                          opacity: t.clamp(0.0, 1.0),
                          child: Text(
                            widget.char.isEmpty ? '' : widget.char,
                            style: baseStyle,
                          ),
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}
