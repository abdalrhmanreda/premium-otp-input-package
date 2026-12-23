import 'package:flutter/material.dart';
import 'liquid_otp_input.dart';
import '../theme/otp_theme.dart';

/// A premium, static container card that implements the full OTP verification
/// screen layout matching the "Liquid Animation" timeline design specifications.
class LiquidOtpVerificationView extends StatefulWidget {
  /// The number of OTP input boxes.
  final int length;

  /// Callback triggered when all boxes are filled.
  final ValueChanged<String>? onCompleted;

  /// Callback triggered when the text changes.
  final ValueChanged<String>? onChanged;

  /// Callback triggered when the user taps "Resend OTP".
  final VoidCallback? onResend;

  /// Control whether the widget shows a completed success state.
  final bool isSuccess;

  /// Control whether the widget shows an error state.
  final bool isError;

  /// Control whether the widget shows a verifying loading state.
  final bool isVerifying;

  /// Optional controller to manage the input text.
  final TextEditingController? controller;

  /// Optional focus node to manage keyboard focus.
  final FocusNode? focusNode;

  /// Whether digits wiped while the app was in the background are put back.
  ///
  /// Android autofill can empty the field during a trip to the messaging app.
  /// Set this to false if your app clears the code itself when backgrounded.
  final bool restoreOnResume;

  /// The height of each individual OTP box.
  final double boxHeight;

  /// The spacing gap between the OTP boxes.
  final double spacing;

  /// The border radius of the OTP boxes.
  final double borderRadius;

  /// The background fill color of the card.
  final Color cardBackgroundColor;

  /// The background fill color of each empty OTP glass box.
  final Color boxBackgroundColor;

  /// The border color of an empty/inactive OTP box.
  final Color inactiveBorderColor;

  /// The color of the primary heading text.
  final Color headingTextColor;

  /// The color of the subtitle text below the heading.
  final Color subtitleTextColor;

  /// The color of the body/description text above the boxes.
  final Color bodyTextColor;

  /// The color of the "Didn't receive?" helper text.
  final Color hintTextColor;

  /// Color used for active highlights and completed fill.
  final Color primaryColor;

  /// Color used for error highlights.
  final Color errorColor;

  /// Color used for success highlights.
  final Color successColor;

  /// The main heading text displayed at the top of the card.
  final String headingText;

  /// The subtitle text displayed below the heading.
  final String subtitleText;

  /// The body description text shown above the input boxes.
  final String bodyText;

  /// The body description text shown upon successful verification.
  final String successBodyText;

  /// Helper prompt text shown before the resend action.
  final String hintText;

  /// Label of the resend action.
  final String resendText;

  /// Custom text style for the main heading text.
  final TextStyle? headingTextStyle;

  /// Custom text style for the subtitle text.
  final TextStyle? subtitleTextStyle;

  /// Custom text style for the body text.
  final TextStyle? bodyTextStyle;

  /// Custom text style for the success body text.
  final TextStyle? successBodyTextStyle;

  /// Custom text style for the hint helper text.
  final TextStyle? hintTextStyle;

  /// Custom text style for the resend button.
  final TextStyle? resendTextStyle;

  /// Explicitly toggles dark or light theme colors.
  /// If null, auto-detects theme based on [cardBackgroundColor] luminance.
  final bool? isDark;

  /// Custom text style for the entered digits in the OTP boxes.
  final TextStyle? digitTextStyle;

  /// Label shown in the footer while [isVerifying] is true.
  final String verifyingLabel;

  /// Label shown in the footer once [isSuccess] is true.
  final String verifiedLabel;

  /// Custom text style for the verifying status label.
  final TextStyle? verifyingLabelStyle;

  /// Custom text style for the verified status label.
  final TextStyle? verifiedLabelStyle;

  /// Custom builder for the header title/subtitle block.
  final Widget Function(BuildContext context, bool isSuccess)? headerBuilder;

  /// Custom builder for the entire footer block.
  final Widget Function(
    BuildContext context,
    bool isSuccess,
    bool isVerifying,
  )? footerBuilder;

  /// Custom builder for the resend action button.
  final Widget Function(
    BuildContext context,
    VoidCallback? onResend,
  )? resendButtonBuilder;

