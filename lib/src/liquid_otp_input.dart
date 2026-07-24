import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'border_loading_painter.dart';
import 'liquid_water_box.dart';

/// A premium OTP/PIN input widget featuring the "Liquid Animation" style.
///
/// It coordinates micro-animations for individual digits, showing a scale pop
/// and blue glow on input, and smoothly interpolates to green upon successful verification.
class LiquidOtpInput extends StatefulWidget {
  /// The number of OTP/PIN input boxes (digits).
  final int length;

  /// Callback triggered whenever the entered text changes.
  final ValueChanged<String>? onChanged;

  /// Callback triggered when all input boxes are filled.
  final ValueChanged<String>? onCompleted;

  /// Switches the widget to a completed success state with color interpolation.
  final bool isSuccess;

  /// Highlights the input boxes with the [errorColor] border.
  final bool isError;

  /// Triggers the active loading border progress indicator during verification.
  final bool isVerifying;

  /// Optional text controller to manage the input text.
  final TextEditingController? controller;

  /// Optional focus node to manage keyboard focus.
  final FocusNode? focusNode;

  /// The height of each individual digit box.
  final double boxHeight;

  /// The spacing gap between digit boxes.
  final double spacing;

  /// The border radius of each digit box.
  final double borderRadius;

  /// The border color when a box is unfocused/inactive.
  final Color inactiveBorderColor;

  /// The border/glow color when a box is focused.
  final Color activeBorderColor;

  /// The background color when a box has a digit (Completed state).
  final Color completedFillColor;

  /// The color when [isError] is true.
  final Color errorColor;

  /// The color when [isSuccess] is true.
  final Color successColor;

  /// The background fill color of empty digit boxes.
  final Color boxBackgroundColor;

  /// The text style for the entered digits. Defaults to Outfit Bold.
  final TextStyle? textStyle;

  /// Creates a [LiquidOtpInput] widget.
  const LiquidOtpInput({
    super.key,
    this.length = 4,
    this.onChanged,
    this.onCompleted,
    this.isSuccess = false,
    this.isError = false,
    this.isVerifying = false,
    this.controller,
    this.focusNode,
    this.boxHeight = 64.0,
    this.spacing = 12.0,
    this.borderRadius = 16.0,
    this.inactiveBorderColor = const Color(0xFFE5E7EB),
    this.activeBorderColor = const Color(0xFF4F6EF7),
    this.completedFillColor = const Color(0xFF4F6EF7),
    this.errorColor = const Color(0xFFEF5350),
    this.successColor = const Color(0xFF22C55E),
    this.boxBackgroundColor = const Color(0x0D000000), // Very light dark tint
    this.textStyle,
  });

  @override
  State<LiquidOtpInput> createState() => _LiquidOtpInputState();
}

