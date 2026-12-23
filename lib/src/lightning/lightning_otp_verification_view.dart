import 'dart:async';
import 'package:flutter/material.dart';
import 'lightning_otp_input.dart';
import '../theme/otp_theme.dart';

/// A ready-made verification card built around [LightningOtpInput].
///
/// The card follows the state of the verification flow: the entered digits
/// light their boxes up with an electric discharge, [isVerifying] sends a
/// spark running around every outline, [isError] turns the discharge red and
/// shakes the row, and [isSuccess] plays the finale — the boxes merge into a
/// single verified box while the card itself lights up in [successColor] and
/// the copy switches to the verified headline.
class LightningOtpVerificationView extends StatefulWidget {
  /// Number of digits in the code.
  final int length;

  /// Called once the last digit is entered.
  final ValueChanged<String>? onCompleted;

  /// Called on every change of the entered value.
  final ValueChanged<String>? onChanged;

  /// Called when the resend label is tapped.
  final VoidCallback? onResend;

  /// Plays the success finale while true.
  final bool isSuccess;

  /// Turns the discharge red and shakes the row while true.
  final bool isError;

  /// Runs the spark around every box while true.
  final bool isVerifying;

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

  /// Background color of the card.
  final Color cardBackgroundColor;

  /// Fill color of the boxes.
  final Color boxBackgroundColor;

  /// Border color of an empty, unfocused box.
  final Color inactiveBorderColor;

  /// Border color of the box currently receiving input.
  final Color focusedBorderColor;

  /// Color of the electric discharge while typing.
  final Color glowColor;

  /// Accent color used for the resend label.
  final Color primaryColor;

  /// Color of the finale discharge and of the verified copy.
  final Color successColor;

  /// Color of the discharge while [isError] is true.
  final Color errorColor;

  /// Color of the headline.
  final Color headingTextColor;

  /// Color of the supporting copy.
  final Color bodyTextColor;

  /// Headline shown while the code is being entered.
  final String title;

  /// Supporting copy shown while the code is being entered.
  /// Defaults to a sentence mentioning [length].
  final String? subtitle;

  /// Headline shown once the finale has played.
  final String successTitle;

  /// Supporting copy shown once the finale has played.
  final String successSubtitle;

  /// Label shown above the resend action.
  final String resendHint;

  /// Label of the resend action.
  final String resendLabel;

  /// Label shown while [isVerifying] is true.
  final String verifyingLabel;

  /// Label shown once the finale has played.
  final String verifiedLabel;

  /// Custom text style for the primary title.
  final TextStyle? titleStyle;

  /// Custom text style for the subtitle.
  final TextStyle? subtitleStyle;

  /// Custom text style for the success title.
  final TextStyle? successTitleStyle;

  /// Custom text style for the success subtitle.
  final TextStyle? successSubtitleStyle;

  /// Custom text style for the resend hint.
  final TextStyle? resendHintStyle;

  /// Custom text style for the resend label.
  final TextStyle? resendLabelStyle;

  /// Custom text style for the verifying status label.
  final TextStyle? verifyingLabelStyle;

  /// Custom text style for the verified status label.
  final TextStyle? verifiedLabelStyle;

  /// Explicitly toggles dark or light theme colors.
  /// If null, auto-detects theme based on [cardBackgroundColor] luminance.
  final bool? isDark;

  /// Custom text style for the entered digits in the OTP boxes.
  final TextStyle? digitTextStyle;

  /// Called when the continue button is tapped.
  final VoidCallback? onContinue;

  /// Whether a continue button is shown instead of the verified lock label.
  final bool showContinueButton;

  /// Label of the continue button.
  final String continueLabel;

  /// Custom text style for the continue button.
  final TextStyle? continueLabelStyle;

  /// Builds the locked resend label. Receives seconds remaining.
  final String Function(int secondsLeft)? resendCountdownBuilder;

  /// How long the resend action stays locked.
  final Duration resendCooldown;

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
    int secondsLeft,
  )? resendButtonBuilder;

  /// Creates a [LightningOtpVerificationView].
  const LightningOtpVerificationView({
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
    this.boxHeight = 72.0,
    this.spacing = 16.0,
    this.borderRadius = 18.0,
    this.cardBackgroundColor = const Color(0xFFF7F7F8),
    this.boxBackgroundColor = const Color(0xFFFFFFFF),
    this.inactiveBorderColor = const Color(0xFFE5E7EB),
    this.focusedBorderColor = const Color(0xFF111827),
    this.glowColor = const Color(0xFFF59E0B),
    this.primaryColor = const Color(0xFFF59E0B),
    this.successColor = const Color(0xFF22C55E),
    this.errorColor = const Color(0xFFEF4444),
    this.headingTextColor = const Color(0xFF111827),
    this.bodyTextColor = const Color(0xFF6B7280),
    this.title = 'Verify Identity',
    this.subtitle,
    this.successTitle = 'Verified Successfully',
    this.successSubtitle = 'Your phone number has been verified',
    this.resendHint = "If you didn't receive OTP click ",
    this.resendLabel = 'resend',
    this.verifyingLabel = 'Electric flow active',
    this.verifiedLabel = 'Verified and secure',
    this.isDark,
    this.titleStyle,
    this.subtitleStyle,
    this.successTitleStyle,
    this.successSubtitleStyle,
    this.resendHintStyle,
    this.resendLabelStyle,
    this.verifyingLabelStyle,
    this.verifiedLabelStyle,
    this.digitTextStyle,
    this.onContinue,
    this.showContinueButton = false,
    this.continueLabel = 'Continue',
    this.continueLabelStyle,
    this.resendCountdownBuilder,
    this.resendCooldown = const Duration(seconds: 30),
    this.headerBuilder,
    this.footerBuilder,
    this.resendButtonBuilder,
  });

  @override
  State<LightningOtpVerificationView> createState() =>
      _LightningOtpVerificationViewState();
}