  /// Creates a [LiquidOtpVerificationView] widget.
  const LiquidOtpVerificationView({
    super.key,
    this.length = 4,
    this.onCompleted,
    this.onChanged,
    this.onResend,
    this.isSuccess = false,
    this.isError = false,
    this.isVerifying = false,
    this.controller,
    this.focusNode,
    this.restoreOnResume = true,
    this.boxHeight = 64.0,
    this.spacing = 12.0,
    this.borderRadius = 16.0,
    this.cardBackgroundColor = const Color(0xFF1E293B),
    this.boxBackgroundColor = const Color(0x14000000),
    this.inactiveBorderColor = const Color(0x33FFFFFF),
    this.headingTextColor = Colors.white,
    this.subtitleTextColor = const Color(0x66FFFFFF),
    this.bodyTextColor = const Color(0xB3FFFFFF),
    this.hintTextColor = const Color(0x8AFFFFFF),
    this.primaryColor = const Color(0xFF4F6EF7),
    this.errorColor = const Color(0xFFEF5350),
    this.successColor = const Color(0xFF22C55E),
    this.headingText = 'OTP Verification',
    this.subtitleText = 'Liquid Animation',
    this.bodyText = 'Verification Code',
    this.successBodyText = 'Verification Successful',
    this.hintText = "Didn't receive? ",
    this.resendText = 'Resend OTP',
    this.isDark,
    this.headingTextStyle,
    this.subtitleTextStyle,
    this.bodyTextStyle,
    this.successBodyTextStyle,
    this.hintTextStyle,
    this.resendTextStyle,
    this.digitTextStyle,
    this.verifyingLabel = 'Verifying your code…',
    this.verifiedLabel = 'Verified and Secure',
    this.verifyingLabelStyle,
    this.verifiedLabelStyle,
    this.headerBuilder,
    this.footerBuilder,
    this.resendButtonBuilder,
  });

  @override
  State<LiquidOtpVerificationView> createState() =>
      _LiquidOtpVerificationViewState();
}

