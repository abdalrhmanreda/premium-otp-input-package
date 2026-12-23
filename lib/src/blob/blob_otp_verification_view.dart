import 'dart:async';
import 'package:flutter/material.dart';
import 'blob_otp_input.dart';
import '../theme/otp_theme.dart';

/// A ready-made verification sheet built around [BlobOtpInput].
///
/// The card carries the whole flow: a chomping blob mascot that hatches from
/// the first slot, eats its way across the entered digits, and morphs into the
/// verified badge — plus a resend action with countdown and the
/// "Verified Successfully" copy.
class BlobOtpVerificationView extends StatefulWidget {
  /// Number of digits in the code.
  final int length;

  /// Called once the last digit is entered.
  final ValueChanged<String>? onCompleted;

  /// Called on every change of the entered value.
  final ValueChanged<String>? onChanged;

  /// Called when the resend action is tapped.
  final VoidCallback? onResend;

  /// Called when the continue button is tapped.
  final VoidCallback? onContinue;

  /// Plays the success finale while true.
  final bool isSuccess;

  /// Shakes the row and turns the blob red while true.
  final bool isError;

  /// Triggers the blob absorption → loading sequence while true.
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

  /// Height of a single slot.
  final double boxHeight;

  /// Horizontal gap between two slots.
  final double spacing;

  /// Corner radius of the slots.
  final double borderRadius;

  /// Background color of the card.
  final Color cardBackgroundColor;

  /// Fill color of the slots.
  final Color slotBackgroundColor;

  /// Color of the hairline border around a slot.
  final Color slotBorderColor;

  /// Color of the blob.
  final Color blobColor;

  /// Color of the verified state.
  final Color successColor;

  /// Color used during error.
  final Color errorColor;

  /// Color of the headline.
  final Color headingTextColor;

  /// Color of the supporting copy.
  final Color bodyTextColor;

  /// Headline shown while entering code.
  final String title;

  /// Supporting copy shown while entering code.
  final String? subtitle;

  /// Where the code was sent.
  final String? destination;

  /// Headline shown after verification.
  final String successTitle;

  /// Supporting copy shown after verification.
  final String successSubtitle;

  /// Label shown left of the resend action.
  final String resendHint;

  /// Label of the resend action.
  final String resendLabel;

  /// Builds the locked resend label.
  final String Function(int secondsLeft)? resendCountdownBuilder;

  /// How long the resend action stays locked.
  final Duration resendCooldown;

  /// Label shown while verifying.
  final String verifyingLabel;

  /// Label shown under the badge once verified.
  final String verifiedLabel;

  /// Custom text style for [verifiedLabel].
  final TextStyle? verifiedLabelStyle;

  /// Label of the continue button.
  final String continueLabel;

  /// Whether the verified footer shows a continue button instead of the
  /// [verifiedLabel] lock row.
  final bool showContinueButton;

  /// Code offered by autofill.
  final String? autofillCode;

  /// Sender shown in autofill toast.
  final String autofillSender;

  /// Delay before autofill toast appears.
  final Duration autofillDelay;

  /// Delay between digits when autofilling.
  final Duration autofillStagger;

  /// Toggles dark or light theme.
  final bool? isDark;

  /// Custom text style for title.
  final TextStyle? titleStyle;

  /// Custom text style for subtitle.
  final TextStyle? subtitleStyle;

  /// Custom text style for success title.
  final TextStyle? successTitleStyle;

  /// Custom text style for success subtitle.
  final TextStyle? successSubtitleStyle;

  /// Custom text style for resend hint.
  final TextStyle? resendHintStyle;

  /// Custom text style for resend label.
  final TextStyle? resendLabelStyle;

  /// Custom text style for verifying status.
  final TextStyle? verifyingLabelStyle;

  /// Custom text style for continue button.
  final TextStyle? continueLabelStyle;

