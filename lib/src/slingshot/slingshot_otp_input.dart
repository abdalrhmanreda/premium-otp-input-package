import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../common/otp_digits_formatter.dart';
import '../common/otp_focus_keeper.dart';
import 'slingshot_key_painters.dart';
import 'slingshot_otp_box.dart';
import 'slingshot_painters.dart';
import 'slingshot_profile_card.dart';

enum _SlingPhase {
  /// Loaded and following the entered digits.
  aiming,

  /// Code complete, taking a last breath before release.
  charging,

  /// Payload in the air.
  flying,

  /// Payload in the target, no verdict yet.
  waiting,

  /// Code accepted.
  success,

  /// Code rejected, payload on its way back.
  rejecting,
}

/// An OTP row wired to a slingshot.
///
/// Every digit pulls the elastic further back. Setting [showLoadingAnimation]
/// releases it; the payload then waits inside the target until either
/// [showSuccessAnimation] or [isError] delivers the verdict. A verdict that
/// arrives earlier is held back until the payload has landed.
///
/// The field is never cleared by the widget: after an error the digits return
/// unless the caller empties the controller.
class SlingshotOtpInput extends StatefulWidget {
  /// What is fired, and at what.
  final SlingshotStyle style;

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

  /// Height of the slingshot above the slots.
  final double stageHeight;

  /// Height of a single slot, and the most it grows in width.
  final double boxHeight;

  /// Horizontal gap between two slots.
  final double spacing;

  /// Corner radius of the slots.
  final double borderRadius;

  /// Color of the elastic, the target and the focused slot.
  final Color slingColor;

  /// Color of the key. Only used by [SlingshotStyle.key].
  final Color keyColor;

  /// Fill color of the slots.
  final Color slotBackgroundColor;

  /// Color of the verified state.
  final Color successColor;

  /// Color used during error.
  final Color errorColor;

  /// Color of the digits and the profile name.
  final Color headingTextColor;

  /// Color of the supporting copy on the profile card.
  final Color bodyTextColor;

  /// Fill color of the profile card.
  final Color profileCardColor;

  /// Style of the entered digits.
  final TextStyle? textStyle;

  /// Picture fired by [SlingshotStyle.avatar]. Clipped to a circle.
  final Widget? avatar;

  /// Account revealed on success by [SlingshotStyle.avatar].
  final SlingshotProfile? profile;

  /// Text of the badge shown on success. Pass an empty string to hide it.
  final String successLabel;

  /// Style of [successLabel].
  final TextStyle? successLabelStyle;

  /// Fires the slingshot, and keeps the target busy until a verdict arrives.
  final bool showLoadingAnimation;

  /// Plays the verified finale while true.
  final bool showSuccessAnimation;

  /// Turns the payload away and tints the row while true.
  final bool isError;

  /// Called as the payload is judged: true for a match, false for an error.
  ///
  /// This is the moment to change surrounding copy; [showSuccessAnimation] and
  /// [isError] may have been set while the payload was still in the air.
  final ValueChanged<bool>? onVerdict;

  /// Fired once the success badge has landed.
  final VoidCallback? onSuccessAnimationCompleted;

  /// Creates a [SlingshotOtpInput].
  const SlingshotOtpInput({
    super.key,
    this.style = SlingshotStyle.key,
    this.length = 6,
    this.onChanged,
    this.onCompleted,
    this.controller,
    this.focusNode,
    this.restoreOnResume = true,
    this.stageHeight = 320.0,
    this.boxHeight = 52.0,
    this.spacing = 8.0,
    this.borderRadius = 14.0,
    this.slingColor = const Color(0xFF6B5BEB),
    this.keyColor = const Color(0xFFF0B02E),
    this.slotBackgroundColor = const Color(0xFFF4F3FC),
    this.successColor = const Color(0xFF12A150),
    this.errorColor = const Color(0xFFD1293D),
    this.headingTextColor = const Color(0xFF0F0E1A),
    this.bodyTextColor = const Color(0xFF6B6A7B),
    this.profileCardColor = Colors.white,
    this.textStyle,
    this.avatar,
    this.profile,
    this.successLabel = 'Verified',
    this.successLabelStyle,
    this.showLoadingAnimation = false,
    this.showSuccessAnimation = false,
    this.isError = false,
    this.onVerdict,
    this.onSuccessAnimationCompleted,
  }) : assert(length > 0);

  @override
  State<SlingshotOtpInput> createState() => _SlingshotOtpInputState();
}

