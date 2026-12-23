import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../common/otp_digits_formatter.dart';
import '../common/otp_focus_keeper.dart';
import 'sigil_glow_painter.dart';
import 'sigil_otp_box.dart';

/// An OTP input built around a single travelling ring.
///
/// Where most code fields highlight one box at a time, the sigil style owns
/// exactly one ring for the whole row. The ring never blinks — it *glides* to
/// whichever slot is next, and a short bright arc (the electron) is chased
/// endlessly around its outline:
///
/// * Typing — the ring slides one slot to the right while the digit rises into
///   place and a spark strikes the bottom edge of the slot it left behind.
/// * [showLoadingAnimation] (verifying) — the ring stretches over the entire
///   row and the electron laps the whole perimeter.
/// * [isError] — the ring turns [errorColor] and the row shakes.
/// * [showSuccessAnimation] — the slots fly to the centre, outermost pair
///   first, and collapse into one [successColor] box whose ring draws itself
///   before the check mark lands.
///
/// Values written straight into [controller] — an SMS autofill, a paste, a
/// test — drive [onChanged] and [onCompleted] exactly like typed ones do.
class SigilOtpInput extends StatefulWidget {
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

  /// Height of a single slot.
  final double boxHeight;

  /// Horizontal gap between two slots.
  final double spacing;

  /// Corner radius of the slots and of the ring.
  final double borderRadius;

  /// Color of the ring, of the electron and of the landing sparks.
  final Color ringColor;

  /// Fill color of the slots.
  final Color slotBackgroundColor;

  /// Color of the hairline border around a slot.
  final Color slotBorderColor;

  /// Color of the verified box, its halo and its check mark.
  final Color successColor;

  /// Color the ring turns to while [isError] is true.
  final Color errorColor;

  /// Style of the digits.
  final TextStyle? textStyle;

  /// Stretches the ring over the whole row and laps the electron around it.
  final bool showLoadingAnimation;

  /// Triggers the success finale when switched to true.
  final bool showSuccessAnimation;

  /// Turns the ring red and shakes the row when switched to true.
  final bool isError;

  /// How long the ring takes to glide from one slot to the next.
  final Duration ringGlideDuration;

  /// How long the electron takes to lap the ring once.
  final Duration electronDuration;

  /// Whether the caret line is drawn inside the ring.
  final bool showCaret;

  /// Called once the success finale finishes playing.
  final VoidCallback? onSuccessAnimationCompleted;

  /// Explicitly toggles dark or light theme colors.
  /// If null, auto-detects theme based on [slotBackgroundColor] luminance.
  final bool? isDark;

  /// Creates a [SigilOtpInput].
  const SigilOtpInput({
    super.key,
    this.length = 4,
    this.onChanged,
    this.onCompleted,
    this.controller,
    this.focusNode,
    this.restoreOnResume = true,
    this.boxHeight = 76.0,
    this.spacing = 14.0,
    this.borderRadius = 20.0,
    this.ringColor = const Color(0xFFA855F7),
    this.slotBackgroundColor = const Color(0xFF14141C),
    this.slotBorderColor = const Color(0xFF2A2A3A),
    this.successColor = const Color(0xFF2DD4BF),
    this.errorColor = const Color(0xFFF43F5E),
    this.textStyle,
    this.showLoadingAnimation = false,
    this.showSuccessAnimation = false,
    this.isError = false,
    this.ringGlideDuration = const Duration(milliseconds: 460),
    this.electronDuration = const Duration(milliseconds: 1600),
    this.showCaret = true,
    this.onSuccessAnimationCompleted,
    this.isDark,
  });

  @override
  State<SigilOtpInput> createState() => _SigilOtpInputState();
}

