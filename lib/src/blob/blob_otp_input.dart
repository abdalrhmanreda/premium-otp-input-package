import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../common/otp_digits_formatter.dart';
import '../common/otp_focus_keeper.dart';
import 'blob_otp_box.dart';
import 'blob_painter.dart';

/// The stage the blob is currently in.
enum _BlobPhase {
  /// Waiting for input; no blob on screen.
  idle,

  /// The first slot is morphing into the blob.
  spawning,

  /// The blob is travelling the row and eating digits.
  eating,

  /// The blob sits at the center breathing until the result lands.
  waiting,

  /// The verified finale is playing.
  success,
}

/// An OTP input where a chomping blob eats the entered digits one by one and
/// then morphs into the verified badge.
///
/// Drive it with [showLoadingAnimation] to start the eat sequence and
/// [showSuccessAnimation] to play the finale. The blob is drawn entirely with
/// [CustomPainter]s — the package ships no image assets for it.
class BlobOtpInput extends StatefulWidget {
  /// Number of digits.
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

  /// Corner radius of the slots.
  final double borderRadius;

  /// Color of the blob.
  final Color blobColor;

  /// Fill color of the slots.
  final Color slotBackgroundColor;

  /// Hairline border color of an idle slot.
  final Color slotBorderColor;

  /// Color of the verified state.
  final Color successColor;

  /// Color used during error.
  final Color errorColor;

  /// Style of the entered digits.
  final TextStyle? textStyle;

  /// Plays the eat sequence while true.
  final bool showLoadingAnimation;

  /// Plays the verified finale while true.
  final bool showSuccessAnimation;

  /// Shakes the row and tints it red while true.
  final bool isError;

  /// Fired once the verified badge has landed.
  final VoidCallback? onSuccessAnimationCompleted;

  /// Toggles dark or light tuning of the tick contrast.
  final bool? isDark;

  /// Creates a [BlobOtpInput].
  const BlobOtpInput({
    super.key,
    this.length = 4,
    this.onChanged,
    this.onCompleted,
    this.controller,
    this.focusNode,
    this.restoreOnResume = true,
    this.boxHeight = 60.0,
    this.spacing = 12.0,
    this.borderRadius = 14.0,
    this.blobColor = const Color(0xFFFF6A2A),
    this.slotBackgroundColor = const Color(0x05FFFFFF),
    this.slotBorderColor = const Color(0x14FFFFFF),
    this.successColor = const Color(0xFF30D158),
    this.errorColor = const Color(0xFFF43F5E),
    this.textStyle,
    this.showLoadingAnimation = false,
    this.showSuccessAnimation = false,
    this.isError = false,
    this.onSuccessAnimationCompleted,
    this.isDark,
  });

  @override
  State<BlobOtpInput> createState() => _BlobOtpInputState();
}