class _SlingshotOtpInputState extends State<SlingshotOtpInput>
    with TickerProviderStateMixin {
  static const _digitMs = 620;
  static const _staggerMs = 70;

  /// Point of the return at which the payload is back in the pouch.
  static const _landing = 0.5;

  /// Gap between the stage and the slots.
  static const _rowGap = 14.0;

  late TextEditingController _controller;
  late FocusNode _focusNode;
  late OtpFocusKeeper _focusKeeper;
  late String _lastValue;

  _SlingPhase _phase = _SlingPhase.aiming;

  /// Bumped whenever a sequence starts or is abandoned, so the previous one
  /// bails out at its next await.
  int _seq = 0;

  bool _pendingError = false;

  /// Code that was turned away. The sling stays slack until it changes.
  String? _rejectedValue;

  /// Set once a rejected payload has been caught, which lets the elastic go
  /// slack and the portal close behind it.
  bool _caught = false;

  /// Digits falling out of the slots, kept because the caller may clear the
  /// field while they are still on their way.
  String _tumbleValue = '';

  bool _matched = false;
  bool _verdictReported = false;
  bool _finaleReported = false;

  /// Flight position the payload is returning from, 0..1.
  double _returnFrom = 0;
  double _pullTarget = 0;

  /// One per slot: the digit rising, then the notch being cut.
  List<AnimationController> _digits = [];
  List<int> _digitDelays = [];
  List<String> _digitLabels = [];

  // Tension of the elastic; a spring, so it can overshoot 0..1.
  late final AnimationController _pull;

  // Last breath before release.
  late final AnimationController _charge;
  late final AnimationController _flight;

  // Elastic swinging back after release.
  late final AnimationController _recoil;

  // Target kept busy while waiting for the verdict.
  late final AnimationController _loop;

  // Rings, pins, shackle, badge.
  late final AnimationController _verdict;

  // Verdict color fading in and out.
  late final AnimationController _tint;

  // Payload falling back into the sling.
  late final AnimationController _return;

  // Rejected digits leaving the slots.
  late final AnimationController _tumble;
  late final AnimationController _shake;

  SlingshotRig get _rig => SlingshotRig.of(widget.style);

  bool get _isKey => widget.style == SlingshotStyle.key;

  bool get _launched =>
      _phase == _SlingPhase.charging || _phase == _SlingPhase.flying;

  bool get _acceptsInput =>
      _phase == _SlingPhase.aiming || _phase == _SlingPhase.rejecting;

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
    )..attach();

    _pull = AnimationController.unbounded(vsync: this);
    _charge = _timeline(260);
    _flight = _timeline(300)..addListener(_watchFlight);
    _recoil = _timeline(720);
    _loop = _timeline(1300);
    _verdict = _timeline(1400)..addListener(_watchVerdict);
    _tint = _timeline(240);
    _return = _timeline(760)
      ..addListener(() {
        if (_phase == _SlingPhase.rejecting &&
            !_caught &&
            _return.value >= _landing) {
          _caught = true;
          _syncTension();
        }
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _returnFrom = 0;
      });
    _tumble = _timeline(1150);
    _shake = _timeline(450);
    _buildDigits();
    _pullTarget = _lastValue.length / widget.length;
    _pull.value = _pullTarget;

    if (widget.showSuccessAnimation) {
      // Already verified on first build: land on the finished state without
      // replaying the finale, and report it once the tree is mounted.
      _phase = _SlingPhase.success;
      _matched = true;
      _verdictReported = true;
      _finaleReported = true;
      _flight.value = 1;
      _verdict.value = 1;
      _tint.value = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onVerdict?.call(true);
        widget.onSuccessAnimationCompleted?.call();
      });
    } else if (widget.showLoadingAnimation) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.showLoadingAnimation && !_launched) _launch();
      });
    } else if (widget.isError) {
      _tint.value = 1;
    }
  }

  AnimationController _timeline(int milliseconds) => AnimationController(
    vsync: this,
    duration: Duration(milliseconds: milliseconds),
  );

  void _buildDigits() {
    for (final digit in _digits) {
      digit.dispose();
    }
    final text = _controller.text;
    _digits = List.generate(
      widget.length,
      (i) => _timeline(_digitMs)..value = i < text.length ? 1 : 0,
    );
    _digitDelays = List.filled(widget.length, 0);
    _digitLabels = List.generate(
      widget.length,
      (i) => i < text.length ? text[i] : '',
    );
  }

  @override
  void didUpdateWidget(covariant SlingshotOtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.length != oldWidget.length) {
      _buildDigits();
      _syncTension();
    }

    final success = widget.showSuccessAnimation;
    final verifying = widget.showLoadingAnimation;
    final full = _controller.text.length >= widget.length;
    final errorRaised = widget.isError && !oldWidget.isError;
    // The caller may leave a stale error up while retrying; the end of the
    // check is then what marks the new one.
    final errorConfirmed =
        widget.isError &&
        oldWidget.showLoadingAnimation &&
        !verifying &&
        (_launched || _phase == _SlingPhase.waiting);

    if (success && !oldWidget.showSuccessAnimation) {
      if (_phase == _SlingPhase.waiting) {
        _accept();
      } else if (!_launched) {
        _launch();
      }
    } else if (!success && (errorRaised || errorConfirmed)) {
      if (_launched) {
        _pendingError = true;
      } else if (_phase == _SlingPhase.waiting) {
        _reject();
      } else if (errorRaised && full) {
        _launch();
        _pendingError = true;
      } else if (errorRaised) {
        _shake.forward(from: 0);
      }
    } else if (!success && verifying && !oldWidget.showLoadingAnimation) {
      if (!_launched) _launch();
    } else if (!success && !verifying && !widget.isError && !_pendingError) {
      final wasBusy =
          oldWidget.showSuccessAnimation || oldWidget.showLoadingAnimation;
      if (wasBusy && _phase != _SlingPhase.rejecting) _recall();
    }

    _syncTension();
  }

  @override
  void dispose() {
    _focusKeeper.detach();
    _focusNode.removeListener(_onFocusChange);
    _controller.removeListener(_onTextChange);
    for (final controller in [
      ..._digits,
      _pull,
      _charge,
      _flight,
      _recoil,
      _loop,
      _verdict,
      _tint,
      _return,
      _tumble,
      _shake,
    ]) {
      controller.dispose();
    }
    if (widget.focusNode == null) _focusNode.dispose();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  // ── input plumbing ─────────────────────────────────────────────────────────

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  void _onTextChange() {
    final value = _controller.text;
    if (value != _lastValue) {
      final previous = _lastValue;
      _lastValue = value;
      _animateDigits(previous, value);

      // Typing over a rejected code cuts its exit short; clearing it does not.
      if (_phase == _SlingPhase.rejecting && value.isNotEmpty) {
        _seq++;
        _tumble.value = 0;
        _phase = _SlingPhase.aiming;
        _verdict.forward();
        if (_returnFrom == 0) _dropBack();
      }
      _syncTension();

      widget.onChanged?.call(value);
      if (value.length == widget.length && !_isLocked) {
        widget.onCompleted?.call(value);
        _focusNode.unfocus();
      }
    }
    if (mounted) setState(() {});
  }

  /// Derived from the values rather than from keystrokes, so a pasted or
  /// autofilled code cuts one notch after another.
  void _animateDigits(String previous, String value) {
    var added = 0;
    for (var i = 0; i < widget.length; i++) {
      final before = i < previous.length ? previous[i] : '';
      final after = i < value.length ? value[i] : '';
      if (before == after) continue;

      final digit = _digits[i];
      if (after.isEmpty) {
        _digitDelays[i] = 0;
        digit.duration = const Duration(milliseconds: _digitMs);
        digit.animateBack(0, duration: const Duration(milliseconds: 220));
      } else {
        _digitLabels[i] = after;
        _digitDelays[i] = added++ * _staggerMs;
        digit.duration = Duration(milliseconds: _digitMs + _digitDelays[i]);
        digit.forward(from: 0);
      }
    }
  }

  /// Progress of slot [i] with its stagger taken out.
  double _digitT(int i) {
    final delay = _digitDelays[i];
    return ((_digits[i].value * (_digitMs + delay) - delay) / _digitMs).clamp(
      0.0,
      1.0,
    );
  }

  // ── sequence ───────────────────────────────────────────────────────────────

  /// Points the elastic and the verdict color at where they should be now.
  void _syncTension() {
    if (_phase == _SlingPhase.rejecting && !_caught) return _syncTint();
    final slack =
        _phase == _SlingPhase.rejecting ||
        (widget.isError && _rejectedValue == _controller.text);
    final target = slack
        ? 0.0
        : (_controller.text.length / widget.length).clamp(0.0, 1.0);
    if (target != _pullTarget) {
      _pullTarget = target;
      _pull.animateWith(
        SpringSimulation(
          const SpringDescription(mass: 1, stiffness: 300, damping: 19),
          _pull.value,
          target,
          _pull.velocity,
        ),
      );
    }
    _syncTint();
  }

  void _syncTint() {
    final judged =
        _phase == _SlingPhase.success ||
        _phase == _SlingPhase.rejecting ||
        (_phase == _SlingPhase.aiming && widget.isError);
    if (judged) {
      if (_tint.value < 1) _tint.forward();
    } else if (_tint.value > 0) {
      _tint.reverse();
    }
  }

  Future<void> _launch() async {
    final seq = ++_seq;
    bool stale() => !mounted || seq != _seq;

    _focusNode.unfocus();
    _pendingError = false;
    _rejectedValue = null;
    _tumble.value = 0;
    if (_flight.value > 0) _dropBack();
    _verdict.value = 0;
    setState(() => _phase = _SlingPhase.charging);
    _syncTension();
    _loop.repeat();

    // Let the last notch finish and the payload settle before letting go.
    for (final digit in _digits) {
      if (digit.status == AnimationStatus.forward) await digit.forward();
      if (stale()) return;
    }
    if (_return.isAnimating) await _return.forward();
    if (stale()) return;
    await _charge.forward(from: 0);
    if (stale()) return;

    setState(() => _phase = _SlingPhase.flying);
    _recoil.value = 0;
    await _flight.forward(from: 0);
    if (stale()) return;
    _charge.value = 0;

    if (widget.showSuccessAnimation) {
      _accept();
    } else if (_pendingError) {
      _reject();
    } else {
      setState(() => _phase = _SlingPhase.waiting);
    }
  }

  void _accept() {
    _seq++;
    _pendingError = false;
    _loop.stop();
    _matched = true;
    _verdictReported = false;
    _finaleReported = false;
    setState(() => _phase = _SlingPhase.success);
    _verdict.forward(from: 0);
    _syncTension();
  }

  Future<void> _reject() async {
    final seq = ++_seq;
    bool stale() => !mounted || seq != _seq;

    _pendingError = false;
    _loop.stop();
    _matched = false;
    _verdictReported = false;
    _caught = false;
    _rejectedValue = _controller.text;
    _tumbleValue = _controller.text;
    setState(() => _phase = _SlingPhase.rejecting);
    _syncTension();

    // Hold the jammed payload long enough to read, then drop it.
    _verdict.value = 0;
    await _verdict.animateTo(0.36);
    if (stale()) return;
    _verdict.forward();
    _dropBack();
    await _tumble.forward(from: 0);
    if (stale()) return;

    _tumble.value = 0;
    setState(() => _phase = _SlingPhase.aiming);
    _syncTension();
  }

  /// Back to aiming because the check or the success was withdrawn.
  void _recall() {
    _seq++;
    _loop.stop();
    _charge.value = 0;
    _tumble.value = 0;
    if (_verdict.value > 0) {
      _verdict.animateBack(0, duration: const Duration(milliseconds: 260));
    }
    _dropBack();
    setState(() => _phase = _SlingPhase.aiming);
  }

  void _dropBack() {
    final from = _away;
    _flight.value = 0;
    if (from <= 0) return;
    _returnFrom = from;
    _return.forward(from: 0);
  }

  void _watchFlight() {
    if (_flight.status != AnimationStatus.forward || _recoil.value > 0) return;
    if (_payloadY + _rig.payloadBottom <= _rig.postY) _recoil.forward(from: 0);
  }

  void _watchVerdict() {
    if (_verdict.status == AnimationStatus.reverse || _verdict.value <= 0) {
      return;
    }
    if (!_verdictReported) {
      _verdictReported = true;
      widget.onVerdict?.call(_matched);
    }
    if (_matched && !_finaleReported && _verdict.value >= 0.7) {
      _finaleReported = true;
      widget.onSuccessAnimationCompleted?.call();
    }
  }

  // ── geometry ───────────────────────────────────────────────────────────────

  /// How far the payload is from the sling, 0 loaded .. 1 in the target.
  double get _away {
    if (_returnFrom > 0) return _returnFrom * (1 - _drop(_return.value));
    return Curves.easeInSine.transform(_flight.value);
  }

  /// Falls freely, then settles in the pouch with a damped bounce.
  static double _drop(double t) {
    if (t < _landing) return math.pow(t / _landing, 2).toDouble();
    final rest = (t - _landing) / (1 - _landing);
    return 1 + 0.12 * math.sin(rest * math.pi * 2) * (1 - rest);
  }

  double get _loadedY =>
      _rig.restY + _pull.value * _rig.pullDistance + _charge.value * 5;

  double get _payloadY => lerpDouble(_loadedY, _rig.targetY, _away)!;

  double get _pouchY {
    final carried = _payloadY + _rig.payloadBottom;
    if (carried > _rig.postY) return carried;
    final t = _recoil.value;
    return _rig.postY - 13 * math.sin(t * math.pi * 5) * math.pow(1 - t, 2);
  }

  static double _interval(
    double t,
    double begin,
    double end, [
    Curve curve = Curves.linear,
  ]) => curve.transform(((t - begin) / (end - begin)).clamp(0.0, 1.0));

  // ── build ──────────────────────────────────────────────────────────────────

  /// A code is being checked or has been accepted. Another one must not get in
  /// before the caller is done with it.
  bool get _isLocked =>
      widget.showLoadingAnimation || widget.showSuccessAnimation;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!_isLocked && _acceptsInput) {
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
            builder: (context, constraints) => AnimatedBuilder(
              animation: Listenable.merge([
                ..._digits,
                _pull,
                _charge,
                _flight,
                _recoil,
                _loop,
                _verdict,
                _tint,
                _return,
                _tumble,
                _shake,
              ]),
              builder: (context, _) => _buildScene(constraints.maxWidth),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScene(double width) {
    final n = widget.length;
    final boxWidth = math.max(
      0.0,
      math.min(widget.boxHeight, (width - (n - 1) * widget.spacing) / n),
    );
    final rowWidth = n * boxWidth + (n - 1) * widget.spacing;
    final rowLeft = (width - rowWidth) / 2;
    final height = widget.stageHeight + _rowGap + widget.boxHeight;

    final shake = _shake.value;
    final shakeDx =
        math.sin(shake * 6 * math.pi) * (1 - shake) * (shake > 0 ? 8.0 : 0.0);

    // The portal opens over everything else when an avatar is let through.
    final wipe = !_isKey && _matched && _verdict.value > 0
        ? _interval(_verdict.value, 0.0, 0.34)
        : 0.0;

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: rowLeft + shakeDx,
            top: widget.stageHeight + _rowGap,
            width: rowWidth,
            height: widget.boxHeight,
            child: Opacity(
              opacity: 1 - wipe,
              child: _buildRow(boxWidth, rowWidth),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            width: width,
            height: widget.stageHeight,
            child: _buildStage(
              Size(width, widget.stageHeight),
              wipe,
              rowLeft + boxWidth / 2,
              boxWidth + widget.spacing,
            ),
          ),
          if (!_isKey) ..._buildAvatarLayer(width, height, wipe),
          if (_isKey && _phase == _SlingPhase.success)
            Positioned(
              left: 0,
              right: 0,
              top: 296 * _rig.scaleFor(Size(width, widget.stageHeight)),
              child: Center(child: _buildPill()),
            ),
        ],
      ),
    );
  }

  Widget _buildPill() {
    if (widget.successLabel.isEmpty) return const SizedBox.shrink();
    return SlingshotVerifiedPill(
      label: widget.successLabel,
      color: widget.successColor,
      textStyle: widget.successLabelStyle,
      t: _interval(_verdict.value, 0.4, 1),
    );
  }

  // ── slots ──────────────────────────────────────────────────────────────────

  Widget _buildRow(double boxWidth, double rowWidth) {
    final n = widget.length;
    final text = _controller.text;
    final tumble = _tumble.value;
    final leaving = tumble > 0;
    final focusIndex =
        _focusNode.hasFocus && _phase == _SlingPhase.aiming && text.length < n
        ? text.length
        : -1;

    // The row tips over, lets the balls run off, and swings back level.
    final tip = _isKey && leaving
        ? 0.12 *
              _interval(tumble, 0.16, 0.42, Curves.easeInOutCubic) *
              (1 - _interval(tumble, 0.76, 1, Curves.easeOutBack))
        : 0.0;

    final digitStyle = TextStyle(
      fontSize: widget.boxHeight * 0.44,
      fontWeight: FontWeight.w700,
      color: widget.headingTextColor,
    ).merge(widget.textStyle);

    return Transform.rotate(
      angle: tip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < n; i++)
            _buildSlot(i, boxWidth, text, digitStyle, i == focusIndex),
          if (_isKey && leaving)
            Positioned.fill(
              child: CustomPaint(
                painter: _SlingshotBallPainter(
                  t: tumble,
                  count: math.min(_tumbleValue.length, n),
                  boxWidth: boxWidth,
                  spacing: widget.spacing,
                  color: widget.errorColor,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSlot(
    int i,
    double boxWidth,
    String text,
    TextStyle digitStyle,
    bool focused,
  ) {
    final tumble = _tumble.value;
    final rise = _interval(_digitT(i), 0, 0.34, Curves.easeOutCubic);

    var char = i < text.length ? text[i] : '';
    var opacity = rise;
    var scale = 1.0;
    var dy = widget.boxHeight * 0.28 * (1 - rise);
    var lift = 0.0;
    var toneT = _tint.value;

    if (tumble > 0) {
      final back = _interval(tumble, 0.88, 1);
      if (back == 0) {
        final out = _interval(tumble, i * 0.03, i * 0.03 + 0.14);
        char = i < _tumbleValue.length ? _tumbleValue[i] : '';
        opacity = 1 - out;
        // The key's digits shrink into balls; the avatar's sink away.
        scale = _isKey ? 1 - 0.7 * out : 1;
        dy = _isKey ? 0 : widget.boxHeight * 0.25 * out;
      } else {
        opacity = back;
        dy = 0;
      }
    } else if (_matched && _verdict.value > 0) {
      final wave = _interval(
        _verdict.value,
        0.08 + i * 0.045,
        0.28 + i * 0.045,
      );
      toneT = wave * _tint.value;
      lift = -6 * math.sin(wave * math.pi);
    }

    return Positioned(
      key: ValueKey(i),
      left: i * (boxWidth + widget.spacing),
      top: lift,
      child: SlingshotOtpSlot(
        char: char,
        width: boxWidth,
        height: widget.boxHeight,
        borderRadius: widget.borderRadius,
        backgroundColor: widget.slotBackgroundColor,
        activeBorderColor: widget.slingColor,
        textStyle: digitStyle,
        isFocused: focused,
        tone: _verdictColor,
        toneT: toneT,
        digitOpacity: opacity,
        digitScale: scale,
        digitDy: dy,
      ),
    );
  }

  // ── stage ──────────────────────────────────────────────────────────────────

  Color get _verdictColor => _matched ? widget.successColor : widget.errorColor;

  /// Bright dot running up the aim line: once per digit, endlessly while the
  /// sling is held.
  double get _aimPulse {
    if (_phase == _SlingPhase.charging) return _loop.value;
    for (var i = widget.length - 1; i >= 0; i--) {
      if (_digits[i].status == AnimationStatus.forward && _digitT(i) > 0) {
        return _digitT(i);
      }
    }
    return 0;
  }

  Widget _buildStage(
    Size size,
    double wipe,
    double firstSlotX,
    double slotStep,
  ) {
    final rig = _rig;
    final targetColor = Color.lerp(
      widget.slingColor,
      _verdictColor,
      _tint.value,
    )!;
    final verdict = _verdict.value;
    final flying = _phase == _SlingPhase.flying;
    final streak = flying ? math.sin(_flight.value * math.pi) : 0.0;
    final waiting = _phase == _SlingPhase.waiting ? _loop.value : null;
    final judging = _verdict.status != AnimationStatus.reverse;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: 1 - _interval(wipe, 0, 0.55),
            child: RepaintBoundary(
              child: CustomPaint(
                painter: SlingshotBandPainter(
                  rig: rig,
                  pouchY: _pouchY,
                  color: widget.slingColor,
                  foreground: false,
                ),
                foregroundPainter: SlingshotAimPainter(
                  rig: rig,
                  payloadY: _payloadY,
                  pulse: _aimPulse,
                  streak: streak,
                  color: widget.slingColor,
                ),
              ),
            ),
          ),
        ),
        if (_isKey)
          ..._buildKeyTarget(rig, targetColor, waiting)
        else
          Positioned.fill(
            child: CustomPaint(
              painter: SlingshotPortalPainter(
                rig: rig,
                openness: _pull.value,
                color: targetColor,
                crossT: _matched
                    ? 0
                    : _interval(verdict, 0.3, 0.42) * _tint.value,
                spin: waiting,
                burstT: wipe,
              ),
            ),
          ),
        if (judging && verdict > 0 && verdict < 1)
          Positioned.fill(
            child: CustomPaint(
              painter: SlingshotBurstPainter(
                rig: rig,
                t: _interval(verdict, 0, 0.62),
                color: _verdictColor,
                accentColor: _matched ? widget.keyColor : widget.errorColor,
                startRadius: _isKey ? 58 : 36,
                endRadius: _isKey ? 120 : (_matched ? 260 : 72),
              ),
            ),
          ),
        if (_isKey) ...[
          Positioned.fill(child: _buildPouch(rig, wipe)),
          Positioned.fill(
            child: CustomPaint(
              painter: _SlingshotOrbPainter(
                rig: rig,
                progress: [
                  for (var i = 0; i < widget.length; i++)
                    _digits[i].status == AnimationStatus.forward
                        ? _digitT(i) / 0.4
                        : 0,
                ],
                tipY: _payloadY,
                firstSlotX: firstSlotX,
                slotStep: slotStep,
                color: widget.slingColor,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPouch(SlingshotRig rig, double wipe) {
    return Opacity(
      opacity: 1 - _interval(wipe, 0, 0.55),
      child: CustomPaint(
        painter: SlingshotBandPainter(
          rig: rig,
          pouchY: _pouchY,
          color: widget.slingColor,
          foreground: true,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }

  List<Widget> _buildKeyTarget(
    SlingshotRig rig,
    Color targetColor,
    double? waiting,
  ) {
    final n = widget.length;
    final verdict = _verdict.value;
    final cuts = [
      for (var i = 0; i < n; i++)
        _interval(_digitT(i), 0.4, 0.56, Curves.easeOut),
    ];
    final profile = SlingshotKeyProfile([
      for (var i = 0; i < n; i++)
        cuts[i] *
            SlingshotKeyProfile.depthFor(int.tryParse(_digitLabels[i]) ?? 5),
    ]);

    // The lock jumps as it opens, and rattles while it refuses.
    final jump = _matched
        ? -6 * math.sin(_interval(verdict, 0, 0.14) * math.pi)
        : 0.0;
    final jam = _interval(verdict, 0, 0.3);
    final rattle = _matched ? 0.0 : 3 * math.sin(jam * math.pi * 7) * (1 - jam);
    final inside =
        _phase == _SlingPhase.success ||
        (_phase == _SlingPhase.rejecting && _flight.value > 0);
    final returning = _returnFrom > 0 ? _return.value : 0.0;

    return [
      Positioned.fill(
        child: Transform.translate(
          offset: Offset(rattle, jump),
          child: CustomPaint(
            painter: SlingshotLockPainter(
              rig: rig,
              color: targetColor,
              lights: cuts,
              keyTipY: _payloadY,
              profile: profile,
              pinColor: _verdictColor,
              matched: _matched,
              verdictT: inside
                  ? _interval(verdict, 0, 0.12)
                  : 1 - _interval(returning > 0 ? returning : 1, 0, 0.3),
              openT: _matched
                  ? _interval(verdict, 0.14, 0.36, Curves.easeOutBack)
                  : 0,
              jiggle: waiting,
            ),
          ),
        ),
      ),
      Positioned.fill(
        child: Transform.translate(
          offset: Offset(inside ? rattle : 0, inside ? jump : 0),
          child: CustomPaint(
            painter: SlingshotKeyPainter(
              rig: rig,
              tipY: _payloadY,
              angle:
                  0.09 *
                  math.sin(returning * math.pi * 5) *
                  _interval(returning, 0.3, 0.5) *
                  (1 - returning),
              profile: profile,
              labels: _digitLabels,
              labelOpacity: _phase == _SlingPhase.aiming && _returnFrom == 0
                  ? 1
                  : _phase == _SlingPhase.charging
                  ? 1 - _charge.value
                  : 0,
              sparks: [
                for (var i = 0; i < n; i++)
                  _digits[i].status == AnimationStatus.forward
                      ? _interval(_digitT(i), 0.38, 1)
                      : 0,
              ],
              color: widget.keyColor,
              labelColor: widget.bodyTextColor,
              labelStyle: DefaultTextStyle.of(
                context,
              ).style.merge(widget.textStyle),
            ),
          ),
        ),
      ),
    ];
  }

  // ── avatar ─────────────────────────────────────────────────────────────────

  List<Widget> _buildAvatarLayer(double width, double height, double wipe) {
    final rig = _rig;
    final unit = rig.scaleFor(Size(width, widget.stageHeight));
    final verdict = _verdict.value;
    final size = 68 * unit;
    final away = _away;

    // Squeezed by the speed, then a little smaller inside the portal.
    final speed = _phase == _SlingPhase.flying
        ? math.sin(_flight.value * math.pi)
        : 0.0;
    var scaleX =
        lerpDouble(1, 0.82, away.clamp(0.0, 1.0))! * (1 - 0.16 * speed);
    var scaleY =
        lerpDouble(1, 0.82, away.clamp(0.0, 1.0))! * (1 + 0.26 * speed);

    var center = Offset(width / 2, _payloadY * unit);
    var angle = 0.0;

    if (_returnFrom > 0) {
      final t = _return.value;
      angle = 2 * math.pi * Curves.easeOut.transform(t);
      center += Offset(math.sin(t * math.pi) * 10 * unit, 0);
    } else if (!_matched && _phase == _SlingPhase.rejecting) {
      // Flattened against a portal that did not open.
      final squash = math.sin(_interval(verdict, 0, 0.18) * math.pi);
      scaleX *= 1 + 0.3 * squash;
      scaleY *= 1 - 0.4 * squash;
    }

    final accepted = _matched && verdict > 0;
    final profile = widget.profile;
    final cardWidth = math.min(width, 340.0);
    final cardLeft = (width - cardWidth) / 2;
    final cardTop = height * 0.24;
    final cardT = accepted
        ? _interval(verdict, 0.24, 0.5, Curves.easeOutCubic)
        : 0.0;
    final landT = accepted
        ? _interval(verdict, 0.36, 0.64, Curves.easeInOutCubic)
        : 0.0;

    if (landT > 0) {
      final seat = profile == null
          ? Offset(width / 2, height * 0.36)
          : Offset(cardLeft, cardTop) +
                const Offset(
                  SlingshotProfileCard.padding +
                      SlingshotProfileCard.avatarSize / 2,
                  SlingshotProfileCard.padding +
                      SlingshotProfileCard.avatarSize / 2,
                );
      final scale =
          (profile == null ? 96.0 : SlingshotProfileCard.avatarSize) / size;
      center = Offset.lerp(center, seat, landT)!;
      scaleX = lerpDouble(scaleX, scale, landT)!;
      scaleY = lerpDouble(scaleY, scale, landT)!;
    }

    final ringT = accepted ? _interval(verdict, 0.6, 0.76) : 0.0;

    return [
      if (accepted && _phase == _SlingPhase.success)
        Positioned(
          left: cardLeft,
          top: profile == null
              ? height * 0.36 + 64
              : cardTop + 24 * (1 - cardT),
          width: cardWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (profile != null) ...[
                Opacity(
                  opacity: cardT,
                  child: SizedBox(
                    width: cardWidth,
                    child: SlingshotProfileCard(
                      profile: profile,
                      backgroundColor: widget.profileCardColor,
                      headingColor: widget.headingTextColor,
                      bodyColor: widget.bodyTextColor,
                      nameOpacity: _interval(verdict, 0.54, 0.7),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              _buildPill(),
            ],
          ),
        ),
      Positioned(
        left: center.dx - size / 2,
        top: center.dy - size / 2,
        width: size,
        height: size,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.rotationZ(angle)
            ..multiply(Matrix4.diagonal3Values(scaleX, scaleY, 1)),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  width: 2.4,
                  color: Color.lerp(Colors.white, widget.successColor, ringT)!,
                ),
              ),
              child: ClipOval(
                child:
                    widget.avatar ??
                    SlingshotDefaultAvatar(color: widget.keyColor),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 0,
        top: 0,
        width: width,
        height: widget.stageHeight,
        child: _buildPouch(rig, wipe),
      ),
    ];
  }
}

/// The spark that carries each digit from its slot up to the blade.
class _SlingshotOrbPainter extends CustomPainter {
  final SlingshotRig rig;
  final List<double> progress;
  final double tipY;
  final double firstSlotX;
  final double slotStep;
  final Color color;

  const _SlingshotOrbPainter({
    required this.rig,
    required this.progress,
    required this.tipY,
    required this.firstSlotX,
    required this.slotStep,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final unit = rig.scaleFor(size);
    for (var i = 0; i < progress.length; i++) {
      final t = progress[i];
      if (t <= 0 || t >= 1.25) continue;
      final start = Offset(firstSlotX + i * slotStep, size.height + 14);
      final end = Offset(
        size.width / 2 + SlingshotKeyProfile.bladeHalf * unit,
        (tipY + SlingshotKeyProfile.notchOffset(i, progress.length)) * unit,
      );
      final bend = Offset(
        lerpDouble(start.dx, end.dx, 0.25)!,
        lerpDouble(start.dy, end.dy, 0.65)!,
      );
      // Six dots on the same arc, each a step behind the one before.
      for (var d = 0; d < 6; d++) {
        final local = t - d * 0.055;
        if (local <= 0 || local >= 1) continue;
        final u = Curves.easeIn.transform(local);
        final at =
            start * ((1 - u) * (1 - u)) +
            bend * (2 * u * (1 - u)) +
            end * (u * u);
        canvas.drawCircle(
          at,
          2.8 - d * 0.38,
          Paint()..color = color.withValues(alpha: 1 - d * 0.15),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SlingshotOrbPainter oldDelegate) => true;
}

/// Rejected digits rolling down the tipped row and off its end.
class _SlingshotBallPainter extends CustomPainter {
  final double t;
  final int count;
  final double boxWidth;
  final double spacing;
  final Color color;

  const _SlingshotBallPainter({
    required this.t,
    required this.count,
    required this.boxWidth,
    required this.spacing,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < count; i++) {
      final grow = ((t - i * 0.03 - 0.06) / 0.1).clamp(0.0, 1.0);
      if (grow <= 0) continue;
      final roll = ((t - 0.28 - (count - 1 - i) * 0.012) / 0.52).clamp(
        0.0,
        1.0,
      );
      final x =
          boxWidth / 2 +
          i * (boxWidth + spacing) +
          roll * roll * (size.width + boxWidth);
      final over = math.max(0.0, x - size.width);
      final fade = (1 - over / 60).clamp(0.0, 1.0);
      if (fade <= 0) continue;
      final center = Offset(x, size.height / 2 + over * over / 45);
      const radius = 5.2;
      canvas.drawCircle(
        center,
        radius * grow,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.4),
            colors: [
              slingshotTint(color, 0.35).withValues(alpha: fade),
              slingshotShade(color, 0.15).withValues(alpha: fade),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(_SlingshotBallPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.count != count ||
      oldDelegate.color != color;
}
