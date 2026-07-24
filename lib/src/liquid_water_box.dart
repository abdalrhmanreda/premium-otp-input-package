import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// A premium, individual OTP slot box designed as a glass container filled with
/// animated wavy liquid, floating bubbles, and subtle light reflections.
class LiquidWaterBox extends StatefulWidget {
  /// The character value of this digit (empty if not entered).
  final String char;

  /// Whether this box currently has input focus.
  final bool isFocused;

  /// Whether the verification succeeded.
  final bool isSuccess;

  /// Whether the verification failed.
  final bool isError;

  /// Whether the verification is in progress.
  final bool isVerifying;

  /// Height of the box.
  final double boxHeight;

  /// Width of the box.
  final double boxWidth;

  /// Border radius of the box.
  final BorderRadius borderRadius;

  /// The active highlight border color.
  final Color activeBorderColor;

  /// The inactive border color.
  final Color inactiveBorderColor;

  /// The success accent color.
  final Color successColor;

  /// The error accent color.
  final Color errorColor;

  /// The background fill color of the empty glass container.
  final Color boxBackgroundColor;

  /// Text style for the digit.
  final TextStyle? textStyle;

  /// Creates a [LiquidWaterBox] widget.
  const LiquidWaterBox({
    super.key,
    required this.char,
    required this.isFocused,
    required this.isSuccess,
    required this.isError,
    required this.isVerifying,
    required this.boxHeight,
    required this.boxWidth,
    required this.borderRadius,
    required this.activeBorderColor,
    required this.inactiveBorderColor,
    required this.successColor,
    required this.errorColor,
    this.boxBackgroundColor = const Color(0xFF1E293B),
    this.textStyle,
  });

  @override
  State<LiquidWaterBox> createState() => _LiquidWaterBoxState();
}