  /// Custom text style for entered digits.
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
    int secondsLeft,
  )? resendButtonBuilder;

  /// Creates a [BlobOtpVerificationView].
  const BlobOtpVerificationView({
    super.key,
    this.length = 4,
    this.onCompleted,
    this.onChanged,
    this.onResend,
    this.onContinue,
    this.isSuccess = false,
    this.isError = false,
    this.isVerifying = false,
    this.controller,
    this.focusNode,
    this.restoreOnResume = true,
    this.boxHeight = 76.0,
    this.spacing = 14.0,
    this.borderRadius = 20.0,
    this.cardBackgroundColor = const Color(0xFF111118),
    this.slotBackgroundColor = const Color(0xFF14141C),
    this.slotBorderColor = const Color(0xFF2A2A3A),
    this.blobColor = const Color(0xFFFF6A2A),
    this.successColor = const Color(0xFF30D158),
    this.errorColor = const Color(0xFFF43F5E),
    this.headingTextColor = const Color(0xFFF3F3F8),
    this.bodyTextColor = const Color(0xFF9A9AB4),
    this.title = "Let's verify your number",
    this.subtitle,
    this.destination,
    this.successTitle = 'Verified Successfully',
    this.successSubtitle = 'Your number has been verified.',
    this.resendHint = "Didn't receive the code?",
    this.resendLabel = 'Resend',
    this.resendCountdownBuilder,
    this.resendCooldown = const Duration(seconds: 30),
    this.verifyingLabel = 'Verifying your code',
    this.verifiedLabel = 'Verified and Secure',
    this.verifiedLabelStyle,
    this.continueLabel = 'Continue',
    this.showContinueButton = false,
    this.autofillCode,
    this.autofillSender = 'BLOB',
    this.autofillDelay = const Duration(milliseconds: 1400),
    this.autofillStagger = const Duration(milliseconds: 110),
    this.isDark,
    this.titleStyle,
    this.subtitleStyle,
    this.successTitleStyle,
    this.successSubtitleStyle,
    this.resendHintStyle,
    this.resendLabelStyle,
    this.verifyingLabelStyle,
    this.continueLabelStyle,
    this.digitTextStyle,
    this.headerBuilder,
    this.footerBuilder,
    this.resendButtonBuilder,
  });

  @override
  State<BlobOtpVerificationView> createState() =>
      _BlobOtpVerificationViewState();
}

class _BlobOtpVerificationViewState extends State<BlobOtpVerificationView> {
  TextEditingController? _ownedController;

  bool _showVerifiedCopy = false;

  Timer? _countdown;
  int _secondsLeft = 0;

  TextEditingController get _controller =>
      widget.controller ?? (_ownedController ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void didUpdateWidget(covariant BlobOtpVerificationView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!widget.isSuccess && oldWidget.isSuccess) {
      setState(() => _showVerifiedCopy = false);
      _startCountdown();
    }

    if (widget.isSuccess && !oldWidget.isSuccess) {
      _countdown?.cancel();
    }

    if (widget.resendCooldown != oldWidget.resendCooldown) {
      _startCountdown();
    }
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _ownedController?.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _countdown?.cancel();
    _secondsLeft = widget.resendCooldown.inSeconds;
    if (_secondsLeft <= 0) return;

    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }


  void _handleResend() {
    widget.onResend?.call();
    _startCountdown();
  }

  void _onFinaleCompleted() {
    if (mounted) setState(() => _showVerifiedCopy = true);
  }

  Color get _accent => widget.isError
      ? widget.errorColor
      : widget.isSuccess
          ? widget.successColor
          : widget.blobColor;

