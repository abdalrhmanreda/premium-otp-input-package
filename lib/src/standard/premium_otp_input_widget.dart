import 'package:flutter/material.dart';
import '../common/animated_checkmark.dart';
import '../common/border_loading_painter.dart';
import '../common/otp_digits_formatter.dart';
import '../common/otp_focus_keeper.dart';
import '../theme/otp_theme.dart';

/// Animation style applied to character entry.
enum OtpEntryAnimationStyle {
  /// Entry characters scale up when inputted.
  scale,

  /// Entry characters fade in when inputted.
  fade,

  /// Entry characters slide up and fade in when inputted.
  slide,

  /// No animation is applied to character entry.
  none,
}

/// Animation style applied when transitions to the success checkmark state.
enum OtpSuccessAnimationStyle {
  /// The success checkmark container bounces in.
  bounce,

  /// The success checkmark container scales up and fades in.
  scale,

  /// The success checkmark container fades in.
  fade,

  /// No animation is applied to the success checkmark transition.
  none,
}

/// A highly customizable, beautiful, and interactive OTP (One-Time Password)
/// and PIN entry widget for Flutter.
///
/// It features rich visual aesthetics, micro-animations, verification loaders,
/// error/success states, and optional security (obscure text) masking.
class PremiumOtpInput extends StatefulWidget {
  /// The number of OTP/PIN input boxes (digits).
  final int length;

  /// Callback triggered whenever the entered text changes.
  final ValueChanged<String>? onChanged;

  /// Callback triggered when all input boxes are filled.
  final ValueChanged<String>? onCompleted;

  /// Switches the widget to a completed success checkmark state with an animation.
  final bool isSuccess;

  /// Highlights the input boxes with the [errorColor] border.
  final bool isError;

  /// Triggers the active loading border progress indicator during verification.
  final bool isVerifying;

  /// Optional text controller to manage the input text.
  final TextEditingController? controller;

  /// Optional focus node to manage keyboard focus.
  final FocusNode? focusNode;

  /// Whether digits wiped while the app was in the background are put back.
  ///
  /// Android autofill can empty the field during a trip to the messaging app.
  /// Set this to false if your app clears the code itself when backgrounded.
  ///
  /// Defaults to true, or to false when [obscureText] is on.
  final bool? restoreOnResume;

  /// The height of each individual digit box.
  final double boxHeight;

  /// The spacing gap between digit boxes.
  final double spacing;

  /// The border radius of each digit box.
  final double borderRadius;

  /// The border color when a box is unfocused.
  final Color defaultBorderColor;

  /// The border color when a box is focused.
  final Color activeBorderColor;

  /// The border color when [isError] is true.
  final Color errorColor;

  /// The border color when [isSuccess] is true.
  final Color successColor;

  /// The background fill color of the digit boxes.
  final Color boxBackgroundColor;

  /// The color of the rotating border progress loader during verification.
  final Color loadingBorderColor;

  /// The stroke width of the loading border progress loader.
  final double loadingBorderStrokeWidth;

  /// The color of the placeholder dot for empty digits.
  final Color emptyDotColor;

  /// The diameter of the placeholder empty dot.
  final double emptyDotSize;

  /// The text style for the entered digits. Defaults to Outfit Bold.
  final TextStyle? textStyle;

  /// The color of the checkmark in the success state.
  final Color successCheckmarkColor;

  /// The size of the checkmark in the success state.
  final double successCheckmarkSize;

  /// The animation style to use when entering a character.
  final OtpEntryAnimationStyle entryAnimationStyle;

  /// The animation style to use for the success state transition.
  final OtpSuccessAnimationStyle successAnimationStyle;

  /// Whether to animate the active border sliding highlight and scale active boxes.
  final bool animateActiveBorder;

  /// Whether to obscure the entered characters (e.g. PIN mode).
  final bool obscureText;

  /// The character used to mask the input when [obscureText] is true.
  final String obscuringCharacter;

  /// Optional builder function to render custom widgets inside each digit slot.
  final Widget Function(
    BuildContext context,
    int index,
    String char,
    bool isFocused,
  )? slotBuilder;