class _BlobOtpInputState extends State<BlobOtpInput>
    with TickerProviderStateMixin {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  late OtpFocusKeeper _focusKeeper;
  late String _lastValue;

  int _focusIndex = -1;
  _BlobPhase _phase = _BlobPhase.idle;

  /// Bumped on every reset so in-flight sequences bail out.
  int _seq = 0;

  bool _pendingSuccess = false;
  bool _pendingError = false;
  bool _finaleReported = false;

  // The first slot folding into the blob.
  late final AnimationController _spawn;

  // Travel across the row: value * length == "which slot am I on".
  late final AnimationController _journey;

  // Mouth open/close, repeats while eating.
  late final AnimationController _chomp;

  // Breathing while waiting for the result.
  late final AnimationController _idle;

  // Color sweep, squircle morph, tick and confetti.
  late final AnimationController _finale;

  late final AnimationController _shake;

  List<BlobParticle> _particles = const [];
  final math.Random _rnd = math.Random();

  bool get _started => _phase != _BlobPhase.idle;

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

    _spawn = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _journey = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 460 * widget.length),
    );
    _chomp = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _idle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _finale = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..addListener(_watchFinale);
    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    if (widget.showSuccessAnimation) {
      // Already verified on first build: land on the finished badge without
      // replaying the finale, and report it once the tree is mounted.
      _phase = _BlobPhase.success;
      _finaleReported = true;
      _spawn.value = 1;
      _journey.value = 1;
      _finale.value = 1;
      _particles = _buildParticles();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onSuccessAnimationCompleted?.call();
      });
    } else if (widget.showLoadingAnimation) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _runSequence());
    }
  }

  @override
  void didUpdateWidget(covariant BlobOtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.length != oldWidget.length) {
      _journey.duration = Duration(milliseconds: 460 * widget.length);
    }

    if (widget.showLoadingAnimation && !oldWidget.showLoadingAnimation) {
      _runSequence();
    }
    if (!widget.showLoadingAnimation &&
        oldWidget.showLoadingAnimation &&
        !widget.showSuccessAnimation) {
      _reset();
    }

    if (widget.showSuccessAnimation && !oldWidget.showSuccessAnimation) {
      if (_phase == _BlobPhase.spawning || _phase == _BlobPhase.eating) {
        _pendingSuccess = true;
      } else {
        _runFinale();
      }
    }
    if (!widget.showSuccessAnimation && oldWidget.showSuccessAnimation) {
      _reset();
    }

    if (widget.isError && !oldWidget.isError) {
      if (_phase == _BlobPhase.spawning || _phase == _BlobPhase.eating) {
        _pendingError = true;
      } else {
        _reset();
        _shake.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _focusKeeper.detach();
    _focusNode.removeListener(_onFocusChange);
    _controller.removeListener(_onTextChange);
    _finale.removeListener(_watchFinale);
    _spawn.dispose();
    _journey.dispose();
    _chomp.dispose();
    _idle.dispose();
    _finale.dispose();
    _shake.dispose();
    if (widget.focusNode == null) _focusNode.dispose();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  // ── input plumbing ─────────────────────────────────────────────────────────

  void _onFocusChange() {
    if (!mounted) return;
    setState(() {
      _focusIndex = _focusNode.hasFocus
          ? _controller.text.length.clamp(0, widget.length - 1)
          : -1;
    });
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
    if (!mounted) return;
    setState(() {
      _focusIndex = _focusNode.hasFocus
          ? value.length.clamp(0, widget.length - 1)
          : -1;
    });
  }

  // ── sequence ───────────────────────────────────────────────────────────────

  void _reset() {
    _seq++;
    _pendingSuccess = false;
    _pendingError = false;
    _finaleReported = false;
    _particles = const [];
    _spawn.reset();
    _journey.reset();
    _idle.stop();
    _idle.reset();
    _chomp.stop();
    _chomp.reset();
    _finale.reset();
    if (mounted) {
      setState(() {
        _phase = _BlobPhase.idle;
        _focusIndex = _focusNode.hasFocus
            ? _controller.text.length.clamp(0, widget.length - 1)
            : -1;
      });
    } else {
      _phase = _BlobPhase.idle;
    }
  }

  Future<void> _runSequence() async {
    _seq++;
    final seq = _seq;

    _focusNode.unfocus();
    _pendingSuccess = false;
    _pendingError = false;
    _finaleReported = false;
    _finale.reset();

    if (mounted) setState(() => _phase = _BlobPhase.spawning);

    _chomp.repeat(reverse: true);
    await _spawn.forward(from: 0);
    if (!mounted || seq != _seq) return;

    setState(() => _phase = _BlobPhase.eating);
    await _journey.forward(from: 0);
    if (!mounted || seq != _seq) return;

    _chomp.stop();
    setState(() => _phase = _BlobPhase.waiting);
    _idle.repeat(reverse: true);

    if (widget.showSuccessAnimation || _pendingSuccess) {
      _runFinale();
    } else if (widget.isError || _pendingError) {
      _reset();
      _shake.forward(from: 0);
    }
  }

  void _runFinale() {
    _pendingSuccess = false;
    _finaleReported = false;
    _idle.stop();
    _chomp.stop();

    // Reached without an eat sequence (success set straight away): drop the
    // blob at the center with the row already cleared.
    _spawn.value = 1;
    _journey.value = 1;

    _particles = _buildParticles();
    if (mounted) setState(() => _phase = _BlobPhase.success);
    _finale.forward(from: 0);
  }

  /// The copy above the row should flip as the tick lands, not once the last
  /// confetti piece has faded.
  void _watchFinale() {
    if (_finaleReported || _finale.value < 0.58) return;
    _finaleReported = true;
    widget.onSuccessAnimationCompleted?.call();
  }

  List<BlobParticle> _buildParticles() {
    const count = 22;
    final tones = [
      widget.successColor,
      Color.lerp(widget.successColor, Colors.white, 0.4)!,
      Color.lerp(widget.successColor, Colors.black, 0.22)!,
    ];
    return List.generate(count, (i) {
      final angle = (2 * math.pi * i / count) + _rnd.nextDouble() * 0.35;
      final dist = 58 + _rnd.nextDouble() * 58;
      final isDiamond = _rnd.nextDouble() < 0.34;
      final isSquare = !isDiamond && _rnd.nextDouble() < 0.36;
      return BlobParticle(
        dx: math.cos(angle) * dist,
        dy: math.sin(angle) * dist,
        size: 4 + _rnd.nextDouble() * 7,
        delay: _rnd.nextDouble() * 0.14,
        isCircle: !isDiamond && !isSquare,
        isDiamond: isDiamond,
        spin: (_rnd.nextDouble() - 0.5) * 4,
        color: tones[_rnd.nextInt(tones.length)],
      );
    });
  }

  // ── geometry ───────────────────────────────────────────────────────────────

  double _slotCenterX(int i, double totalWidth, double boxWidth) {
    final trackWidth =
        widget.length * boxWidth + (widget.length - 1) * widget.spacing;
    final startX = (totalWidth - trackWidth) / 2;
    return startX + i * (boxWidth + widget.spacing) + boxWidth / 2;
  }

  /// Position along the row for journey position [p] (0 = first slot,
  /// [widget.length] = center of the row).
  double _blobCenterX(double p, double totalWidth, double boxWidth) {
    final n = widget.length;
    final stops = <double>[
      for (var i = 0; i < n; i++) _slotCenterX(i, totalWidth, boxWidth),
      totalWidth / 2,
    ];
    final i = p.floor().clamp(0, n - 1);
    final local = (p - i).clamp(0.0, 1.0);
    // Glide over the first three quarters of each hop, then hold while the
    // mouth closes on the digit.
    final move = Curves.easeInOutCubic.transform((local / 0.74).clamp(0.0, 1.0));
    return lerpDouble(stops[i], stops[i + 1], move)!;
  }

  /// How far slot [i] is into being eaten, 0..1.
  double _consumeProgress(int i, double p) {
    if (!_started) return 0;
    if (i == 0) return Curves.easeIn.transform(_spawn.value);
    return ((p - (i - 0.36)) / 0.42).clamp(0.0, 1.0);
  }

  // ── build ──────────────────────────────────────────────────────────────────

  /// A code is being checked or has been accepted. Another one must not get in
  /// before the caller is done with it.
  bool get _isLocked =>
      widget.showLoadingAnimation || widget.showSuccessAnimation;

  @override
  Widget build(BuildContext context) {
    final text = _controller.text;
    final isFull = text.length >= widget.length;
    final accent = widget.isError ? widget.errorColor : widget.blobColor;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!_isLocked && !_started) {
          _focusKeeper.openKeyboard();
        }
      },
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

              return AnimatedBuilder(
                animation: Listenable.merge(
                  [_spawn, _journey, _chomp, _idle, _finale, _shake],
                ),
                builder: (context, _) {
                  final p = _journey.value * widget.length;
                  final shakeT = _shake.value;
                  final shakeDx = shakeT == 0 || shakeT == 1
                      ? 0.0
                      : math.sin(shakeT * 3 * 2 * math.pi) * (1 - shakeT) * 8.0;

                  return Transform.translate(
                    offset: Offset(shakeDx, 0),
                    child: SizedBox(
                      width: totalWidth,
                      height: widget.boxHeight,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(widget.length, (i) {
                                return Padding(
                                  padding: EdgeInsets.only(
                                    right:
                                        i == widget.length - 1 ? 0 : widget.spacing,
                                  ),
                                  child: BlobOtpSlot(
                                    char: i < text.length ? text[i] : '',
                                    width: boxWidth,
                                    height: widget.boxHeight,
                                    borderRadius: widget.borderRadius,
                                    backgroundColor: widget.slotBackgroundColor,
                                    borderColor: widget.isError
                                        ? widget.errorColor
                                        : widget.slotBorderColor,
                                    activeBorderColor: accent,
                                    glowColor: accent.withValues(alpha: 0.55),
                                    textStyle: widget.textStyle,
                                    isFocused:
                                        _focusIndex == i && !isFull && !_started,
                                    consumeProgress: _consumeProgress(i, p),
                                  ),
                                );
                              }),
                            ),
                          ),
                          if (_started)
                            _buildBlob(p, totalWidth, boxWidth),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBlob(double p, double totalWidth, double boxWidth) {
    final n = widget.length;
    final f = _finale.value;
    final spawnT = Curves.easeOutBack.transform(_spawn.value.clamp(0.0, 1.0));

    // Finale sub-timelines.
    final sweepT = const Interval(0.02, 0.34, curve: Curves.easeInOut).transform(f);
    final morphT =
        const Interval(0.22, 0.58, curve: Curves.easeOutCubic).transform(f);
    final checkT =
        const Interval(0.34, 0.66, curve: Curves.easeOutCubic).transform(f);
    final burstT = const Interval(0.26, 1.0, curve: Curves.linear).transform(f);
    final popT = const Interval(0.24, 0.62, curve: Curves.linear).transform(f);

    // Grows a little fuller with every digit swallowed.
    final grow =
        1 + 0.30 * Curves.easeInOutCubic.transform((p / n).clamp(0.0, 1.0));
    final size = widget.boxHeight * 0.98 * grow;

    final breathe =
        _phase == _BlobPhase.waiting ? 1 + 0.05 * _idle.value : 1.0;
    final pop = 1 + 0.12 * math.sin(math.pi * popT);
    final scale = lerpDouble(0.88, 1.0, spawnT)! * breathe * pop;

    // The wedge closes over the last hop to the center, then seals for good.
    final mouth = switch (_phase) {
      _BlobPhase.spawning => 0.34 * _spawn.value,
      // Dips under the painter's snap-shut threshold at the bottom of every
      // chomp, so each bite actually closes.
      _BlobPhase.eating =>
        (0.10 + 0.90 * _chomp.value) * (1 - (p - (n - 1)).clamp(0.0, 1.0)),
      _BlobPhase.waiting => 0.06 + 0.22 * _idle.value,
      _BlobPhase.success =>
        0.10 * (1 - Curves.easeOut.transform((f * 4).clamp(0.0, 1.0))),
      _BlobPhase.idle => 0.0,
    };

    // Starts as the slot it hatched from, ends as the verified badge.
    final squircleT = math.max(1 - spawnT.clamp(0.0, 1.0), morphT);

    final basePalette = BlobPalette.fromColor(
      widget.isError ? widget.errorColor : widget.blobColor,
    );
    final successPalette = BlobPalette.fromColor(widget.successColor);

    final glowStrength = _phase == _BlobPhase.waiting
        ? 1 + 0.4 * _idle.value
        : 1 + 0.5 * sweepT;

    final centerX = _blobCenterX(p, totalWidth, boxWidth);

    return Positioned(
      left: centerX - size / 2,
      top: (widget.boxHeight - size) / 2,
      width: size,
      height: size,
      child: Transform.scale(
        scale: scale,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (burstT > 0)
              SizedBox(
                width: size * 2.6,
                height: size * 2.6,
                child: CustomPaint(
                  painter: BlobParticlePainter(particles: _particles, t: burstT),
                ),
              ),
            CustomPaint(
              size: Size(size, size),
              painter: BlobBodyPainter(
                palette: basePalette,
                sweepPalette: successPalette,
                sweepProgress: sweepT,
                mouthOpenness: mouth.clamp(0.0, 1.0),
                squircleT: squircleT.clamp(0.0, 1.0),
                glowStrength: glowStrength,
                showGloss: squircleT < 0.9,
              ),
            ),
            if (checkT > 0)
              SizedBox(
                width: size,
                height: size,
                child: CustomPaint(
                  painter: BlobCheckPainter(
                    progress: checkT,
                    color: Colors.white,
                    strokeWidth: size * 0.09,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