  @override
  Widget build(BuildContext context) {
    final verified = widget.isSuccess && _showVerifiedCopy;
    final otpTheme = OtpTheme.of(context);

    final rawCardBg = widget.cardBackgroundColor != const Color(0xFF111118)
        ? widget.cardBackgroundColor
        : (otpTheme?.cardBackgroundColor ?? widget.cardBackgroundColor);

    final isDarkTheme = widget.isDark ?? (rawCardBg.computeLuminance() < 0.5);

    final effectiveCardBg = widget.cardBackgroundColor != const Color(0xFF111118)
        ? widget.cardBackgroundColor
        : (otpTheme?.cardBackgroundColor ??
            (isDarkTheme ? const Color(0xFF111118) : const Color(0xFFFFFFFF)));

    final effectiveSlotBg = widget.slotBackgroundColor != const Color(0xFF14141C)
        ? widget.slotBackgroundColor
        : (otpTheme?.boxBackgroundColor ??
            (isDarkTheme ? const Color(0xFF14141C) : const Color(0xFFF1F5F9)));

    final effectiveSlotBorder = widget.slotBorderColor != const Color(0xFF2A2A3A)
        ? widget.slotBorderColor
        : (otpTheme?.defaultBorderColor ??
            (isDarkTheme ? const Color(0xFF2A2A3A) : const Color(0xFFE2E8F0)));

    final effectiveHeadingColor =
        widget.headingTextColor != const Color(0xFFF3F3F8)
            ? widget.headingTextColor
            : (otpTheme?.headingTextColor ??
                (isDarkTheme
                    ? const Color(0xFFF3F3F8)
                    : const Color(0xFF0F172A)));

    final effectiveBodyColor = widget.bodyTextColor != const Color(0xFF9A9AB4)
        ? widget.bodyTextColor
        : (otpTheme?.bodyTextColor ??
            (isDarkTheme ? const Color(0xFF9A9AB4) : const Color(0xFF64748B)));

    final effectiveBlobColor = widget.blobColor != const Color(0xFFFF6A2A)
        ? widget.blobColor
        : (otpTheme?.glowColor ??
            otpTheme?.primaryColor ??
            (isDarkTheme
                ? const Color(0xFFFF6A2A)
                : const Color(0xFFE85D21)));

    final effectiveSuccessColor = widget.successColor != const Color(0xFF30D158)
        ? widget.successColor
        : (otpTheme?.successColor ??
            (isDarkTheme ? const Color(0xFF30D158) : const Color(0xFF28B94B)));

    final effectiveDigitStyle = widget.digitTextStyle ??
        otpTheme?.digitTextStyle ??
        TextStyle(
          fontSize: widget.boxHeight * 0.42,
          fontWeight: FontWeight.w600,
          color: effectiveHeadingColor,
        );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: effectiveCardBg,
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(
                effectiveCardBg, _accent, widget.isSuccess ? 0.18 : 0.08)!,
            effectiveCardBg,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withValues(alpha: isDarkTheme ? 0.45 : 0.08),
            blurRadius: 40,
            offset: const Offset(0, 18),
          ),
          BoxShadow(
            color:
                _accent.withValues(alpha: widget.isSuccess ? 0.28 : 0.10),
            blurRadius: 60,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 46,
              height: 4,
              decoration: BoxDecoration(
                color: isDarkTheme
                    ? Colors.white.withValues(alpha: 0.10)
                    : Colors.black.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 26),
          widget.headerBuilder != null
              ? widget.headerBuilder!(context, verified)
              : _buildCopy(
                  verified, otpTheme, effectiveHeadingColor, effectiveBodyColor),
          const SizedBox(height: 28),
          BlobOtpInput(
            length: widget.length,
            onCompleted: widget.onCompleted,
            onChanged: widget.onChanged,
            controller: _controller,
            focusNode: widget.focusNode,
            restoreOnResume: widget.restoreOnResume,
            boxHeight: widget.boxHeight,
            spacing: widget.spacing,
            borderRadius: widget.borderRadius,
            blobColor: effectiveBlobColor,
            slotBackgroundColor: effectiveSlotBg,
            slotBorderColor: effectiveSlotBorder,
            successColor: effectiveSuccessColor,
            errorColor: widget.errorColor,
            showLoadingAnimation: widget.isVerifying,
            showSuccessAnimation: widget.isSuccess,
            isError: widget.isError,
            isDark: isDarkTheme,
            onSuccessAnimationCompleted: _onFinaleCompleted,
            textStyle: effectiveDigitStyle,
          ),
          const SizedBox(height: 26),
          widget.footerBuilder != null
              ? widget.footerBuilder!(context, verified, widget.isVerifying)
              : _buildFooter(verified, otpTheme, isDarkTheme, effectiveBodyColor,
                  effectiveBlobColor, effectiveSuccessColor),
        ],
      ),
    );
  }

  Widget _buildCopy(bool verified, OtpThemeData? otpTheme, Color headingColor,
      Color bodyColor) {
    final effectiveTitleStyle = widget.titleStyle ??
        otpTheme?.titleStyle ??
        TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: headingColor,
        );

    final effectiveSuccessTitleStyle = widget.successTitleStyle ??
        otpTheme?.successTitleStyle ??
        TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: headingColor,
        );

    final effectiveSuccessSubtitleStyle = widget.successSubtitleStyle ??
        otpTheme?.successSubtitleStyle ??
        TextStyle(
          fontSize: 14,
          color: bodyColor,
        );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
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
          verified
              ? Text(
                  widget.successSubtitle,
                  textAlign: TextAlign.center,
                  style: effectiveSuccessSubtitleStyle,
                )
              : _buildSubtitle(otpTheme, headingColor, bodyColor),
        ],
      ),
    );
  }

  Widget _buildSubtitle(
      OtpThemeData? otpTheme, Color headingColor, Color bodyColor) {
    final style = widget.subtitleStyle ??
        otpTheme?.subtitleStyle ??
        TextStyle(fontSize: 14, color: bodyColor);

    if (widget.subtitle != null) {
      return Text(widget.subtitle!,
          textAlign: TextAlign.center, style: style);
    }

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: "We've sent a ${widget.length}-digit code to "),
          TextSpan(
            text: widget.destination ?? 'your phone',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: headingColor,
            ),
          ),
          const TextSpan(text: ".\nIt'll auto-verify once entered."),
        ],
      ),
      textAlign: TextAlign.center,
      style: style,
    );
  }

  Widget _buildFooter(bool verified, OtpThemeData? otpTheme, bool isDarkTheme,
      Color bodyColor, Color blobColor, Color successColor) {
    return SizedBox(
      height: 52,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.4),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: _buildFooterContent(
            verified, otpTheme, isDarkTheme, bodyColor, blobColor, successColor),
      ),
    );
  }

  Widget _buildFooterContent(bool verified, OtpThemeData? otpTheme,
      bool isDarkTheme, Color bodyColor, Color blobColor, Color successColor) {
    final effectiveVerifyingStyle = widget.verifyingLabelStyle ??
        otpTheme?.verifyingLabelStyle ??
        TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: blobColor,
        );

    final effectiveResendHintStyle = widget.resendHintStyle ??
        otpTheme?.hintTextStyle ??
        TextStyle(fontSize: 14, color: bodyColor);

    final effectiveResendLabelStyle =
        widget.resendLabelStyle ?? otpTheme?.resendLabelStyle ?? otpTheme?.resendTextStyle;

    if (verified) {
      if (!widget.showContinueButton) {
        return Row(
          key: const ValueKey('verified'),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_rounded, size: 15, color: successColor),
            const SizedBox(width: 6),
            Text(
              widget.verifiedLabel,
              style: widget.verifiedLabelStyle ??
                  TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: successColor,
                  ),
            ),
          ],
        );
      }
      return _BlobContinueButton(
        key: const ValueKey('continue'),
        label: widget.continueLabel,
        color: successColor,
        isDark: isDarkTheme,
        textStyle: widget.continueLabelStyle ?? otpTheme?.actionButtonStyle,
        onPressed: widget.onContinue,
      );
    }

    if (widget.isSuccess) {
      return const SizedBox.shrink(key: ValueKey('empty'));
    }

    if (widget.isVerifying) {
      return Text(
        widget.verifyingLabel,
        key: const ValueKey('verifying'),
        textAlign: TextAlign.center,
        style: effectiveVerifyingStyle,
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
    final label = locked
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
        const SizedBox(width: 10),
        _BlobResendChip(
          label: label,
          locked: locked,
          color: locked ? bodyColor : blobColor,
          isDark: isDarkTheme,
          textStyle: effectiveResendLabelStyle,
          onTap: locked ? null : _handleResend,
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Private helper widgets
// ─────────────────────────────────────────────────────────────────────────────

class _BlobResendChip extends StatelessWidget {
  final String label;
  final bool locked;
  final Color color;
  final bool isDark;
  final TextStyle? textStyle;
  final VoidCallback? onTap;

  const _BlobResendChip({
    required this.label,
    required this.locked,
    required this.color,
    this.isDark = true,
    this.textStyle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = textStyle ??
        TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: color,
        );

    return Material(
      color: isDark
          ? Colors.white.withValues(alpha: 0.04)
          : Colors.black.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                locked
                    ? Icons.hourglass_bottom_rounded
                    : Icons.refresh_rounded,
                size: 14,
                color: color,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: effectiveStyle.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BlobContinueButton extends StatelessWidget {
  final String label;
  final Color color;
  final bool isDark;
  final TextStyle? textStyle;
  final VoidCallback? onPressed;

  const _BlobContinueButton({
    super.key,
    required this.label,
    required this.color,
    this.isDark = true,
    this.textStyle,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = textStyle ??
        TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: isDark ? color : Colors.white,
        );

    return Center(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: isDark ? 0.35 : 0.25),
              blurRadius: 24,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Material(
          color: isDark ? color.withValues(alpha: 0.16) : color,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 44, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: isDark
                    ? Border.all(color: color.withValues(alpha: 0.55))
                    : null,
              ),
              child: Text(
                label,
                style: effectiveStyle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
