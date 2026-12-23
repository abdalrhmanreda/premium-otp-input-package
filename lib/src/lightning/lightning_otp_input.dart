import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../common/otp_digits_formatter.dart';
import '../common/otp_focus_keeper.dart';
import 'lightning_glow_painter.dart';
import 'lightning_otp_box.dart';

/// A premium OTP input where every digit ignites its box with an electric
/// discharge.
///
/// The widget coordinates focus and text entry across [LightningOtpBox]
/// widgets and implements the full lightning choreography:
///
/// * Typing — the box outline burns with [glowColor], and a bolt bridges
///   every pair of adjacent charged boxes.
/// * [showLoadingAnimation] (verifying) — a bright spark runs around each
///   outline while the code is being checked.
/// * [isError] — the discharge turns [errorColor] and the row shakes.
/// * [showSuccessAnimation] — the charge surges, the boxes fly together and
///   merge into a single [successColor] box with a check mark that keeps
///   softly pulsing.
class LightningOtpInput extends StatefulWidget {
  /// Number of digits in the code.
  final int length;

  /// Called on every change of the entered value.
  final ValueChanged<String>? onChanged;

  /// Called once the last digit is entered.
  final ValueChanged<String>? onCompleted;

  /// Optional external controller holding the entered value.
  final TextEditingController? controller;

  /// Optional external focus node.
  final FocusNode? focusNode;

  /// Whether digits wiped while the app was in the background are put back.
  ///
  /// Android autofill can empty the field during a trip to the messaging app.
  /// Set this to false if your app clears the code itself when backgrounded.
  final bool restoreOnResume;

  /// Height of a single box.
  final double boxHeight;

  /// Horizontal gap between two boxes.
  final double spacing;

  /// Corner radius of the boxes.
  final double borderRadius;

  /// Color of the electric discharge while typing.
  final Color glowColor;

  /// Border color of an empty, unfocused box.
  final Color idleBorderColor;

  /// Border color of the box currently receiving input.
  final Color focusedBorderColor;

  /// Fill color of the boxes.
  final Color boxBackgroundColor;

  /// Color of the discharge and of the check mark in the success finale.
  final Color successColor;

  /// Color of the discharge while [isError] is true.
  final Color errorColor;

  /// Style of the digits.
  final TextStyle? textStyle;

  /// While true a spark runs around each box (loading state).
  final bool showLoadingAnimation;

  /// Triggers the success finale when switched to true.
  final bool showSuccessAnimation;

  /// Turns the discharge red and shakes the row when switched to true.
  final bool isError;

  /// Whether the bolts bridging adjacent charged boxes are drawn.
  final bool showLinks;

  /// Called once the success finale finishes playing.
  final VoidCallback? onSuccessAnimationCompleted;

  /// Creates a [LightningOtpInput].
  const LightningOtpInput({
    super.key,
    this.length = 4,
    this.onChanged,
    this.onCompleted,
    this.controller,
    this.focusNode,
    this.restoreOnResume = true,
    this.boxHeight = 64.0,
    this.spacing = 12.0,
    this.borderRadius = 16.0,
    this.glowColor = const Color(0xFFF59E0B),
    this.idleBorderColor = const Color(0xFFE5E7EB),
    this.focusedBorderColor = const Color(0xFF111827),
    this.boxBackgroundColor = const Color(0xFFFFFFFF),
    this.successColor = const Color(0xFF22C55E),
    this.errorColor = const Color(0xFFEF4444),
    this.textStyle,
    this.showLoadingAnimation = false,
    this.showSuccessAnimation = false,
    this.isError = false,
    this.showLinks = true,
    this.onSuccessAnimationCompleted,
  });

  @override
  State<LightningOtpInput> createState() => _LightningOtpInputState();
}

