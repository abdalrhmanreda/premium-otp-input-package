import 'package:flutter/material.dart';
import 'motion_otp_input.dart';
import 'motion_loading_indicator.dart';
import '../theme/otp_theme.dart';

/// A premium verification view that implements the full "Instagram style"
/// motion OTP animation sequence.
///
/// When [isSuccess] becomes true, the OTP boxes themselves play the success
/// choreography (scatter, orbit, merge into a single verified box surrounded
/// by a green ring) while the heading and footer fade away. Once the
/// choreography ends, a "Verified & Secured" label appears.
class MotionOtpVerificationView extends StatefulWidget {
  final int length;
  final ValueChanged<String>? onCompleted;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onResend;
  final bool isSuccess;
  final bool isError;
  final bool isVerifying;
  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Whether digits wiped while the app was in the background are put back.
  ///
  /// Android autofill can empty the field during a trip to the messaging app.
  /// Set this to false if your app clears the code itself when backgrounded.
  final bool restoreOnResume;
  final double boxHeight;
  final double spacing;
  final double borderRadius;
  final Color cardBackgroundColor;
  final Color boxBackgroundColor;
  final Color inactiveBorderColor;
  final Color primaryColor;
  final Color successColor;
  final Color errorColor;
  final Color headingTextColor;
  final Color bodyTextColor;

  /// Headline title text.
  final String title;

  /// Subtitle body text.
  final String subtitle;

  /// Label shown after verification completes.
  final String verifiedLabel;

  /// Hint label before resend action.
  final String resendHint;

  /// Label of the resend action.
  final String resendLabel;

  /// Custom text style for the title.
  final TextStyle? titleStyle;

  /// Custom text style for the subtitle.
  final TextStyle? subtitleStyle;

  /// Custom text style for the verified label.
  final TextStyle? verifiedLabelStyle;

  /// Custom text style for the resend hint.
  final TextStyle? resendHintStyle;

  /// Custom text style for the resend label button.
  final TextStyle? resendLabelStyle;

  /// Custom text style for the verifying status label.
  final TextStyle? verifyingLabelStyle;

  /// Explicitly toggles dark or light theme colors.
  /// If null, auto-detects theme based on [cardBackgroundColor] luminance.
  final bool? isDark;

  /// Custom text style for digits in OTP boxes.
  final TextStyle? digitTextStyle;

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

  const MotionOtpVerificationView({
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
    this.cardBackgroundColor = const Color(0xFFffffff),
    this.boxBackgroundColor = const Color(0xFFF3F4F6),
    this.inactiveBorderColor = const Color(0xFFE5E7EB),
    this.primaryColor = const Color(0xFF3B82F6),
    this.successColor = const Color(0xFF22C55E),
    this.errorColor = const Color(0xFFEF5350),
    this.headingTextColor = const Color(0xFF111827),
    this.bodyTextColor = const Color(0xFF374151),
    this.title = "Let's verify your number",
    this.subtitle = "We've sent an SMS with an activation code to your phone.",
    this.verifiedLabel = "Verified & Secured",
    this.resendHint = "Didn't receive code? ",
    this.resendLabel = "Resend",
    this.isDark,
    this.titleStyle,
    this.subtitleStyle,
    this.verifiedLabelStyle,
    this.verifyingLabelStyle,
    this.resendHintStyle,
    this.resendLabelStyle,
    this.digitTextStyle,
    this.headerBuilder,
    this.footerBuilder,
    this.resendButtonBuilder,
  });

  @override
  State<MotionOtpVerificationView> createState() =>
      _MotionOtpVerificationViewState();
}

class _MotionOtpVerificationViewState extends State<MotionOtpVerificationView> {
  bool _showVerifiedLabel = false;