  /// Creates a [PremiumOtpInput] widget.
  const PremiumOtpInput({
    super.key,
    this.length = 6,
    this.onChanged,
    this.onCompleted,
    this.isSuccess = false,
    this.isError = false,
    this.isVerifying = false,
    this.controller,
    this.focusNode,
    this.restoreOnResume,
    this.boxHeight = 64.0,
    this.spacing = 12.0,
    this.borderRadius = 16.0,
    this.defaultBorderColor = const Color(
      0x1FFFFFFF,
    ), // Colors.white.withOpacity(0.12)
    this.activeBorderColor = const Color(0xFFF97316),
    this.errorColor = const Color(0xFFEF5350),
    this.successColor = const Color(0xFF22C55E),
    this.boxBackgroundColor = const Color(
      0x801E293B,
    ), // const Color(0xFF1E293B).withOpacity(0.5)
    this.loadingBorderColor = const Color(0xFFF97316),
    this.loadingBorderStrokeWidth = 2.0,
    this.emptyDotColor = const Color(
      0x40FFFFFF,
    ), // Colors.white.withOpacity(0.25)
    this.emptyDotSize = 6.0,
    this.textStyle,
    this.successCheckmarkColor = Colors.white,
    this.successCheckmarkSize = 32.0,
    this.entryAnimationStyle = OtpEntryAnimationStyle.scale,
    this.successAnimationStyle = OtpSuccessAnimationStyle.bounce,
    this.animateActiveBorder = true,
    this.obscureText = false,
    this.obscuringCharacter = '●',
    this.slotBuilder,
  });

  @override
  State<PremiumOtpInput> createState() => _PremiumOtpInputState();
}