class _LightningOtpInputState extends State<LightningOtpInput>
    with TickerProviderStateMixin {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  late OtpFocusKeeper _focusKeeper;
  bool _isFocused = false;

  late AnimationController _finale;
  late AnimationController _pulse;
  late AnimationController _flicker;
  late AnimationController _shake;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focusNode = widget.focusNode ?? FocusNode();

    _focusNode.addListener(_onFocusChange);
    _controller.addListener(_onTextChange);
    _focusKeeper = OtpFocusKeeper(
      focusNode: _focusNode,
      controller: _controller,
      restoreOnResume: () => widget.restoreOnResume,
    )
      ..attach();

    _finale = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..addStatusListener(_onFinaleStatus);

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _flicker = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    if (widget.showSuccessAnimation) {
      _finale.value = 1.0;
      _flicker.repeat();
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant LightningOtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.showSuccessAnimation && !oldWidget.showSuccessAnimation) {
      _focusNode.unfocus();
      _flicker.repeat();
      _finale.forward(from: 0.0);
    } else if (!widget.showSuccessAnimation && oldWidget.showSuccessAnimation) {
      _finale.reset();
      _pulse.stop();
      _pulse.reset();
      _flicker.stop();
      _flicker.reset();
    }

    if (widget.isError && !oldWidget.isError) {
      _shake.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _focusKeeper.detach();
    _focusNode.removeListener(_onFocusChange);
    _controller.removeListener(_onTextChange);
    _finale.dispose();
    _pulse.dispose();
    _flicker.dispose();
    _shake.dispose();

    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onFinaleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _pulse.repeat(reverse: true);
      widget.onSuccessAnimationCompleted?.call();
    }
  }

  void _onFocusChange() => setState(() => _isFocused = _focusNode.hasFocus);

  void _onTextChange() => setState(() {});

  double _phase(double t, double start, double end,
      [Curve curve = Curves.linear]) {
    final v = ((t - start) / (end - start)).clamp(0.0, 1.0);
    return curve.transform(v);
  }

  bool get _isCelebrating => widget.showSuccessAnimation || _finale.value > 0;

  Color get _activeGlow => widget.isError ? widget.errorColor : widget.glowColor;

  /// A code is being checked or has been accepted. Another one must not get in
  /// before the caller is done with it.
  bool get _isLocked =>
      widget.showLoadingAnimation || widget.showSuccessAnimation;

  @override
  Widget build(BuildContext context) {
    final currentText = _controller.text;
    final activeIndex = currentText.length.clamp(0, widget.length - 1);
    final isFull = currentText.length == widget.length;

    return GestureDetector(
      onTap: () {
        if (!_isLocked && !_isCelebrating) {
          _focusKeeper.openKeyboard();
        }
      },
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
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
                inputFormatters: const [OtpDigitsFormatter()],
                showCursor: false,
                enableInteractiveSelection: false,
                readOnly: _isLocked,
                enableSuggestions: false,
                autocorrect: false,
                enableIMEPersonalizedLearning: false,
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                ),
                onChanged: (val) {
                  widget.onChanged?.call(val);
                  if (val.length == widget.length && !_isLocked) {
                    widget.onCompleted?.call(val);
                    _focusNode.unfocus();
                  }
                },
              ),
            ),
          ),

          LayoutBuilder(
            builder: (context, constraints) {
              final totalWidth = constraints.maxWidth;
              final boxWidth =
                  (totalWidth - (widget.length - 1) * widget.spacing) /
                      widget.length;

              if (_isCelebrating) {
                return _buildFinale(totalWidth, boxWidth, currentText);
              }

              final children = <Widget>[];
              for (int i = 0; i < widget.length; i++) {
                final char = i < currentText.length ? currentText[i] : '';
                final isBoxFocused =
                    _isFocused && (i == activeIndex) && !isFull;

                children.add(
                  LightningOtpBox(
                    key: ValueKey('lightning_box_$i'),
                    char: char,
                    isFocused: isBoxFocused,
                    index: i,
                    width: boxWidth,
                    height: widget.boxHeight,
                    borderRadius: widget.borderRadius,
                    glowColor: _activeGlow,
                    idleBorderColor: widget.idleBorderColor,
                    focusedBorderColor: widget.focusedBorderColor,
                    boxBackgroundColor: widget.boxBackgroundColor,
                    textStyle: widget.textStyle,
                    isVerifying: widget.showLoadingAnimation,
                  ),
                );

                if (i < widget.length - 1) {
                  children.add(
                    widget.showLinks
                        ? LightningOtpLink(
                            key: ValueKey('lightning_link_$i'),
                            width: widget.spacing,
                            height: widget.boxHeight,
                            isActive: currentText.length > i + 1,
                            glowColor: _activeGlow,
                          )
                        : SizedBox(width: widget.spacing),
                  );
                }
              }

              return AnimatedBuilder(
                animation: _shake,
                builder: (context, child) {
                  final t = _shake.value;
                  final dx = t == 0.0 || t == 1.0
                      ? 0.0
                      : math.sin(t * 3 * 2 * math.pi) * (1 - t) * 8.0;
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: child,
                  );
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: children,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFinale(double totalWidth, double boxWidth, String text) {
    final n = widget.length;
    final centerX = totalWidth / 2;
    final coreSize = widget.boxHeight;

    return AnimatedBuilder(
      animation: Listenable.merge([_finale, _pulse, _flicker]),
      builder: (context, _) {
        final f = _finale.value;

        final surge = _phase(f, 0.0, 0.26, Curves.easeOut);
        final travel = _phase(f, 0.12, 0.55, Curves.easeInOutCubic);
        final fade = _phase(f, 0.34, 0.55);
        final coreT = _phase(f, 0.44, 0.72, Curves.easeOutBack);
        final checkT = _phase(f, 0.58, 1.0, Curves.easeOut);
        final pulse = 1.0 + 0.04 * _pulse.value;

        final glow = Color.lerp(
          _activeGlow,
          widget.successColor,
          _phase(f, 0.0, 0.4),
        )!;

        final children = <Widget>[];

        if (fade < 1.0) {
          for (int i = 0; i < n; i++) {
            final char = i < text.length ? text[i] : '';
            final restX = i * (boxWidth + widget.spacing) + boxWidth / 2;
            final curX = restX + (centerX - restX) * travel;
            final scale = (1.0 + 0.06 * surge) * (1.0 - 0.45 * travel);

            children.add(
              Positioned(
                left: restX - boxWidth / 2,
                top: 0,
                child: Transform.translate(
                  offset: Offset(curX - restX, 0),
                  child: Transform.scale(
                    scale: scale,
                    child: Opacity(
                      opacity: (1.0 - fade).clamp(0.0, 1.0),
                      child: SizedBox(
                        width: boxWidth,
                        height: widget.boxHeight,
                        child: CustomPaint(
                          painter: LightningBorderPainter(
                            borderRadius: widget.borderRadius,
                            energy: 1.0,
                            flicker: (_flicker.value + i * 0.17) % 1.0,
                            glowColor: glow,
                            baseBorderColor: widget.idleBorderColor,
                            fillColor: widget.boxBackgroundColor,
                            jitter: 2.2 + 1.6 * surge,
                            glowScale: 1.0 + 0.5 * surge,
                          ),
                          child: Center(
                            child: char.isEmpty
                                ? null
                                : Text(
                                    char,
                                    style: (widget.textStyle ??
                                            TextStyle(
                                              fontSize: widget.boxHeight * 0.42,
                                              fontWeight: FontWeight.bold,
                                              color: const Color(0xFF111827),
                                            ))
                                        .copyWith(
                                      shadows: [
                                        Shadow(
                                          color:
                                              glow.withValues(alpha: 0.5),
                                          blurRadius: 14,
                                        ),
                                      ],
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

        if (coreT > 0) {
          children.add(
            Positioned(
              left: centerX - coreSize / 2,
              top: 0,
              child: Transform.scale(
                scale: coreT * pulse,
                child: SizedBox(
                  width: coreSize,
                  height: coreSize,
                  child: CustomPaint(
                    painter: LightningBorderPainter(
                      borderRadius: widget.borderRadius,
                      energy: 1.0,
                      flicker: _flicker.value,
                      glowColor: widget.successColor,
                      baseBorderColor: widget.successColor,
                      fillColor: widget.boxBackgroundColor,
                      baseBorderWidth: 2.0,
                      jitter: 2.6,
                      glowScale: 1.4 + 0.2 * _pulse.value,
                    ),
                    child: CustomPaint(
                      painter: LightningCheckPainter(
                        progress: checkT,
                        color: widget.successColor,
                        strokeWidth: coreSize * 0.07,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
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
}
