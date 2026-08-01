import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'nexus_glow_painter.dart';

/// A single node of the nexus style.
///
/// The node is a quiet dark rounded rectangle until it becomes the active one:
/// its border then takes the accent color, a halo builds underneath it and a
/// caret breathes in the middle. Digits drop in from above and settle with a
/// short overshoot, and while the code is being checked a pair of arcs chases
/// itself around the outline.
class NexusOtpBox extends StatefulWidget {
  /// The character shown inside the node, or an empty string.
  final String char;

  /// Whether this node is the one currently receiving input.
  final bool isActive;

  /// Width of the node.
  final double width;

  /// Height of the node.
  final double height;

  /// Corner radius of the node.
  final double borderRadius;

  /// Fill color of the node.
  final Color backgroundColor;

  /// Color of the resting hairline border.
  final Color borderColor;

  /// Color of the glow, the lit border and the caret.
  final Color accentColor;

  /// Style of the digit. Defaults to a style scaled to [height].
  final TextStyle? textStyle;

  /// While true a pair of arcs runs around the outline.
  final bool isVerifying;

  /// Whether the caret is drawn in the active node.
  final bool showCaret;

  /// Creates a [NexusOtpBox].
  const NexusOtpBox({
    super.key,
    required this.char,
    required this.isActive,
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.backgroundColor,
    required this.borderColor,
    required this.accentColor,
    this.textStyle,
    this.isVerifying = false,
    this.showCaret = true,
  });

  @override
  State<NexusOtpBox> createState() => _NexusOtpBoxState();
}

class _NexusOtpBoxState extends State<NexusOtpBox>
    with TickerProviderStateMixin {
  /// The digit dropping into the node, reversed when it is deleted.
  late AnimationController _enter;

  /// Fade of the accent glow as the node becomes (or stops being) active.
  late AnimationController _active;

  /// Caret breathing, also used to time the arcs.
  late AnimationController _pulse;

  /// The arcs lapping the outline while the code is checked.
  late AnimationController _arcs;

  @override
  void initState() {
    super.initState();

    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      reverseDuration: const Duration(milliseconds: 180),
      value: widget.char.isEmpty ? 0.0 : 1.0,
    );

    _active = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: widget.isActive ? 1.0 : 0.0,
    );

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();

    _arcs = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    if (widget.isVerifying) _arcs.repeat();
  }

  @override
  void didUpdateWidget(covariant NexusOtpBox oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.char.isNotEmpty && oldWidget.char.isEmpty) {
      _enter.forward(from: 0.0);
    } else if (widget.char.isEmpty && oldWidget.char.isNotEmpty) {
      _enter.reverse();
    }

    if (widget.isActive != oldWidget.isActive) {
      widget.isActive ? _active.forward() : _active.reverse();
    }

    if (widget.isVerifying && !oldWidget.isVerifying) {
      _arcs.repeat();
    } else if (!widget.isVerifying && oldWidget.isVerifying) {
      _arcs.stop();
      _arcs.value = 0.0;
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _active.dispose();
    _pulse.dispose();
    _arcs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLightBg = widget.backgroundColor.computeLuminance() > 0.5;
    final baseStyle = widget.textStyle ??
        TextStyle(
          fontSize: widget.height * 0.42,
          fontWeight: FontWeight.w600,
          color: isLightBg ? const Color(0xFF0F172A) : const Color(0xFFF5F5F7),
        );

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedBuilder(
        animation: Listenable.merge([_enter, _active, _pulse, _arcs]),
        builder: (context, _) {
          final entered =
              Curves.easeOutBack.transform(_enter.value.clamp(0.0, 1.0));
          final glow = _active.value;

          return CustomPaint(
            painter: NexusNodePainter(
              borderRadius: widget.borderRadius,
              fillColor: widget.backgroundColor,
              borderColor: widget.borderColor,
              accentColor: widget.accentColor,
              glow: glow,
              arcPosition: widget.isVerifying ? _arcs.value : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              child: Center(
                child: widget.char.isEmpty && _enter.isDismissed
                    ? _buildCaret(baseStyle)
                    : Transform.translate(
                        // The digit drops in from above the node.
                        offset: Offset(0, -widget.height * 0.3 * (1 - entered)),
                        child: Opacity(
                          opacity: _enter.value.clamp(0.0, 1.0),
                          child: Text(widget.char, style: baseStyle),
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCaret(TextStyle baseStyle) {
    if (!widget.showCaret || widget.isVerifying) {
      return const SizedBox.shrink();
    }

    final breath =
        (0.25 + 0.75 * (0.5 + 0.5 * math.sin(2 * math.pi * _pulse.value)))
            .clamp(0.0, 1.0);

    return Opacity(
      opacity: breath * _active.value,
      child: Container(
        width: 2,
        height: widget.height * 0.34,
        decoration: BoxDecoration(
          color: baseStyle.color,
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }
}