class _LightningOtpVerificationViewState
    extends State<LightningOtpVerificationView> {
  bool _showVerifiedCopy = false;

  Timer? _countdown;
  int _secondsLeft = 0;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _countdown?.cancel();
    _secondsLeft = widget.resendCooldown.inSeconds;
    if (_secondsLeft <= 0) return;
    setState(() {});
    _countdown = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_secondsLeft > 0) _secondsLeft--;
        if (_secondsLeft == 0) _countdown?.cancel();
      });
    });
  }

  void _handleResend() {
    widget.onResend?.call();
    _startCountdown();
  }

  @override
  void didUpdateWidget(covariant LightningOtpVerificationView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isSuccess && oldWidget.isSuccess) {
      setState(() => _showVerifiedCopy = false);
      _startCountdown();
    }
    if (widget.isSuccess && !oldWidget.isSuccess) _countdown?.cancel();
    if (widget.resendCooldown != oldWidget.resendCooldown) _startCountdown();
  }

  @override
  void dispose() {
    _countdown?.cancel();
    super.dispose();
  }

  void _onFinaleCompleted() {
    if (mounted) setState(() => _showVerifiedCopy = true);
  }

  Color get _accent => widget.isError
      ? widget.errorColor
      : widget.isSuccess
      ? widget.successColor
      : widget.glowColor;

  @override
  Widget build(BuildContext context) {
    final verified = widget.isSuccess && _showVerifiedCopy;
    final otpTheme = OtpTheme.of(context);

    final rawCardBg = widget.cardBackgroundColor != const Color(0xFFF7F7F8)
        ? widget.cardBackgroundColor
        : (otpTheme?.cardBackgroundColor ?? widget.cardBackgroundColor);

    final isDarkTheme = widget.isDark ?? (rawCardBg.computeLuminance() < 0.5);

    final effectiveCardBg = widget.cardBackgroundColor != const Color(0xFFF7F7F8)
        ? widget.cardBackgroundColor
        : (otpTheme?.cardBackgroundColor ?? (isDarkTheme ? const Color(0xFF1E293B) : const Color(0xFFF7F7F8)));

    final effectiveBoxBg = widget.boxBackgroundColor != const Color(0xFFFFFFFF)
        ? widget.boxBackgroundColor
        : (otpTheme?.boxBackgroundColor ?? (isDarkTheme ? const Color(0xFF0F172A) : const Color(0xFFFFFFFF)));

    final effectiveInactiveBorder = widget.inactiveBorderColor != const Color(0xFFE5E7EB)
        ? widget.inactiveBorderColor
        : (otpTheme?.defaultBorderColor ?? (isDarkTheme ? const Color(0x33FFFFFF) : const Color(0xFFE5E7EB)));

    final effectiveFocusedBorder = widget.focusedBorderColor != const Color(0xFF111827)
        ? widget.focusedBorderColor
        : (isDarkTheme ? Colors.white : const Color(0xFF111827));

    final effectiveHeadingTextColor = widget.headingTextColor != const Color(0xFF111827)
        ? widget.headingTextColor
        : (otpTheme?.headingTextColor ?? (isDarkTheme ? Colors.white : const Color(0xFF111827)));

    final effectiveBodyTextColor = widget.bodyTextColor != const Color(0xFF6B7280)
        ? widget.bodyTextColor
        : (otpTheme?.bodyTextColor ?? (isDarkTheme ? const Color(0xB3FFFFFF) : const Color(0xFF6B7280)));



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

    final effectiveSuccessTitleStyle = widget.successTitleStyle ??
        otpTheme?.successTitleStyle ??
        TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: effectiveSuccessColor,
        );

    final effectiveSubtitleStyle = widget.subtitleStyle ??
        otpTheme?.subtitleStyle ??
        TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: effectiveBodyTextColor,
        );

    final effectiveSuccessSubtitleStyle = widget.successSubtitleStyle ??
        otpTheme?.successSubtitleStyle ??
        TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: effectiveBodyTextColor,
        );

    final effectiveDigitStyle = widget.digitTextStyle ??
        otpTheme?.digitTextStyle ??
        TextStyle(
          fontSize: widget.boxHeight * 0.42,
          fontWeight: FontWeight.bold,
          color: effectiveHeadingTextColor,
        );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: effectiveCardBg,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: _accent.withValues(alpha: widget.isSuccess ? 0.35 : 0.0),
            blurRadius: 48,
            spreadRadius: 6,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          widget.headerBuilder != null
              ? widget.headerBuilder!(context, verified)
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: Column(
                    key: ValueKey(verified),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        verified ? widget.successTitle : widget.title,
                        textAlign: TextAlign.center,
                        style: verified ? effectiveSuccessTitleStyle : effectiveTitleStyle,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        verified
                            ? widget.successSubtitle
                            : widget.subtitle ??
                                'Enter the ${widget.length}-digit code sent to your device',
                        textAlign: TextAlign.center,
                        style: verified ? effectiveSuccessSubtitleStyle : effectiveSubtitleStyle,
                      ),
                    ],
                  ),
                ),
          const SizedBox(height: 32),
          LightningOtpInput(
            length: widget.length,
            onCompleted: widget.onCompleted,
            onChanged: widget.onChanged,
            controller: widget.controller,
            focusNode: widget.focusNode,
            restoreOnResume: widget.restoreOnResume,
            boxHeight: widget.boxHeight,
            spacing: widget.spacing,
            borderRadius: widget.borderRadius,
            glowColor: widget.glowColor,
            idleBorderColor: effectiveInactiveBorder,
            focusedBorderColor: effectiveFocusedBorder,
            boxBackgroundColor: effectiveBoxBg,
            successColor: effectiveSuccessColor,
            errorColor: widget.errorColor,
            showLoadingAnimation: widget.isVerifying,
            showSuccessAnimation: widget.isSuccess,
            isError: widget.isError,
            onSuccessAnimationCompleted: _onFinaleCompleted,
            textStyle: effectiveDigitStyle,
          ),
          const SizedBox(height: 32),
          widget.footerBuilder != null
              ? widget.footerBuilder!(context, verified, widget.isVerifying)
              : SizedBox(
                  height: 24,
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
                    child: _buildFooter(verified, otpTheme, effectiveBodyTextColor),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildFooter(bool verified, OtpThemeData? otpTheme, Color bodyTextColor) {
    final effectiveSuccessColor = widget.successColor != const Color(0xFF22C55E)
        ? widget.successColor
        : (otpTheme?.successColor ?? widget.successColor);

    final effectivePrimaryColor = widget.primaryColor != const Color(0xFFF59E0B)
        ? widget.primaryColor
        : (otpTheme?.primaryColor ?? widget.primaryColor);

    final effectiveVerifiedStyle =
        widget.verifiedLabelStyle ??
        otpTheme?.verifiedLabelStyle ??
        TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: effectiveSuccessColor,
        );

    final effectiveVerifyingStyle =
        widget.verifyingLabelStyle ??
        otpTheme?.verifyingLabelStyle ??
        TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: widget.glowColor,
        );

    final effectiveResendHintStyle = widget.resendHintStyle ??
        otpTheme?.hintTextStyle ??
        TextStyle(fontSize: 14, color: bodyTextColor);

    final effectiveResendLabelStyle =
        widget.resendLabelStyle ??
        otpTheme?.resendTextStyle ??
        TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: effectivePrimaryColor,
        );

    if (verified) {
      return Row(
        key: const ValueKey('verified'),
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_rounded, size: 16, color: effectiveSuccessColor),
          const SizedBox(width: 6),
          Text(widget.verifiedLabel, style: effectiveVerifiedStyle),
        ],
      );
    }

    if (widget.isSuccess && widget.showContinueButton) {
      return Center(
        key: const ValueKey('continue'),
        child: TextButton(
          onPressed: widget.onContinue,
          child: Text(
            widget.continueLabel,
            style: widget.continueLabelStyle ??
                otpTheme?.continueLabelStyle ??
                otpTheme?.actionButtonStyle ??
                TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: effectiveSuccessColor),
          ),
        ),
      );
    }

    if (widget.isSuccess) {
      return const SizedBox.shrink(key: ValueKey('empty'));
    }

    if (widget.isVerifying) {
      return Row(
        key: const ValueKey('verifying'),
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bolt_rounded, size: 16, color: widget.glowColor),
          const SizedBox(width: 6),
          Text(widget.verifyingLabel, style: effectiveVerifyingStyle),
        ],
      );
    }

    final locked = _secondsLeft > 0;
    if (widget.resendButtonBuilder != null) {
      return Container(
        key: const ValueKey('resend_custom'),
        child: widget.resendButtonBuilder!(
          context,
          locked ? null : _handleResend,
          _secondsLeft,
        ),
      );
    }
    final resendLabel = locked
        ? (widget.resendCountdownBuilder?.call(_secondsLeft) ??
            'Resend in ${_secondsLeft}s')
        : widget.resendLabel;
    return Row(
      key: const ValueKey('resend'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            widget.resendHint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: effectiveResendHintStyle,
          ),
        ),
        GestureDetector(
          onTap: locked ? null : _handleResend,
          child: Text(resendLabel, style: effectiveResendLabelStyle),
        ),
      ],
    );
  }
}