class _PremiumOtpInputState extends State<PremiumOtpInput>
    with TickerProviderStateMixin {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  late OtpFocusKeeper _focusKeeper;
  bool _isFocused = false;
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;
  late AnimationController _loadingController;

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
      restoreOnResume: () => widget.restoreOnResume ?? !widget.obscureText,
    )..attach();

    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _bounceAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 1.08,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 40.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.08,
          end: 0.96,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.96,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeIn)),
        weight: 30.0,
      ),
    ]).animate(_bounceController);

    _loadingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    if (widget.isVerifying) {
      _loadingController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant PremiumOtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSuccess && !oldWidget.isSuccess) {
      if (widget.successAnimationStyle == OtpSuccessAnimationStyle.bounce) {
        _bounceController.forward(from: 0.0);
      }
    }
    if (widget.isVerifying && !oldWidget.isVerifying) {
      _loadingController.repeat();
    } else if (!widget.isVerifying && oldWidget.isVerifying) {
      _loadingController.stop();
    }
  }

  @override
  void dispose() {
    _focusKeeper.detach();
    _focusNode.removeListener(_onFocusChange);
    _controller.removeListener(_onTextChange);
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    if (widget.controller == null) {
      _controller.dispose();
    }
    _bounceController.dispose();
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

  /// A code is being checked or has been accepted. Another one must not get in
  /// before the caller is done with it.
  bool get _isLocked =>
      widget.isVerifying || widget.isSuccess;

  @override
  Widget build(BuildContext context) {
    final otpTheme = OtpTheme.of(context);
    final currentText = _controller.text;
    final activeIndex = currentText.length.clamp(0, widget.length - 1);
    final spacing = otpTheme?.spacing ?? widget.spacing;
    final boxHeight = otpTheme?.boxHeight ?? widget.boxHeight;
    final borderRadius = otpTheme?.borderRadius ?? widget.borderRadius;

    final effectiveActiveBorder = widget.activeBorderColor != const Color(0xFFF97316)
        ? widget.activeBorderColor
        : (otpTheme?.activeBorderColor ?? widget.activeBorderColor);

    final effectiveDefaultBorder = widget.defaultBorderColor != const Color(0x1FFFFFFF)
        ? widget.defaultBorderColor
        : (otpTheme?.defaultBorderColor ?? widget.defaultBorderColor);

    final effectiveSuccessColor = widget.successColor != const Color(0xFF22C55E)
        ? widget.successColor
        : (otpTheme?.successColor ?? widget.successColor);

    final effectiveErrorColor = widget.errorColor != const Color(0xFFEF5350)
        ? widget.errorColor
        : (otpTheme?.errorColor ?? widget.errorColor);

    final effectiveBoxBg = widget.boxBackgroundColor != const Color(0x801E293B)
        ? widget.boxBackgroundColor
        : (otpTheme?.boxBackgroundColor ?? widget.boxBackgroundColor);

    final effectiveTextStyle = widget.textStyle ??
        otpTheme?.digitTextStyle ??
        TextStyle(
          fontSize: boxHeight * 0.375,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        );

    Widget content = GestureDetector(
      onTap: () {
        if (!_isLocked) {
          _focusKeeper.openKeyboard();
        }
      },
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.center,
        children: [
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
                  inputFormatters: const [OtpDigitsFormatter()],
                  showCursor: false,
                  enableInteractiveSelection: false,
                  readOnly: _isLocked,
                  obscureText: widget.obscureText,
                  enableSuggestions: false,
                  autocorrect: false,
                  enableIMEPersonalizedLearning: false,
                  decoration: const InputDecoration(
                    counterText: '',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  onChanged: (val) {
                    widget.onChanged?.call(val);
                    if (val.length == widget.length && !_isLocked) {
                      widget.onCompleted?.call(val);
                    }
                  },
                ),
              ),
            ),

          AnimatedSwitcher(
            duration: widget.successAnimationStyle == OtpSuccessAnimationStyle.none
                ? Duration.zero
                : const Duration(milliseconds: 500),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (Widget child, Animation<double> animation) {
              switch (widget.successAnimationStyle) {
                case OtpSuccessAnimationStyle.bounce:
                case OtpSuccessAnimationStyle.scale:
                  return ScaleTransition(
                    scale: animation,
                    child: FadeTransition(opacity: animation, child: child),
                  );
                case OtpSuccessAnimationStyle.fade:
                  return FadeTransition(opacity: animation, child: child);
                case OtpSuccessAnimationStyle.none:
                  return child;
              }
            },
            child: widget.isSuccess
                ? Container(
                    key: const ValueKey('success_checkmark_box'),
                    width: boxHeight,
                    height: boxHeight,
                    decoration: BoxDecoration(
                      color: effectiveBoxBg,
                      borderRadius: BorderRadius.circular(borderRadius),
                      border: Border.all(
                        color: effectiveSuccessColor,
                        width: 2.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: effectiveSuccessColor.withValues(alpha: 0.3),
                          blurRadius: 16,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: AnimatedCheckmark(
                      size: widget.successCheckmarkSize,
                      strokeWidth: widget.successCheckmarkSize * 0.11,
                      color: widget.successCheckmarkColor,
                      duration: widget.successAnimationStyle == OtpSuccessAnimationStyle.none
                          ? Duration.zero
                          : const Duration(milliseconds: 600),
                    ),
                  )
                : LayoutBuilder(
                    key: const ValueKey('otp_input_grid'),
                    builder: (context, constraints) {
                      final totalWidth = constraints.maxWidth;
                      final boxWidth =
                          (totalWidth - (widget.length - 1) * spacing) /
                          widget.length;

                      final accentColor = widget.isError
                          ? effectiveErrorColor
                          : effectiveActiveBorder;

                      final activeBorderGlow = accentColor.withValues(alpha: 0.35);

                      return SizedBox(
                        height: boxHeight + 10,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            AnimatedBuilder(
                              animation: _loadingController,
                              builder: (context, child) {
                                return Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: List.generate(widget.length, (
                                    index,
                                  ) {
                                    final char = index < currentText.length
                                        ? currentText[index]
                                        : '';
                                    final isBoxActive =
                                        _isFocused && (index == activeIndex);

                                    Color boxBorderColor = effectiveDefaultBorder;
                                    if (widget.isError) {
                                      boxBorderColor = effectiveErrorColor;
                                    }

                                    return SizedBox(
                                      width: boxWidth,
                                      child: AnimatedScale(
                                        scale: (widget.animateActiveBorder && isBoxActive) ? 1.06 : 1.0,
                                        duration: widget.animateActiveBorder
                                            ? const Duration(
                                                milliseconds: 200,
                                              )
                                            : Duration.zero,
                                        curve: Curves.easeOutCubic,
                                        child: CustomPaint(
                                          foregroundPainter:
                                              widget.isVerifying
                                              ? BorderLoadingPainter(
                                                  rotationValue:
                                                      _loadingController
                                                          .value,
                                                  color: widget
                                                      .loadingBorderColor,
                                                  strokeWidth: widget
                                                      .loadingBorderStrokeWidth,
                                                  borderRadius: borderRadius,
                                                )
                                              : null,
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 250,
                                            ),
                                            height: boxHeight,
                                            decoration: BoxDecoration(
                                              color: effectiveBoxBg,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    borderRadius,
                                                  ),
                                              border: Border.all(
                                                color: boxBorderColor,
                                                width: widget.isError
                                                    ? 1.5
                                                    : 1.0,
                                              ),
                                            ),
                                            alignment: Alignment.center,
                                            child: AnimatedSwitcher(
                                              duration: widget.entryAnimationStyle == OtpEntryAnimationStyle.none
                                                  ? Duration.zero
                                                  : const Duration(
                                                      milliseconds: 200,
                                                    ),
                                              switchInCurve:
                                                  Curves.easeOutBack,
                                              switchOutCurve: Curves.easeIn,
                                              transitionBuilder:
                                                  (
                                                    Widget child,
                                                    Animation<double>
                                                    animation,
                                                  ) {
                                                    switch (widget.entryAnimationStyle) {
                                                      case OtpEntryAnimationStyle.scale:
                                                        return ScaleTransition(
                                                          scale: Tween<double>(
                                                            begin: 0.6,
                                                            end: 1.0,
                                                          ).animate(animation),
                                                          child: FadeTransition(
                                                            opacity: animation,
                                                            child: child,
                                                          ),
                                                        );
                                                      case OtpEntryAnimationStyle.fade:
                                                        return FadeTransition(
                                                          opacity: animation,
                                                          child: child,
                                                        );
                                                      case OtpEntryAnimationStyle.slide:
                                                        return SlideTransition(
                                                          position: Tween<Offset>(
                                                            begin: const Offset(0.0, 0.35),
                                                            end: Offset.zero,
                                                          ).animate(animation),
                                                          child: FadeTransition(
                                                            opacity: animation,
                                                            child: child,
                                                          ),
                                                        );
                                                      case OtpEntryAnimationStyle.none:
                                                        return child;
                                                    }
                                                  },
                                              child: widget.slotBuilder != null
                                                  ? widget.slotBuilder!(
                                                      context,
                                                      index,
                                                      char,
                                                      isBoxActive,
                                                    )
                                                  : char.isNotEmpty
                                                      ? Text(
                                                          widget.obscureText
                                                              ? widget.obscuringCharacter
                                                              : char,
                                                          key: ValueKey<String>(
                                                            '${index}_$char',
                                                          ),
                                                          style: effectiveTextStyle,
                                                        )
                                                      : Container(
                                                          key: ValueKey<String>(
                                                            '${index}_empty',
                                                          ),
                                                          width:
                                                              widget.emptyDotSize,
                                                          height:
                                                              widget.emptyDotSize,
                                                          decoration:
                                                              BoxDecoration(
                                                                color: widget
                                                                    .emptyDotColor,
                                                                shape: BoxShape
                                                                    .circle,
                                                              ),
                                                        ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                );
                              },
                            ),

                            if (_isFocused && !widget.isError)
                              AnimatedPositioned(
                                duration: widget.animateActiveBorder
                                    ? const Duration(milliseconds: 250)
                                    : Duration.zero,
                                curve: Curves.easeOutCubic,
                                left: activeIndex * (boxWidth + spacing),
                                width: boxWidth,
                                height: boxHeight,
                                child: IgnorePointer(
                                  child: AnimatedScale(
                                    scale: 1.06,
                                    duration: widget.animateActiveBorder
                                        ? const Duration(
                                            milliseconds: 200,
                                          )
                                        : Duration.zero,
                                    curve: Curves.easeOutCubic,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          borderRadius,
                                        ),
                                        border: Border.all(
                                          color: accentColor,
                                          width: 2.0,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: activeBorderGlow,
                                            blurRadius: 12,
                                            spreadRadius: 2,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );

    if (widget.successAnimationStyle == OtpSuccessAnimationStyle.bounce) {
      return ScaleTransition(
        scale: _bounceAnimation,
        child: content,
      );
    }
    return content;
  }
}
