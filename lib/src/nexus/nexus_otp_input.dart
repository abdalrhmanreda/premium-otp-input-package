import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../common/otp_digits_formatter.dart';
import '../common/otp_focus_keeper.dart';
import 'nexus_glow_painter.dart';
import 'nexus_otp_box.dart';

/// An OTP input whose nodes rearrange themselves into a lattice to verify.
///
/// The row is only the resting shape of the field. Once the code is in, the
/// nodes leave the line entirely:
///
/// * Typing — the accent glow travels to the node that is next in line, and
///   each digit drops in from above.
/// * [showLoadingAnimation] (verifying) — a pair of arcs chases itself around
///   every node while the code is checked.
/// * [isError] — the accent turns [errorColor] and the row shakes.
/// * [showSuccessAnimation] — the nodes break out of the row into a two-row
///   lattice, wires draw themselves between neighbours, and the whole figure
///   then collapses into one node that bursts into [successColor] shards
///   around a check mark.
///
/// Values written straight into [controller] — an SMS autofill, a paste, a
/// test — drive [onChanged] and [onCompleted] exactly like typed ones do.
class NexusOtpInput extends StatefulWidget {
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

  /// Height of a single node in the row.
  final double boxHeight;

  /// Horizontal gap between two nodes of the row.
  final double spacing;

  /// Corner radius of the nodes.
  final double borderRadius;

  /// Color of the glow, the lit borders and the caret.
  final Color accentColor;

  /// Fill color of the nodes.
  final Color boxBackgroundColor;

  /// Color of the resting hairline border.
  final Color borderColor;

  /// Color of the wires drawn between the lattice nodes.
  final Color linkColor;

  /// Color of the verified node, the shards and the check mark.
  final Color successColor;

  /// Color the accent turns to while [isError] is true.
  final Color errorColor;

  /// Style of the digits.
  final TextStyle? textStyle;

  /// Runs the arcs around every node while true.
  final bool showLoadingAnimation;

  /// Triggers the lattice finale when switched to true.
  final bool showSuccessAnimation;

  /// Turns the accent red and shakes the row when switched to true.
  final bool isError;

  /// Whether the caret is drawn in the active node.
  final bool showCaret;

  /// Whether the wires between the lattice nodes are drawn.
  final bool showLinks;

  /// Number of shards thrown by the verified burst.
  final int particleCount;

  /// Edge length of a lattice node, as a fraction of [boxHeight]. Together
  /// with [latticeGapScale] it decides how much taller the field grows while
  /// the lattice is up.
  final double latticeNodeScale;

  /// Gap between two lattice nodes, as a fraction of the node size.
  final double latticeGapScale;

  /// Called once the lattice finale finishes playing.
  final VoidCallback? onSuccessAnimationCompleted;

  /// Creates a [NexusOtpInput].
  const NexusOtpInput({
    super.key,
    this.length = 4,
    this.onChanged,
    this.onCompleted,
    this.controller,
    this.focusNode,
    this.restoreOnResume = true,
    this.boxHeight = 66.0,
    this.spacing = 14.0,
    this.borderRadius = 18.0,
    this.accentColor = const Color(0xFFFF453A),
    this.boxBackgroundColor = const Color(0xFF1F1F22),
    this.borderColor = const Color(0xFF34343A),
    this.linkColor = const Color(0xFF52525B),
    this.successColor = const Color(0xFF3DDC84),
    this.errorColor = const Color(0xFFFF453A),
    this.textStyle,
    this.showLoadingAnimation = false,
    this.showSuccessAnimation = false,
    this.isError = false,
    this.showCaret = true,
    this.showLinks = true,
    this.particleCount = 26,
    this.latticeNodeScale = 0.62,
    this.latticeGapScale = 0.5,
    this.onSuccessAnimationCompleted,
  });

  @override
  State<NexusOtpInput> createState() => _NexusOtpInputState();
}