class _SigilOtpInputState extends State<SigilOtpInput>
    with TickerProviderStateMixin {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  late OtpFocusKeeper _focusKeeper;
  bool _isFocused = false;

  /// Last value the callbacks were fired for, so a rebuild never fires twice.
  late String _lastValue;

  /// The electron lapping the ring.
  late AnimationController _electron;

  /// Converge, collapse, draw the ring, draw the check.
  late AnimationController _finale;

  /// Breathing of the verified box once the finale is done.
  late AnimationController _pulse;

  /// Horizontal shake played when [SigilOtpInput.isError] turns true.
  late AnimationController _shake;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focusNode = widget.focusNode ?? FocusNode();
    _lastValue = _controller.text;

    _focusNode.addListener(_onFocusChange);
    _controller.addListener(_onTextChange);
    _focusKeeper = OtpFocusKeeper(
      focusNode: _focusNode,
      controller: _controller,
      restoreOnResume: () => widget.restoreOnResume,
    )
      ..attach();

    _electron = AnimationController(
      vsync: this,
      duration: widget.electronDuration,
    )..repeat();

    _finale = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..addStatusListener(_onFinaleStatus);

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );

    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    if (widget.showSuccessAnimation) {
      _finale.value = 1.0;
      _pulse.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant SigilOtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.electronDuration != oldWidget.electronDuration) {
      _electron.duration = widget.electronDuration;
      if (_electron.isAnimating) _electron.repeat();
    }

    if (widget.showSuccessAnimation && !oldWidget.showSuccessAnimation) {
      _focusNode.unfocus();
      _finale.forward(from: 0.0);
    } else if (!widget.showSuccessAnimation && oldWidget.showSuccessAnimation) {
      _finale.reset();
      _pulse.stop();
      _pulse.reset();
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
    _electron.dispose();
    _finale.dispose();
    _pulse.dispose();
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
      _pulse.repeat();
      widget.onSuccessAnimationCompleted?.call();
    }
  }

  void _onFocusChange() {
    if (mounted) setState(() => _isFocused = _focusNode.hasFocus);
  }

  void _onTextChange() {
    final value = _controller.text;
    if (value != _lastValue) {
      _lastValue = value;
      widget.onChanged?.call(value);
      if (value.length == widget.length && !_isLocked) {
        widget.onCompleted?.call(value);
        _focusNode.unfocus();
      }
    }
    if (mounted) setState(() {});
  }

  double _phase(
    double t,
    double start,
    double end, [
    Curve curve = Curves.linear,
  ]) {
    final v = ((t - start) / (end - start)).clamp(0.0, 1.0);
    return curve.transform(v);
  }

  bool get _isCelebrating => widget.showSuccessAnimation || _finale.value > 0;

  Color get _activeRing =>
      widget.isError ? widget.errorColor : widget.ringColor;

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
                autofillHints: const [AutofillHints.oneTimeCode],
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                ),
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
                child: SizedBox(
                  width: totalWidth,
                  height: widget.boxHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _buildRow(currentText, activeIndex, boxWidth, isFull),
                      _buildRing(totalWidth, boxWidth, activeIndex, isFull),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String text, int activeIndex, double boxWidth, bool isFull) {
    final slots = <Widget>[];
    for (int i = 0; i < widget.length; i++) {
      if (i > 0) slots.add(SizedBox(width: widget.spacing));
      slots.add(
        SigilOtpSlot(
          key: ValueKey('sigil_slot_$i'),
          char: i < text.length ? text[i] : '',
          width: boxWidth,
          height: widget.boxHeight,
          borderRadius: widget.borderRadius,
          backgroundColor: widget.slotBackgroundColor,
          borderColor: widget.slotBorderColor,
          accentColor: _activeRing,
          textStyle: widget.textStyle,
          isActive: i == activeIndex && !isFull,
        ),
      );
    }

    return Row(mainAxisSize: MainAxisSize.min, children: slots);
  }

  Widget _buildRing(
    double totalWidth,
    double boxWidth,
    int activeIndex,
    bool isFull,
  ) {
    final verifying = widget.showLoadingAnimation;

    final target = verifying
        ? Rect.fromLTWH(0, 0, totalWidth, widget.boxHeight)
        : Rect.fromLTWH(
            activeIndex * (boxWidth + widget.spacing),
            0,
            boxWidth,
            widget.boxHeight,
          );

    final intensity = verifying
        ? 1.0
        : _isFocused
        ? 1.0
        : isFull
        ? 0.0
        : 0.45;

    return TweenAnimationBuilder<Rect?>(
      tween: RectTween(end: target),
      duration: widget.ringGlideDuration,
      curve: Curves.easeOutCubic,
      builder: (context, rect, _) {
        final r = rect ?? target;
        return Positioned(
          left: r.left,
          top: r.top,
          width: r.width,
          height: r.height,
          child: AnimatedOpacity(
            opacity: intensity == 0.0 ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 260),
            child: AnimatedBuilder(
              animation: _electron,
              builder: (context, _) {
                return CustomPaint(
                  painter: SigilRingPainter(
                    borderRadius: widget.borderRadius,
                    color: _activeRing,
                    intensity: intensity == 0.0 ? 0.45 : intensity,
                    electron: _electron.value,
                    electronLength: verifying ? 0.22 : 0.13,
                    strokeWidth: 1.8,
                  ),
                  child: _buildCaret(verifying),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildCaret(bool verifying) {
    if (!widget.showCaret || verifying || !_isFocused) {
      return const SizedBox.shrink();
    }

    final breath =
        (0.35 + 0.65 * (0.5 + 0.5 * math.sin(2 * math.pi * _electron.value)))
            .clamp(0.0, 1.0);

    return Center(
      child: Opacity(
        opacity: breath,
        child: Container(
          width: 2,
          height: widget.boxHeight * 0.34,
          decoration: BoxDecoration(
            color: _activeRing,
            borderRadius: BorderRadius.circular(1),
            boxShadow: [
              BoxShadow(
                color: _activeRing.withValues(alpha: 0.7),
                blurRadius: 8,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFinale(double totalWidth, double boxWidth, String text) {
    final n = widget.length;
    final centerX = totalWidth / 2;
    final coreSize = widget.boxHeight;

    return AnimatedBuilder(
      animation: Listenable.merge([_finale, _pulse, _electron]),
      builder: (context, _) {
        final f = _finale.value;

        final gather = _phase(f, 0.0, 0.16, Curves.easeOut);
        final coreT = _phase(f, 0.40, 0.62, Curves.easeOutBack);
        final ringT = _phase(f, 0.52, 0.80, Curves.easeInOutCubic);
        final checkT = _phase(f, 0.72, 1.0, Curves.easeOut);
        final haloT = _phase(f, 0.44, 0.70);

        final children = <Widget>[];

        for (int i = 0; i < n; i++) {
          final fromCenter = n == 1 ? 1.0 : (2 * i / (n - 1) - 1).abs();
          final delay = 0.10 * (1 - fromCenter);
          final travel = _phase(
            f,
            0.06 + delay,
            0.40 + delay,
            Curves.easeInOutCubic,
          );
          final fade = _phase(f, 0.20 + delay, 0.44 + delay);
          if (fade >= 1.0) continue;

          final restX = i * (boxWidth + widget.spacing);
          final restCenter = restX + boxWidth / 2;
          final scale = (1.0 + 0.05 * gather) * (1.0 - 0.66 * travel);

          children.add(
            Positioned(
              left: restX,
              top: 0,
              child: Transform.translate(
                offset: Offset((centerX - restCenter) * travel, 0),
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: (1.0 - fade).clamp(0.0, 1.0),
                    child: SizedBox(
                      width: boxWidth,
                      height: widget.boxHeight,
                      child: CustomPaint(
                        painter: SigilSlotPainter(
                          borderRadius: widget.borderRadius,
                          backgroundColor: widget.slotBackgroundColor,
                          borderColor: Color.lerp(
                            widget.slotBorderColor,
                            widget.successColor,
                            gather,
                          )!,
                        ),
                        child: Center(
                          child: Text(
                            i < text.length ? text[i] : '',
                            style:
                                widget.textStyle ??
                                TextStyle(
                                  fontSize: widget.boxHeight * 0.42,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      (widget.isDark ??
                                          (widget.slotBackgroundColor
                                                  .computeLuminance() <
                                              0.5))
                                      ? const Color(0xFFE7E7F2)
                                      : const Color(0xFF0F172A),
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

        if (coreT > 0) {
          children.add(
            Positioned(
              left: centerX - coreSize / 2,
              top: 0,
              child: Transform.scale(
                scale: coreT,
                child: SizedBox(
                  width: coreSize,
                  height: coreSize,
                  child: CustomPaint(
                    painter: SigilHaloPainter(
                      progress: _pulse.value,
                      color: widget.successColor.withValues(alpha: haloT),
                      borderRadius: widget.borderRadius,
                    ),
                    child: CustomPaint(
                      painter: SigilSlotPainter(
                        borderRadius: widget.borderRadius,
                        backgroundColor: widget.slotBackgroundColor,
                        borderColor: widget.successColor.withValues(
                          alpha: 0.25,
                        ),
                      ),
                      child: CustomPaint(
                        painter: SigilRingPainter(
                          borderRadius: widget.borderRadius,
                          color: widget.successColor,
                          intensity: 1.0,
                          sweep: ringT,
                          electron: ringT >= 1.0 ? _electron.value : null,
                          electronLength: 0.10,
                          strokeWidth: 2.0,
                          glowScale: 1.3,
                        ),
                        child: CustomPaint(
                          painter: SigilCheckPainter(
                            progress: checkT,
                            color: widget.successColor,
                            strokeWidth: coreSize * 0.05,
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

        return SizedBox(
          width: totalWidth,
          height: widget.boxHeight,
          child: Stack(clipBehavior: Clip.none, children: children),
        );
      },
    );
  }
}