class _LiquidOtpVerificationViewState extends State<LiquidOtpVerificationView>
    with SingleTickerProviderStateMixin {
  late AnimationController _checkmarkController;
  late Animation<double> _checkmarkScale;

  @override
  void initState() {
    super.initState();

    _checkmarkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _checkmarkScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.2)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 70.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.2, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30.0,
      ),
    ]).animate(_checkmarkController);

    if (widget.isSuccess) {
      _checkmarkController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant LiquidOtpVerificationView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSuccess && !oldWidget.isSuccess) {
      _checkmarkController.forward(from: 0.0);
    } else if (!widget.isSuccess && oldWidget.isSuccess) {
      _checkmarkController.reverse();
    }
  }

  @override
  void dispose() {
    _checkmarkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final otpTheme = OtpTheme.of(context);

    final rawCardBg = widget.cardBackgroundColor != const Color(0xFF1E293B)
        ? widget.cardBackgroundColor
        : (otpTheme?.cardBackgroundColor ?? widget.cardBackgroundColor);

    final isDarkTheme = widget.isDark ?? (rawCardBg.computeLuminance() < 0.5);

    final effectiveCardBg = widget.cardBackgroundColor != const Color(0xFF1E293B)
        ? widget.cardBackgroundColor
        : (otpTheme?.cardBackgroundColor ?? (isDarkTheme ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF)));

    final effectiveBoxBg = widget.boxBackgroundColor != const Color(0x14000000)
        ? widget.boxBackgroundColor
        : (otpTheme?.boxBackgroundColor ?? (isDarkTheme ? const Color(0x14000000) : const Color(0xFFF3F4F6)));

    final effectiveInactiveBorder = widget.inactiveBorderColor != const Color(0x33FFFFFF)
        ? widget.inactiveBorderColor
        : (otpTheme?.defaultBorderColor ?? (isDarkTheme ? const Color(0x33FFFFFF) : const Color(0xFFE5E7EB)));

    final effectiveHeadingTextColor = widget.headingTextColor != Colors.white
        ? widget.headingTextColor
        : (otpTheme?.headingTextColor ?? (isDarkTheme ? Colors.white : const Color(0xFF111827)));

    final effectiveSubtitleTextColor = widget.subtitleTextColor != const Color(0x66FFFFFF)
        ? widget.subtitleTextColor
        : (isDarkTheme ? const Color(0x66FFFFFF) : const Color(0xFF6D5CE0));

    final effectiveBodyTextColor = widget.bodyTextColor != const Color(0xB3FFFFFF)
        ? widget.bodyTextColor
        : (otpTheme?.bodyTextColor ?? (isDarkTheme ? const Color(0xB3FFFFFF) : const Color(0xFF374151)));

    final effectiveHintTextColor = widget.hintTextColor != const Color(0x8AFFFFFF)
        ? widget.hintTextColor
        : (otpTheme?.hintTextStyle?.color ?? (isDarkTheme ? const Color(0x8AFFFFFF) : const Color(0xFF9CA3AF)));

    final effectivePrimaryColor = widget.primaryColor != const Color(0xFF4F6EF7)
        ? widget.primaryColor
        : (otpTheme?.primaryColor ?? widget.primaryColor);

    final effectiveSuccessColor = widget.successColor != const Color(0xFF22C55E)
        ? widget.successColor
        : (otpTheme?.successColor ?? widget.successColor);

    final effectiveHeadingStyle = widget.headingTextStyle ??
        otpTheme?.titleStyle ??
        TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: effectiveHeadingTextColor,
        );

    final effectiveSubtitleStyle = widget.subtitleTextStyle ??
        otpTheme?.subtitleStyle ??
        TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: effectiveSubtitleTextColor,
        );

    final effectiveBodyStyle = widget.bodyTextStyle ??
        otpTheme?.bodyStyle ??
        TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: effectiveBodyTextColor,
        );

    final effectiveSuccessBodyStyle = widget.successBodyTextStyle ??
        otpTheme?.successTitleStyle ??
        TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: effectiveSuccessColor,
        );

    final effectiveHintStyle = widget.hintTextStyle ??
        otpTheme?.hintTextStyle ??
        TextStyle(
          fontSize: 14,
          color: effectiveHintTextColor,
        );

    final effectiveDigitStyle = widget.digitTextStyle ??
        otpTheme?.digitTextStyle ??
        TextStyle(
          fontSize: widget.boxHeight * 0.4,
          fontWeight: FontWeight.bold,
          color: effectiveHeadingTextColor,
        );

    final effectiveResendStyle = widget.resendTextStyle ??
        otpTheme?.resendTextStyle ??
        TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: effectivePrimaryColor,
        );

    return Card(
      elevation: 8,
      color: effectiveCardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24.0),
      ),
      child: Container(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 72,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: widget.isSuccess
                      ? ScaleTransition(
                          scale: _checkmarkScale,
                          child: Container(
                            key: const ValueKey('success_icon'),
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: effectiveSuccessColor,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: effectiveSuccessColor.withValues(alpha: 0.4),
                                  blurRadius: 16,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 34,
                            ),
                          ),
                        )
                      : Container(
                          key: const ValueKey('lock_icon'),
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: effectivePrimaryColor.withValues(alpha: 0.10),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.lock_outline_rounded,
                            color: effectivePrimaryColor.withValues(alpha: 0.8),
                            size: 26,
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            widget.headerBuilder != null
                ? widget.headerBuilder!(context, widget.isSuccess)
                : Column(
                    children: [
                      Text(
                        widget.headingText,
                        textAlign: TextAlign.center,
                        style: effectiveHeadingStyle,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.subtitleText,
                        textAlign: TextAlign.center,
                        style: effectiveSubtitleStyle,
                      ),
                      const SizedBox(height: 28),
                      Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          switchInCurve: Curves.easeIn,
                          switchOutCurve: Curves.easeOut,
                          transitionBuilder: (child, animation) {
                            return SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0.0, 0.25),
                                end: Offset.zero,
                              ).animate(animation),
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            );
                          },
                          child: Text(
                            widget.isSuccess ? widget.successBodyText : widget.bodyText,
                            key: ValueKey<bool>(widget.isSuccess),
                            style: widget.isSuccess ? effectiveSuccessBodyStyle : effectiveBodyStyle,
                          ),
                        ),
                      ),
                    ],
                  ),
            const SizedBox(height: 16),

            LiquidOtpInput(
              length: widget.length,
              onCompleted: widget.onCompleted,
              onChanged: widget.onChanged,
              isSuccess: widget.isSuccess,
              isError: widget.isError,
              isVerifying: widget.isVerifying,
              controller: widget.controller,
              focusNode: widget.focusNode,
              restoreOnResume: widget.restoreOnResume,
              boxHeight: widget.boxHeight,
              spacing: widget.spacing,
              borderRadius: widget.borderRadius,
              activeBorderColor: effectivePrimaryColor,
              inactiveBorderColor: effectiveInactiveBorder,
              completedFillColor: effectivePrimaryColor,
              errorColor: widget.errorColor,
              successColor: effectiveSuccessColor,
              boxBackgroundColor: effectiveBoxBg,
              textStyle: effectiveDigitStyle,
            ),
            const SizedBox(height: 24),

            widget.footerBuilder != null
                ? widget.footerBuilder!(context, widget.isSuccess, widget.isVerifying)
                : Column(
                    children: [
                      if (!widget.isSuccess && !widget.isVerifying)
                        widget.resendButtonBuilder != null
                            ? widget.resendButtonBuilder!(context, widget.onResend)
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    widget.hintText,
                                    style: effectiveHintStyle,
                                  ),
                                  GestureDetector(
                                    onTap: widget.onResend,
                                    child: Text(
                                      widget.resendText,
                                      style: effectiveResendStyle,
                                    ),
                                  ),
                                ],
                              ),
                      if (widget.isVerifying)
                        Center(
                          child: Text(
                            widget.verifyingLabel,
                            textAlign: TextAlign.center,
                            style: widget.verifyingLabelStyle ??
                                otpTheme?.verifyingLabelStyle ??
                                TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: effectivePrimaryColor,
                                ),
                          ),
                        ),
                      if (widget.isSuccess)
                        Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.lock_rounded, size: 14, color: effectiveSuccessColor),
                              const SizedBox(width: 6),
                              Text(
                                widget.verifiedLabel,
                                style: widget.verifiedLabelStyle ??
                                    otpTheme?.verifiedLabelStyle ??
                                    TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: effectiveSuccessColor,
                                    ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ],
        ),
      ),
    );
  }
}