class _LiquidWaterBoxState extends State<LiquidWaterBox>
    with TickerProviderStateMixin {
  late AnimationController _waveController;
  late AnimationController _popController;
  late AnimationController _successController;
  late AnimationController _errorController;
  late AnimationController _waterLevelController;

  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _waterLevelAnimation;

  late List<_Bubble> _bubbles;
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();

    // Loop wave animation continuously (only if not already successful)
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    if (!widget.isSuccess) {
      _waveController.repeat();
    }

    // Scale pop animation when character is entered
    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 270),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.15)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 55.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.15, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 45.0,
      ),
    ]).animate(_popController);

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _popController,
        // The character fades and scales in during the last 60% of the animation,
        // giving time for the liquid level to rise first!
        curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
      ),
    );

    // Dynamic water level controller (fills from 1.0 (empty) to 0.25 (75% full))
    _waterLevelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );

    // begin (1.08) keeps the surface just below the box so an empty box shows
    // no liquid; end (0.25) fills to ~75% height.
    _waterLevelAnimation = Tween<double>(begin: 1.08, end: 0.25).animate(
      CurvedAnimation(
        parent: _waterLevelController,
        curve: Curves.easeOutCubic,
      ),
    );

    if (widget.char.isNotEmpty) {
      _waterLevelController.value = 1.0;
    }

    // Color transition controllers
    _successController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    if (widget.isSuccess) {
      _successController.value = 1.0;
    }

    _errorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    if (widget.isError) {
      _errorController.value = 1.0;
    }

    // Initialize 6 random floating bubbles
    _bubbles = List.generate(6, (index) {
      return _createRandomBubble(isInitial: true);
    });

    _waveController.addListener(_updateBubbles);
    
    if (widget.char.isNotEmpty) {
      _popController.value = 1.0;
    }
  }

  _Bubble _createRandomBubble({bool isInitial = false}) {
    final radius = _random.nextDouble() * 1.8 + 1.2; // 1.2px to 3.0px
    final speed = _random.nextDouble() * 0.5 + 0.35; // rising speed
    final opacity = _random.nextDouble() * 0.45 + 0.15; // semi-transparent
    final x = _random.nextDouble();

    // Distribute y position randomly across height if initial; start at bottom if new
    final startY = isInitial
        ? _random.nextDouble() * (widget.boxHeight * 0.65) + (widget.boxHeight * 0.3)
        : widget.boxHeight;

    return _Bubble(
      x: x,
      y: startY,
      radius: radius,
      speed: speed,
      opacity: opacity,
    );
  }

  void _updateBubbles() {
    if (!mounted) return;
    // Skip bubble updates when empty to optimize CPU usage
    if (widget.char.isEmpty && _waterLevelAnimation.value >= 0.94) {
      return;
    }
    setState(() {
      final waterSurfaceY = widget.boxHeight * _waterLevelAnimation.value;
      final speedMultiplier = widget.isVerifying ? 2.5 : 1.0;
      for (var i = 0; i < _bubbles.length; i++) {
        final b = _bubbles[i];
        b.y -= b.speed * speedMultiplier;

        // Reset bubble if it rises above the wave line
        if (b.y < waterSurfaceY - 4) {
          _bubbles[i] = _createRandomBubble();
        }
      }
    });
  }

  void _agitateBubbles() {
    // Make wave turbulent and push bubbles down to create a "splash" visual effect
    for (final b in _bubbles) {
      b.y = math.min(widget.boxHeight, b.y + _random.nextDouble() * 15);
      b.speed = b.speed * 1.4; // accelerate
    }
  }

  @override
  void didUpdateWidget(covariant LiquidWaterBox oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.char != oldWidget.char && widget.char.isNotEmpty) {
      _popController.forward(from: 0.0);
      _waterLevelController.forward(from: 0.0);
      _agitateBubbles();
    } else if (widget.char.isEmpty && oldWidget.char.isNotEmpty) {
      _popController.reset();
      _waterLevelController.reverse();
    }

    if (widget.isSuccess != oldWidget.isSuccess) {
      if (widget.isSuccess) {
        _successController.forward();
        _waveController.stop(); // Stop wave animation on success to allow tests to settle
      } else {
        _successController.reverse();
        _waveController.repeat();
      }
    }

    if (widget.isError != oldWidget.isError) {
      if (widget.isError) {
        _errorController.forward();
      } else {
        _errorController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _waveController.removeListener(_updateBubbles);
    _waveController.dispose();
    _popController.dispose();
    _successController.dispose();
    _errorController.dispose();
    _waterLevelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 1. Calculate color interpolation based on success and error states
    Color borderBaseColor =
        widget.isFocused ? widget.activeBorderColor : widget.inactiveBorderColor;

    Color targetBorderColor = Color.lerp(
      borderBaseColor,
      widget.successColor,
      _successController.value,
    )!;

    targetBorderColor = Color.lerp(
      targetBorderColor,
      widget.errorColor,
      _errorController.value,
    )!;

    // Ocean Blue default liquid
    final Color blueTop = const Color(0xFF2E90FA);
    final Color blueBottom = const Color(0xFF0745A3);

    // Green success liquid
    final Color greenTop = widget.successColor.withValues(alpha: 0.85);
    final Color greenBottom = widget.successColor;

    // Red error liquid
    final Color redTop = widget.errorColor.withValues(alpha: 0.85);
    final Color redBottom = widget.errorColor;

    // Smooth color gradients lerping
    Color liquidTop = Color.lerp(blueTop, greenTop, _successController.value)!;
    liquidTop = Color.lerp(liquidTop, redTop, _errorController.value)!;

    Color liquidBottom = Color.lerp(blueBottom, greenBottom, _successController.value)!;
    liquidBottom = Color.lerp(liquidBottom, redBottom, _errorController.value)!;

    // 2. Active glow shadow / Pulsing shadow during verification / Success shadow
    List<BoxShadow>? targetShadow;
    if ((widget.isFocused || widget.isVerifying) && !widget.isSuccess && !widget.isError) {
      final pulse = widget.isVerifying
          ? (0.5 + 0.5 * math.sin(_waveController.value * 2 * math.pi))
          : 0.0;
      targetShadow = [
        BoxShadow(
          color: widget.activeBorderColor.withValues(alpha: 0.35),
          blurRadius: 12 + pulse * 6,
          spreadRadius: 1 + pulse * 2,
        ),
      ];
    } else if (widget.isSuccess) {
      targetShadow = [
        BoxShadow(
          color: widget.successColor.withValues(alpha: 0.25),
          blurRadius: 14,
          spreadRadius: 1,
        ),
      ];
    }

    // 3. Dynamic Wave Amplitude based on keypress pop agitation
    double waveAmplitude = 3.5;
    if (_popController.isAnimating) {
      // Create a temporary wave burst using a sine wave curve
      waveAmplitude = 3.5 + math.sin(_popController.value * math.pi) * 5.0;
    }

    final double digitOpacity = _popController.isAnimating
        ? _fadeAnimation.value
        : (widget.char.isNotEmpty ? 1.0 : 0.0);

    // 4. Sloshing angle (slant) during loading/verification state
    final double slant = widget.isVerifying
        ? (math.sin(_waveController.value * 2 * math.pi) * 0.35)
        : 0.0;

    return AnimatedBuilder(
      animation: Listenable.merge([
        _waveController,
        _popController,
        _successController,
        _errorController,
        _waterLevelController,
      ]),
      builder: (context, child) {
        final scale = _popController.isAnimating ? _scaleAnimation.value : 1.0;

        return Transform.scale(
          scale: scale,
          child: Container(
            width: widget.boxWidth,
            height: widget.boxHeight,
            decoration: BoxDecoration(
              borderRadius: widget.borderRadius,
              boxShadow: targetShadow,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Custom Paint drawing the wavy water background, bubbles, and glossy reflections
                Positioned.fill(
                  child: CustomPaint(
                    painter: _LiquidWaterPainter(
                      wavePhase: _waveController.value * 2 * math.pi,
                      waveAmplitude: waveAmplitude,
                      waterLevel: _waterLevelAnimation.value,
                      bubbles: _bubbles,
                      liquidColorTop: liquidTop,
                      liquidColorBottom: liquidBottom,
                      borderColor: targetBorderColor,
                      borderRadius: widget.borderRadius,
                      boxBackgroundColor: widget.boxBackgroundColor,
                      slant: slant,
                    ),
                  ),
                ),

                // Idle placeholder dot shown while the box is empty
                if (widget.char.isEmpty)
                  Opacity(
                    opacity: (1.0 - digitOpacity).clamp(0.0, 1.0) *
                        (widget.isFocused ? 0.9 : 0.45),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: widget.isFocused
                            ? widget.activeBorderColor
                            : widget.inactiveBorderColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),

                // Center-positioned digit character
                Opacity(
                  opacity: digitOpacity,
                  child: Text(
                    widget.char,
                    style: widget.textStyle ??
                        GoogleFonts.outfit(
                          fontSize: widget.boxHeight * 0.375,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Bubble {
  double x; // 0.0 to 1.0 percentage of width
  double y; // current y coordinate in pixels
  double radius;
  double speed;
  double opacity;

  _Bubble({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.opacity,
  });
}

class _LiquidWaterPainter extends CustomPainter {
  final double wavePhase;
  final double waveAmplitude;
  final double waterLevel;
  final List<_Bubble> bubbles;
  final Color liquidColorTop;
  final Color liquidColorBottom;
  final Color borderColor;
  final BorderRadius borderRadius;
  final Color boxBackgroundColor;
  final double slant;

  _LiquidWaterPainter({
    required this.wavePhase,
    required this.waveAmplitude,
    required this.waterLevel,
    required this.bubbles,
    required this.liquidColorTop,
    required this.liquidColorBottom,
    required this.borderColor,
    required this.borderRadius,
    required this.boxBackgroundColor,
    required this.slant,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndCorners(
      rect,
      topLeft: borderRadius.topLeft,
      topRight: borderRadius.topRight,
      bottomLeft: borderRadius.bottomLeft,
      bottomRight: borderRadius.bottomRight,
    );

    // 1. Draw Beaker Container Background
    final bgPaint = Paint()
      ..color = boxBackgroundColor
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, bgPaint);

    // Clip liquid drawings inside the rounded container
    canvas.save();
    canvas.clipRRect(rrect);

    // 2. Draw Liquid Body with Sine Wave and Slant
    final waveHeight = size.height * waterLevel;
    final liquidPath = Path();
    liquidPath.moveTo(0, waveHeight + (0 - size.width / 2) * slant);

    final double frequency = 2 * math.pi / size.width;
    for (double x = 0; x <= size.width; x++) {
      final slantOffset = (x - size.width / 2) * slant;
      final y = waveHeight + math.sin(x * frequency + wavePhase) * waveAmplitude + slantOffset;
      liquidPath.lineTo(x, y);
    }
    liquidPath.lineTo(size.width, size.height);
    liquidPath.lineTo(0, size.height);
    liquidPath.close();

    final liquidPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [liquidColorTop, liquidColorBottom],
      ).createShader(
        Rect.fromLTRB(0, waveHeight - waveAmplitude - size.width * slant.abs(), size.width, size.height),
      )
      ..style = PaintingStyle.fill;

    canvas.drawPath(liquidPath, liquidPaint);

    // 3. Draw Rising Bubbles (Clipped by water surface)
    final bubblePaint = Paint()..style = PaintingStyle.fill;

    for (final bubble in bubbles) {
      final bubbleX = bubble.x * size.width;
      final bubbleY = bubble.y;

      final slantOffset = (bubbleX - size.width / 2) * slant;
      final waveYAtX =
          waveHeight + math.sin(bubbleX * frequency + wavePhase) * waveAmplitude + slantOffset;

      // Only draw bubbles if they are physically inside the liquid (below wave surface)
      if (bubbleY > waveYAtX + bubble.radius) {
        bubblePaint.color = Colors.white.withValues(alpha: bubble.opacity);
        canvas.drawCircle(Offset(bubbleX, bubbleY), bubble.radius, bubblePaint);
      }
    }

    // 4. Shiny Beaker Rim reflection / Glass highlight
    final highlightPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.18),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTRB(0, 0, size.width, size.height * 0.22))
      ..style = PaintingStyle.fill;

    final highlightPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.14)
      ..quadraticBezierTo(size.width * 0.5, size.height * 0.22, 0, size.height * 0.14)
      ..close();

    canvas.drawPath(highlightPath, highlightPaint);

    canvas.restore();

    // 5. Draw Beaker Container Border (Overlay on top of clipped region)
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRRect(rrect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _LiquidWaterPainter oldDelegate) {
    return oldDelegate.wavePhase != wavePhase ||
        oldDelegate.waveAmplitude != waveAmplitude ||
        oldDelegate.waterLevel != waterLevel ||
        oldDelegate.liquidColorTop != liquidColorTop ||
        oldDelegate.liquidColorBottom != liquidColorBottom ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.slant != slant ||
        oldDelegate.bubbles != bubbles;
  }
}