class _LiquidOtpInputState extends State<LiquidOtpInput>
    with TickerProviderStateMixin {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _isFocused = false;

  // Controller for the smooth blue-to-green color interpolation on success
  late AnimationController _successColorController;
  late Animation<double> _successProgress;

  // Controller for the loading border progress
  late AnimationController _loadingController;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focusNode = widget.focusNode ?? FocusNode();

    _focusNode.addListener(_onFocusChange);
    _controller.addListener(_onTextChange);

    // Success transition color controller (400ms duration for smoother morph)
    _successColorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _successProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _successColorController,
        curve: Curves.easeInOutCubic,
      ),
    );

    if (widget.isSuccess) {
      _successColorController.value = 1.0;
    }

    // Loading rotation controller
    _loadingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    if (widget.isVerifying) {
      _loadingController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant LiquidOtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isSuccess && !oldWidget.isSuccess) {
      _successColorController.forward();
    } else if (!widget.isSuccess && oldWidget.isSuccess) {
      _successColorController.reverse();
    }

    if (widget.isVerifying && !oldWidget.isVerifying) {
      _loadingController.repeat();
    } else if (!widget.isVerifying && oldWidget.isVerifying) {
      _loadingController.stop();
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _controller.removeListener(_onTextChange);

    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    if (widget.controller == null) {
      _controller.dispose();
    }

    _successColorController.dispose();
    _loadingController.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    setState(() {
      _isFocused = _focusNode.hasFocus;
    });
  }

  void _onTextChange() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final currentText = _controller.text;
    final activeIndex = currentText.length.clamp(0, widget.length - 1);
    final boxHeight = widget.boxHeight;

    return GestureDetector(
      onTap: () {
        if (!widget.isSuccess && !_focusNode.hasFocus) {
          _focusNode.requestFocus();
        }
      },
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. Hidden TextField to capture input
          if (!widget.isSuccess)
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
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  onChanged: (val) {
                    widget.onChanged?.call(val);
                    if (val.length == widget.length) {
                      widget.onCompleted?.call(val);
                    }
                  },
                ),
              ),
            ),

          // 2. Row of OTP Boxes with Pipe Connectors
          LayoutBuilder(
            builder: (context, constraints) {
              final totalWidth = constraints.maxWidth;

              return AnimatedBuilder(
                animation: Listenable.merge([
                  _successColorController,
                  _loadingController,
                ]),
                builder: (context, child) {
                  final currentSpacing =
                      widget.spacing * (1.0 - _successProgress.value);
                  final boxWidth =
                      (totalWidth - (widget.length - 1) * currentSpacing) /
                      widget.length;

                  final children = <Widget>[];

                  for (int index = 0; index < widget.length; index++) {
                    final char = index < currentText.length
                        ? currentText[index]
                        : '';
                    final isBoxActive = _isFocused && (index == activeIndex);

                    // Morphing BorderRadius:
                    // default corners are rounded; inner corners animate to 0.0 on success
                    final baseRadius = widget.borderRadius;
                    final leftRadius =
                        baseRadius * (1.0 - _successProgress.value) +
                        (index == 0 ? baseRadius : 0.0) *
                            _successProgress.value;
                    final rightRadius =
                        baseRadius * (1.0 - _successProgress.value) +
                        (index == widget.length - 1 ? baseRadius : 0.0) *
                            _successProgress.value;

                    final currentBorderRadius = BorderRadius.only(
                      topLeft: Radius.circular(leftRadius),
                      bottomLeft: Radius.circular(leftRadius),
                      topRight: Radius.circular(rightRadius),
                      bottomRight: Radius.circular(rightRadius),
                    );

                    Widget box = LiquidWaterBox(
                      key: ValueKey('liquid_box_$index'),
                      char: char,
                      isFocused: isBoxActive,
                      isSuccess: widget.isSuccess,
                      isError: widget.isError,
                      isVerifying: widget.isVerifying,
                      boxHeight: boxHeight,
                      boxWidth: boxWidth,
                      borderRadius: currentBorderRadius,
                      activeBorderColor: widget.activeBorderColor,
                      inactiveBorderColor: widget.inactiveBorderColor,
                      successColor: widget.successColor,
                      errorColor: widget.errorColor,
                      boxBackgroundColor: widget.boxBackgroundColor,
                      textStyle: widget.textStyle,
                    );

                    // Overlay rotating verification border if verifying
                    if (widget.isVerifying) {
                      box = CustomPaint(
                        foregroundPainter: BorderLoadingPainter(
                          rotationValue: _loadingController.value,
                          color: widget.isSuccess
                              ? widget.successColor
                              : widget.activeBorderColor,
                          strokeWidth: 2.5,
                          borderRadius: baseRadius,
                        ),
                        child: box,
                      );
                    }

                    children.add(box);

                    // Interleave pipe connectors
                    if (index < widget.length - 1) {
                      Color pipeColor = widget.inactiveBorderColor;
                      if (widget.isSuccess) {
                        pipeColor = Color.lerp(
                          widget.activeBorderColor,
                          widget.successColor,
                          _successProgress.value,
                        )!;
                      } else if (widget.isError) {
                        pipeColor = widget.errorColor;
                      } else {
                        pipeColor = _isFocused
                            ? widget.activeBorderColor
                            : widget.inactiveBorderColor;
                      }

                      final pipeOpacity = (1.0 - _successProgress.value).clamp(
                        0.0,
                        1.0,
                      );

                      children.add(
                        Opacity(
                          opacity: pipeOpacity,
                          child: LiquidPipe(
                            width: currentSpacing,
                            color: pipeColor,
                          ),
                        ),
                      );
                    }
                  }

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeInOutCubic,
                    height: widget.isSuccess ? boxHeight + 64 : boxHeight + 16,
                    child: ClipRect(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: children,
                          ),
                          if (widget.isSuccess && _successProgress.value > 0.7) ...[
                            const SizedBox(height: 12),
                            ScaleTransition(
                              scale: _successProgress,
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: widget.successColor,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: widget.successColor.withValues(
                                        alpha: 0.3,
                                      ),
                                      blurRadius: 8,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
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
}

/// A premium connecting pipe widget that links adjacent beaker boxes.
class LiquidPipe extends StatelessWidget {
  /// The horizontal length/width of the pipe segment.
  final double width;

  /// The primary outline and highlight color of the pipe.
  final Color color;

  /// Creates a [LiquidPipe] widget.
  const LiquidPipe({super.key, required this.width, required this.color});

  @override
  Widget build(BuildContext context) {
    // If spacing collapses to 0, avoid rendering negative or tiny layouts
    if (width <= 2.0) return const SizedBox.shrink();

    return SizedBox(
      width: width,
      height: 18,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Horizontal glass tube body filled with liquid tint
          Container(
            height: 6,
            width: width,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              border: Border(
                top: BorderSide(
                  color: color.withValues(alpha: 0.8),
                  width: 1.5,
                ),
                bottom: BorderSide(
                  color: color.withValues(alpha: 0.8),
                  width: 1.5,
                ),
              ),
            ),
          ),
          // Left connection flange lip
          Positioned(
            left: 0,
            child: Container(
              width: 2.5,
              height: 12,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(0.5),
              ),
            ),
          ),
          // Right connection flange lip
          Positioned(
            right: 0,
            child: Container(
              width: 2.5,
              height: 12,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