class _NexusOtpInputState extends State<NexusOtpInput>
    with TickerProviderStateMixin {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  late OtpFocusKeeper _focusKeeper;
  bool _isFocused = false;

  /// Last value the callbacks were fired for, so a rebuild never fires twice.
  late String _lastValue;

  /// Break out of the row, wire the lattice, collapse, draw the check.
  late AnimationController _finale;

  /// The shards thrown out when the lattice collapses.
  late AnimationController _burst;

  /// Breathing of the verified node once the finale is done.
  late AnimationController _pulse;

  /// Horizontal shake played when [NexusOtpInput.isError] turns true.
  late AnimationController _shake;

  /// Smoothly expands row into 2x2 neural grid with wires during loading verification.
  late AnimationController _loadingCtrl;

  late final List<NexusParticle> _particles =
      NexusParticle.spread(widget.particleCount);

  /// Fraction of the finale at which the shards are thrown.
  static const double _burstAt = 0.55;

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

    _finale = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )
      ..addStatusListener(_onFinaleStatus)
      ..addListener(_maybeBurst);

    _burst = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    _loadingCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    if (widget.showLoadingAnimation) {
      _loadingCtrl.value = 1.0;
    }

    if (widget.showSuccessAnimation) {
      _finale.value = 1.0;
      _burst.value = 1.0;
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant NexusOtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.showLoadingAnimation && !oldWidget.showLoadingAnimation) {
      _loadingCtrl.forward();
    } else if (!widget.showLoadingAnimation && oldWidget.showLoadingAnimation) {
      _loadingCtrl.reverse();
    }

    if (widget.showSuccessAnimation && !oldWidget.showSuccessAnimation) {
      _focusNode.unfocus();
      _burst.reset();
      _finale.forward(from: 0.0);
    } else if (!widget.showSuccessAnimation && oldWidget.showSuccessAnimation) {
      _finale.reset();
      _burst.reset();
      _pulse.stop();
      _pulse.reset();
    }

    if (widget.isError && !oldWidget.isError) {
      _shake.forward(from: 0.0);
      if (widget.showLoadingAnimation) {
        _loadingCtrl.reverse();
      }
    }
  }

  @override
  void dispose() {
    _focusKeeper.detach();
    _focusNode.removeListener(_onFocusChange);
    _controller.removeListener(_onTextChange);
    _finale.dispose();
    _burst.dispose();
    _pulse.dispose();
    _shake.dispose();
    _loadingCtrl.dispose();
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  /// The shards are thrown the moment the lattice finishes collapsing.
  void _maybeBurst() {
    if (_finale.value >= _burstAt &&
        _burst.status == AnimationStatus.dismissed &&
        _finale.status == AnimationStatus.forward) {
      _burst.forward(from: 0.0);
    }
  }

  void _onFinaleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _pulse.repeat(reverse: true);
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

  /// Maps the timeline value [t] onto a 0..1 progress inside
  /// [start]..[end], shaped by [curve].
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

  Color get _accent => widget.isError ? widget.errorColor : widget.accentColor;

  /// A code is being checked or has been accepted. Another one must not get in
  /// before the caller is done with it.
  bool get _isLocked =>
      widget.showLoadingAnimation || widget.showSuccessAnimation;

  @override
  Widget build(BuildContext context) {
    final text = _controller.text;
    final activeIndex = text.length.clamp(0, widget.length - 1);
    final isFull = text.length == widget.length;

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
              return AnimatedBuilder(
                animation: Listenable.merge(
                  [_finale, _burst, _pulse, _shake, _loadingCtrl],
                ),
                builder: (context, _) {
                  return _buildStage(
                    constraints.maxWidth,
                    text,
                    activeIndex,
                    isFull,
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStage(
    double totalWidth,
    String text,
    int activeIndex,
    bool isFull,
  ) {
    final n = widget.length;
    final boxWidth = (totalWidth - (n - 1) * widget.spacing) / n;

    // The lattice: two rows deep, filled column by column, so the digits keep
    // reading left to right once they have left the line.
    final node = math.min(
      boxWidth,
      widget.boxHeight * widget.latticeNodeScale,
    );
    final gap = node * widget.latticeGapScale;
    final cols = (n / 2).ceil();
    final rows = n > 1 ? 2 : 1;
    final latticeWidth = cols * node + (cols - 1) * gap;
    final latticeHeight = rows * node + (rows - 1) * gap;

    final f = _finale.value;
    final l = _loadingCtrl.value;

    final double spread;
    final double wire;
    final double collapse;
    final double coreT;
    final double checkT;
    final double lit;

    if (f > 0) {
      spread = 1.0;
      wire = (1.0 - _phase(f, 0.40, 0.58)).clamp(0.0, 1.0);
      collapse = _phase(f, 0.20, 0.60, Curves.easeInCubic);
      coreT = _phase(f, 0.45, 0.70, Curves.easeOutBack);
      checkT = _phase(f, 0.65, 1.0, Curves.easeOut);
      lit = 1.0;
    } else {
      spread = Curves.easeInOutCubic.transform(l);
      wire = Curves.easeInOut.transform(l);
      collapse = 0.0;
      coreT = 0.0;
      checkT = 0.0;
      lit = l;
    }
    final breathe = 1.0 + 0.03 * _pulse.value;

    // The stage opens up to hold the lattice and closes again as it collapses,
    // so the field ends the flow at the height it started at.
    final open = spread * (1 - collapse);
    final stageHeight =
        widget.boxHeight + (latticeHeight - widget.boxHeight) * open;
    final centerX = totalWidth / 2;
    final centerY = stageHeight / 2;
    final coreSize = math.min(boxWidth, widget.boxHeight);

    final centers = <Offset>[];
    final children = <Widget>[];

    for (int i = 0; i < n; i++) {
      final col = i ~/ 2;
      final row = n > 1 ? i % 2 : 0;

      final rest = Offset(
        i * (boxWidth + widget.spacing) + boxWidth / 2,
        centerY,
      );
      final cell = Offset(
        centerX - latticeWidth / 2 + col * (node + gap) + node / 2,
        centerY - latticeHeight / 2 + row * (node + gap) + node / 2,
      );

      final placed = Offset.lerp(rest, cell, spread)!;
      final center = Offset.lerp(placed, Offset(centerX, centerY), collapse)!;
      centers.add(center);

      final width = boxWidth + (node - boxWidth) * spread;
      final height = widget.boxHeight + (node - widget.boxHeight) * spread;
      // A caller-supplied style has a fixed size, so it has to be scaled down
      // by hand as the node shrinks into the lattice.
      final style = widget.textStyle?.copyWith(
        fontSize: (widget.textStyle!.fontSize ?? widget.boxHeight * 0.42) *
            (height / widget.boxHeight),
      );
      final scale = 1.0 - 0.5 * collapse;
      final opacity = (1.0 - _phase(f, 0.60, 0.72)).clamp(0.0, 1.0);
      if (opacity <= 0.0) continue;

      children.add(
        Positioned(
          left: center.dx - width / 2,
          top: center.dy - height / 2,
          width: width,
          height: height,
          child: Transform.scale(
            scale: scale,
            child: Opacity(
              opacity: opacity,
              child: NexusOtpBox(
                key: ValueKey('nexus_box_$i'),
                char: i < text.length ? text[i] : '',
                isActive: _isCelebrating
                    ? lit > 0.5
                    : (_isFocused && i == activeIndex && !isFull),
                width: width,
                height: height,
                borderRadius: widget.borderRadius,
                backgroundColor: widget.boxBackgroundColor,
                borderColor: widget.borderColor,
                accentColor: _accent,
                textStyle: style,
                isVerifying: widget.showLoadingAnimation,
                showCaret: widget.showCaret,
              ),
            ),
          ),
        ),
      );
    }

    // Wires are hung off the live node centres, so they stay attached while
    // the lattice drifts and collapses.
    if (widget.showLinks && wire > 0) {
      final edges = _edges(n);
      final links = <NexusLink>[];
      for (int e = 0; e < edges.length; e++) {
        final start = e / (edges.length + 1);
        final progress = _phase(wire, start, start + 0.45, Curves.easeOutCubic);
        if (progress <= 0) continue;
        links.add(
          NexusLink(
            from: centers[edges[e][0]],
            to: centers[edges[e][1]],
            progress: progress,
          ),
        );
      }

      children.insert(
        0,
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: NexusLinkPainter(
                links: links,
                color: widget.linkColor,
                accentColor: _accent,
                opacity: 1.0 - collapse,
              ),
            ),
          ),
        ),
      );
    }

    if (_burst.value > 0) {
      children.add(
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: NexusBurstPainter(
                particles: _particles,
                progress: _burst.value,
                color: widget.successColor,
                ringProgress: _phase(_burst.value, 0.0, 0.6),
                ringRadius: widget.borderRadius,
                coreSize: coreSize,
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
          top: centerY - coreSize / 2,
          width: coreSize,
          height: coreSize,
          child: Transform.scale(
            scale: coreT * breathe,
            child: CustomPaint(
              painter: NexusNodePainter(
                borderRadius: widget.borderRadius,
                fillColor: widget.boxBackgroundColor,
                borderColor: widget.successColor,
                accentColor: widget.successColor,
                borderWidth: 1.6,
                glow: 0.55 + 0.45 * _pulse.value,
              ),
              child: CustomPaint(
                painter: NexusCheckPainter(
                  progress: checkT,
                  color: widget.successColor,
                  strokeWidth: coreSize * 0.055,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final shakeT = _shake.value;
    final dx = shakeT == 0.0 || shakeT == 1.0
        ? 0.0
        : math.sin(shakeT * 3 * 2 * math.pi) * (1 - shakeT) * 8.0;

    return Transform.translate(
      offset: Offset(dx, 0),
      child: SizedBox(
        width: totalWidth,
        height: stageHeight,
        child: Stack(clipBehavior: Clip.none, children: children),
      ),
    );
  }

  /// Pairs of node indices the lattice wires together: the two nodes of a
  /// column first, then each node to its neighbour in the next column.
  List<List<int>> _edges(int n) {
    final edges = <List<int>>[];
    for (int col = 0; col * 2 < n; col++) {
      final top = col * 2;
      final bottom = top + 1;
      if (bottom < n) edges.add([top, bottom]);
      if (top + 2 < n) edges.add([top, top + 2]);
      if (bottom + 2 < n) edges.add([bottom, bottom + 2]);
    }
    return edges;
  }
}
