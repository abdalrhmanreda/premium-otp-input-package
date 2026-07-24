import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'motion_otp_box.dart';

/// A premium OTP input widget that coordinates focus and the text entry
/// across multiple [MotionOtpBox] widgets.
///
/// The widget implements the full "Instagram style" motion states:
///
/// * [showLoadingAnimation] (verifying) — the boxes scatter out of the row,
///   gather into a circle formation around the center and keep orbiting
///   (each box also spins on itself) for as long as verification runs.
///   The digits stay visible while orbiting. If loading ends without
///   success, the boxes fly back into the row.
/// * [showSuccessAnimation] — the orbit collapses: the boxes merge into a
///   single center box, a ring in [successColor] draws around it with a
///   check mark, and the ring keeps softly pulsing.
class MotionOtpInput extends StatefulWidget {
  final int length;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final double boxHeight;
  final double spacing;
  final double borderRadius;
  final Color activeBorderColor;
  final Color inactiveBorderColor;
  final Color boxBackgroundColor;
  final TextStyle? textStyle;

  /// While true the boxes orbit in a circle formation (loading state).
  final bool showLoadingAnimation;

  /// Triggers the success finale when switched to true.
  final bool showSuccessAnimation;

  /// Color used for the final ring, center box border and check icon.
  final Color successColor;

  /// Called once the success finale finishes playing.
  final VoidCallback? onSuccessAnimationCompleted;

  const MotionOtpInput({
    super.key,
    this.length = 4,
    this.onChanged,
    this.onCompleted,
    this.controller,
    this.focusNode,
    this.boxHeight = 64.0,
    this.spacing = 12.0,
    this.borderRadius = 16.0,
    this.activeBorderColor = const Color(0xFF4F6EF7),
    this.inactiveBorderColor = const Color(0xFFE5E7EB),
    this.boxBackgroundColor = const Color(0x0D000000),
    this.textStyle,
    this.showLoadingAnimation = false,
    this.showSuccessAnimation = false,
    this.successColor = const Color(0xFF22C55E),
    this.onSuccessAnimationCompleted,
  });

  @override
  State<MotionOtpInput> createState() => _MotionOtpInputState();
}

class _MotionOtpInputState extends State<MotionOtpInput> with TickerProviderStateMixin {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _isFocused = false;

  /// Scatter out of the row, then gather into the circle formation.
  late AnimationController _intro;

  /// Continuous spin of the circle formation while verifying.
  late AnimationController _orbit;

  /// Collapse into the center box, draw the ring, show the check.
  late AnimationController _finale;

  /// Soft breathing of the ring after the finale.
  late AnimationController _pulse;

  /// Set when success arrives before the intro finished, so the finale
  /// starts as soon as the formation is in place.
  bool _pendingFinale = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focusNode = widget.focusNode ?? FocusNode();