  @override
  void didUpdateWidget(covariant MotionOtpVerificationView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isSuccess && oldWidget.isSuccess) {
      setState(() => _showVerifiedLabel = false);
    }
  }

  void _onCelebrationCompleted() {
    if (mounted) {
      setState(() => _showVerifiedLabel = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final otpTheme = OtpTheme.of(context);

    final rawCardBg = widget.cardBackgroundColor != const Color(0xFFffffff)
        ? widget.cardBackgroundColor
        : (otpTheme?.cardBackgroundColor ?? widget.cardBackgroundColor);

    final isDarkTheme = widget.isDark ?? (rawCardBg.computeLuminance() < 0.5);

    final effectiveCardBg = widget.cardBackgroundColor != const Color(0xFFffffff)
        ? widget.cardBackgroundColor
        : (otpTheme?.cardBackgroundColor ?? (isDarkTheme ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF)));

    final effectiveBoxBg = widget.boxBackgroundColor != const Color(0xFFF3F4F6)
        ? widget.boxBackgroundColor
        : (otpTheme?.boxBackgroundColor ?? (isDarkTheme ? const Color(0x14000000) : const Color(0xFFF3F4F6)));

    final effectiveInactiveBorder = widget.inactiveBorderColor != const Color(0xFFE5E7EB)
        ? widget.inactiveBorderColor
        : (otpTheme?.defaultBorderColor ?? (isDarkTheme ? const Color(0x33FFFFFF) : const Color(0xFFE5E7EB)));

    final effectiveHeadingTextColor = widget.headingTextColor != const Color(0xFF111827)
        ? widget.headingTextColor
        : (otpTheme?.headingTextColor ?? (isDarkTheme ? Colors.white : const Color(0xFF111827)));

    final effectiveBodyTextColor = widget.bodyTextColor != const Color(0xFF374151)
        ? widget.bodyTextColor
        : (otpTheme?.bodyTextColor ?? (isDarkTheme ? const Color(0xB3FFFFFF) : const Color(0xFF374151)));

    final effectivePrimaryColor = widget.primaryColor != const Color(0xFF3B82F6)
        ? widget.primaryColor
        : (otpTheme?.primaryColor ?? widget.primaryColor);

    final effectiveSuccessColor = widget.successColor != const Color(0xFF22C55E)
        ? widget.successColor
        : (otpTheme?.successColor ?? widget.successColor);

    final effectiveTitleStyle = widget.titleStyle ??
        otpTheme?.titleStyle ??
        TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: effectiveHeadingTextColor,
        );

    final effectiveSubtitleStyle = widget.subtitleStyle ??
        otpTheme?.subtitleStyle ??
        TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: effectiveBodyTextColor,
        );

    final effectiveDigitStyle = widget.digitTextStyle ??
        otpTheme?.digitTextStyle ??
        TextStyle(
          fontSize: widget.boxHeight * 0.4,
          fontWeight: FontWeight.bold,
          color: effectiveHeadingTextColor,
        );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: effectiveCardBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            spreadRadius: 5,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          widget.headerBuilder != null
              ? widget.headerBuilder!(context, widget.isSuccess)
              : IgnorePointer(
                  ignoring: widget.isSuccess,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOut,
                    opacity: widget.isSuccess ? 0.0 : 1.0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          widget.title,
                          textAlign: TextAlign.center,
                          style: effectiveTitleStyle,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.subtitle,
                          textAlign: TextAlign.center,
                          style: effectiveSubtitleStyle,
                        ),
                      ],
                    ),
                  ),
                ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOutCubic,
            height: (widget.isVerifying || widget.isSuccess) ? 64 : 32,
          ),
          MotionOtpInput(
            length: widget.length,
            onCompleted: widget.onCompleted,
            onChanged: widget.onChanged,
            controller: widget.controller,
            focusNode: widget.focusNode,
            restoreOnResume: widget.restoreOnResume,
            boxHeight: widget.boxHeight,
            spacing: widget.spacing,
            borderRadius: widget.borderRadius,
            activeBorderColor: widget.isError
                ? widget.errorColor
                : effectivePrimaryColor,
            inactiveBorderColor: effectiveInactiveBorder,
            boxBackgroundColor: effectiveBoxBg,
            showLoadingAnimation: widget.isVerifying,
            showSuccessAnimation: widget.isSuccess,
            successColor: effectiveSuccessColor,
            onSuccessAnimationCompleted: _onCelebrationCompleted,
            textStyle: effectiveDigitStyle,
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOutCubic,
            height: (widget.isVerifying || widget.isSuccess) ? 64 : 32,
          ),
          widget.footerBuilder != null
              ? widget.footerBuilder!(context, widget.isSuccess, widget.isVerifying)
              : SizedBox(
                  height: 60,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.4),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: _buildFooter(otpTheme, effectiveBodyTextColor),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildFooter(OtpThemeData? otpTheme, Color bodyTextColor) {
    final effectiveSuccessColor = widget.successColor != const Color(0xFF22C55E)
        ? widget.successColor
        : (otpTheme?.successColor ?? widget.successColor);

    final effectivePrimaryColor = widget.primaryColor != const Color(0xFF3B82F6)
        ? widget.primaryColor
        : (otpTheme?.primaryColor ?? widget.primaryColor);

    final effectiveVerifiedStyle = widget.verifiedLabelStyle ??
        otpTheme?.verifiedLabelStyle ??
        TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: effectiveSuccessColor,
        );

    final effectiveResendHintStyle = widget.resendHintStyle ??
        otpTheme?.hintTextStyle ??
        TextStyle(fontSize: 14, color: bodyTextColor);

    final effectiveResendLabelStyle = widget.resendLabelStyle ??
        otpTheme?.resendLabelStyle ??
        otpTheme?.resendTextStyle ??
        TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: effectivePrimaryColor,
        );

    if (_showVerifiedLabel && widget.isSuccess) {
      return Row(
        key: const ValueKey('verified'),
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            widget.verifiedLabel,
            style: effectiveVerifiedStyle,
          ),
          const SizedBox(width: 6),
          Icon(Icons.lock_rounded, size: 15, color: effectiveSuccessColor),
        ],
      );
    }

    if (widget.isSuccess) {
      return const SizedBox.shrink(key: ValueKey('empty'));
    }

    if (widget.isVerifying) {
      return Center(
        key: const ValueKey('verifying'),
        child: MotionLoadingIndicator(size: 50.0, color: effectivePrimaryColor),
      );
    }

    if (widget.resendButtonBuilder != null) {
      return Container(
        key: const ValueKey('resend_custom'),
        child: widget.resendButtonBuilder!(context, widget.onResend),
      );
    }

    return Row(
      key: const ValueKey('resend'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          widget.resendHint,
          style: effectiveResendHintStyle,
        ),
        GestureDetector(
          onTap: widget.onResend,
          child: Text(
            widget.resendLabel,
            style: effectiveResendLabelStyle,
          ),
        ),
      ],
    );
  }
}