    _focusNode.addListener(_onFocusChange);
    _controller.addListener(_onTextChange);

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
      reverseDuration: const Duration(milliseconds: 600),
    )..addStatusListener(_onIntroStatus);

    _orbit = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _finale = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..addStatusListener(_onFinaleStatus);

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    if (widget.showSuccessAnimation) {
      _intro.value = 1.0;
      _finale.value = 1.0;
      _pulse.repeat(reverse: true);
    } else if (widget.showLoadingAnimation) {
      _intro.value = 1.0;
      _orbit.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant MotionOtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);

    final loadingStarted = widget.showLoadingAnimation && !oldWidget.showLoadingAnimation;
    final loadingStopped = !widget.showLoadingAnimation && oldWidget.showLoadingAnimation;
    final successStarted = widget.showSuccessAnimation && !oldWidget.showSuccessAnimation;
    final successStopped = !widget.showSuccessAnimation && oldWidget.showSuccessAnimation;

    if (successStarted) {
      _focusNode.unfocus();
      if (_intro.status == AnimationStatus.completed) {
        _startFinale();
      } else {
        // Success without (or mid) loading: form the circle first, the
        // finale starts from _onIntroStatus once the formation is in place.
        _pendingFinale = true;
        _intro.forward();
        if (!_orbit.isAnimating) _orbit.repeat();
      }
    } else if (loadingStarted) {
      _focusNode.unfocus();
      _intro.forward(from: 0.0);
      _orbit.repeat();
    } else if (loadingStopped && !widget.showSuccessAnimation) {
      // Verification failed/cancelled: freeze the orbit where it is and
      // fly the boxes back into the row.
      _pendingFinale = false;
      _orbit.stop();
      _intro.reverse();
    }

    if (successStopped && !widget.showLoadingAnimation) {
      // Full reset (e.g. resend flow).
      _pendingFinale = false;
      _finale.reset();
      _intro.reset();
      _orbit.stop();
      _orbit.reset();
      _pulse.stop();
      _pulse.reset();
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _controller.removeListener(_onTextChange);
    _intro.dispose();
    _orbit.dispose();
    _finale.dispose();
    _pulse.dispose();

    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onIntroStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _pendingFinale) {
      _startFinale();
    } else if (status == AnimationStatus.dismissed) {
      // Back in the row: swap the celebration stack out for the live boxes.
      if (mounted) setState(() {});
    }
  }

  void _startFinale() {
    _pendingFinale = false;
    _orbit.stop();
    _finale.forward(from: 0.0);
  }

  void _onFinaleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _pulse.repeat(reverse: true);
      widget.onSuccessAnimationCompleted?.call();
    }
  }

  void _onFocusChange() {
    setState(() {
      _isFocused = _focusNode.hasFocus;
    });
  }

  void _onTextChange() {
    setState(() {});
  }

  /// Maps the timeline value [t] onto a 0..1 progress inside
  /// [start]..[end], shaped by [curve].
  double _phase(double t, double start, double end, [Curve curve = Curves.linear]) {
    final v = ((t - start) / (end - start)).clamp(0.0, 1.0);
    return curve.transform(v);
  }

  bool get _isCelebrating =>
      widget.showLoadingAnimation || widget.showSuccessAnimation || _intro.value > 0;

  @override
  Widget build(BuildContext context) {
    final currentText = _controller.text;
    final activeIndex = currentText.length.clamp(0, widget.length - 1);
    final isFull = currentText.length == widget.length;

    return GestureDetector(
      onTap: () {
        if (!_isCelebrating && !_focusNode.hasFocus) {
          _focusNode.requestFocus();
        }
      },
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Hidden TextField
          SizedBox(
            width: 0,
            height: 0,
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                keyboardType: TextInputType.number,
                maxLength: widget.length,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                showCursor: false,
                enableInteractiveSelection: false,
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                ),
                onChanged: (val) {
                  widget.onChanged?.call(val);
                  if (val.length == widget.length) {
                    // Trigger onCompleted immediately; the parent wrapper
                    // will handle the 250ms pause before showing success state.
                    widget.onCompleted?.call(val);
                    _focusNode.unfocus();
                  }
                },
              ),
            ),
          ),

          // Layout the OTP Boxes
          LayoutBuilder(
            builder: (context, constraints) {
              final totalWidth = constraints.maxWidth;
              final boxWidth = (totalWidth - (widget.length - 1) * widget.spacing) / widget.length;

              if (_isCelebrating) {
                return _buildCelebration(totalWidth, boxWidth, currentText);
              }

              final children = <Widget>[];
              for (int i = 0; i < widget.length; i++) {
                final char = i < currentText.length ? currentText[i] : '';
                // Focus only the active empty box, or none if it's completely full
                final isBoxFocused = _isFocused && (i == activeIndex) && !isFull;

                children.add(
                  MotionOtpBox(
                    key: ValueKey('motion_box_$i'),
                    char: char,
                    isFocused: isBoxFocused,
                    index: i,
                    width: boxWidth,
                    height: widget.boxHeight,
                    borderRadius: widget.borderRadius,
                    activeBorderColor: widget.activeBorderColor,
                    inactiveBorderColor: widget.inactiveBorderColor,
                    boxBackgroundColor: widget.boxBackgroundColor,
                    textStyle: widget.textStyle,
                  ),
                );

                if (i < widget.length - 1) {
                  children.add(SizedBox(width: widget.spacing));
                }
              }

              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: children,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCelebration(double totalWidth, double boxWidth, String text) {
    final n = widget.length;
    final centerX = totalWidth / 2;
    final centerY = widget.boxHeight / 2;

    return AnimatedBuilder(
      animation: Listenable.merge([_intro, _orbit, _finale, _pulse]),
      builder: (context, _) {
        final introT = _intro.value;
        final f = _finale.value;

        // Intro: bounce out of the row, then gather into the circle.
        final scatterT = _phase(introT, 0.0, 0.4, Curves.easeOutBack);
        final gatherT = _phase(introT, 0.35, 1.0, Curves.easeInOutCubic);

        // Finale: collapse, then reveal the verified center box + ring.
        final finaleSpin = _phase(f, 0.0, 0.45, Curves.easeOut) * (math.pi / 2);
        final collapseT = _phase(f, 0.0, 0.45, Curves.easeInCubic);
        final digitOpacity = 1.0 - _phase(f, 0.0, 0.3);
        final boxOpacity = 1.0 - _phase(f, 0.25, 0.5);
        final centerBoxT = _phase(f, 0.35, 0.65, Curves.easeOutBack);
        final ringT = _phase(f, 0.5, 0.95, Curves.easeOutCubic);
        final checkT = _phase(f, 0.6, 1.0, Curves.easeOutBack);
        final pulseScale = 1.0 + 0.05 * _pulse.value;

        // The orbit keeps its value when stopped, so the finale continues
        // seamlessly from wherever the spin was frozen.
        final orbitAngle = 2 * math.pi * _orbit.value + finaleSpin;

        final children = <Widget>[];

        // Expanding verified ring around the merged box.
        if (ringT > 0) {
          final ringSize = widget.boxHeight * 2.6;
          children.add(
            Positioned(
              left: centerX - ringSize / 2,
              top: centerY - ringSize / 2,
              child: Transform.scale(
                scale: (0.55 + 0.45 * ringT) * pulseScale,
                child: Opacity(
                  opacity: ringT,
                  child: Container(
                    width: ringSize,
                    height: ringSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: widget.successColor, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: widget.successColor.withValues(alpha: 0.18 * ringT),
                          blurRadius: 24,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        // The single box every OTP box collapses into.
        if (centerBoxT > 0) {
          children.add(
            Positioned(
              left: centerX - widget.boxHeight / 2,
              top: 0,
              child: Transform.scale(
                scale: centerBoxT,
                child: Container(
                  width: widget.boxHeight,
                  height: widget.boxHeight,
                  decoration: BoxDecoration(
                    color: widget.boxBackgroundColor,
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    border: Border.all(color: widget.successColor, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Opacity(
                    opacity: checkT.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: checkT,
                      child: Icon(
                        Icons.check_rounded,
                        color: widget.successColor,
                        size: widget.boxHeight * 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        // The travelling OTP boxes.
        if (boxOpacity > 0) {
          final radius = widget.boxHeight * 0.95 * (1.0 - collapseT);

          for (int i = 0; i < n; i++) {
            final char = i < text.length ? text[i] : '';
            final restX = i * (boxWidth + widget.spacing) + boxWidth / 2;

            // Phase 1: bounce out of the row, alternating up/down with a tilt.
            final scatterDy = (i.isEven ? -1 : 1) * widget.boxHeight * 0.35 * scatterT;
            final scatterDx = (i - (n - 1) / 2) * boxWidth * 0.08 * scatterT;
            final scatterRot = (i.isEven ? 1 : -1) * 0.14 * scatterT;

            // Phase 2+: circle formation that orbits while loading, and
            // collapses into the center during the finale.
            final baseAngle = -math.pi / 2 + (2 * math.pi * i / n);
            final angle = baseAngle + orbitAngle;
            final circleX = centerX + radius * math.cos(angle);
            final circleY = centerY + radius * math.sin(angle);

            final curX = _lerp(restX + scatterDx, circleX, gatherT);
            final curY = _lerp(centerY + scatterDy, circleY, gatherT);
            final selfRot = _lerp(scatterRot, orbitAngle, gatherT);
            final scale = (1.0 - 0.12 * gatherT) * (1.0 - 0.55 * collapseT);

            children.add(
              Positioned(
                left: restX - boxWidth / 2,
                top: 0,
                child: Transform.translate(
                  offset: Offset(curX - restX, curY - centerY),
                  child: Transform.rotate(
                    angle: selfRot,
                    child: Transform.scale(
                      scale: scale,
                      child: Opacity(
                        opacity: boxOpacity,
                        child: Container(
                          width: boxWidth,
                          height: widget.boxHeight,
                          decoration: BoxDecoration(
                            color: widget.boxBackgroundColor,
                            borderRadius: BorderRadius.circular(widget.borderRadius),
                            border: Border.all(
                              color: widget.inactiveBorderColor,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: char.isEmpty
                              ? null
                              : Opacity(
                                  opacity: digitOpacity,
                                  child: Text(
                                    char,
                                    style: widget.textStyle ??
                                        TextStyle(
                                          fontSize: widget.boxHeight * 0.4,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }
        }

        return SizedBox(
          width: totalWidth,
          height: widget.boxHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: children,
          ),
        );
      },
    );
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;
}
