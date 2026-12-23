import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/otp_theme.dart';
import 'nexus_otp_input.dart';

/// A ready-made dark verification sheet built around [NexusOtpInput].
///
/// The sheet carries the whole flow: the copy, the row of nodes, and a resend
/// action. While [isVerifying] runs, arcs lap every node; when [isSuccess]
/// arrives the nodes break out of the row into the lattice and collapse into
/// the verified node, and the copy switches to the verified headline.
///
/// Colors and text styles fall back to the nearest [OtpTheme] before the dark
/// defaults, so a themed app only has to set them once.
class NexusOtpVerificationView extends StatefulWidget {
  /// Number of digits in the code.
  final int length;

  /// Called once the last digit is entered.
  final ValueChanged<String>? onCompleted;

  /// Called on every change of the entered value.
  final ValueChanged<String>? onChanged;

  /// Called when the resend action is tapped.
  final VoidCallback? onResend;

  /// Plays the lattice finale while true.
  final bool isSuccess;

  /// Turns the accent red and shakes the row while true.
  final bool isError;

  /// Runs the arcs around every node while true.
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

  /// Height of a single node in the row.
  final double boxHeight;

  /// Horizontal gap between two nodes.
  final double spacing;

  /// Corner radius of the nodes.
  final double borderRadius;

  /// Background color of the sheet.
  final Color? cardBackgroundColor;

  /// Fill color of the nodes.
  final Color? boxBackgroundColor;

  /// Color of the resting hairline border.
  final Color? borderColor;

  /// Color of the glow, the lit borders and the caret.
  final Color? accentColor;

  /// Color of the wires drawn between the lattice nodes.
  final Color? linkColor;

  /// Color of the verified node, the shards and the verified copy.
  final Color? successColor;

  /// Color the accent turns to while [isError] is true.
  final Color? errorColor;

  /// Color of the headline.
  final Color? headingTextColor;

  /// Color of the supporting copy.
  final Color? bodyTextColor;

  /// Style of the headline.
  final TextStyle? titleStyle;

  /// Style of the supporting copy.
  final TextStyle? subtitleStyle;

  /// Style of the digits.
  final TextStyle? digitTextStyle;

  /// Style of the success headline.
  final TextStyle? successTitleStyle;

  /// Style of the success subtitle.
  final TextStyle? successSubtitleStyle;

  /// Style of the resend hint text.
  final TextStyle? resendHintStyle;

  /// Style of the resend label button.
  final TextStyle? resendLabelStyle;

  /// Style of the verifying label.
  final TextStyle? verifyingLabelStyle;

  /// Style of the verified label.
  final TextStyle? verifiedLabelStyle;

  /// Explicitly toggles dark or light theme colors.
  /// If null, auto-detects theme based on [cardBackgroundColor] luminance.
  final bool? isDark;

  /// Headline shown while the code is being entered.
  final String title;

  /// Supporting copy shown while the code is being entered. When null a
  /// sentence is built from [length].
  final String? subtitle;

  /// Headline shown once the finale has played.
  final String successTitle;

  /// Supporting copy shown once the finale has played.
  final String successSubtitle;

  /// Label shown left of the resend action.
  final String resendHint;

  /// Label of the resend action.
  final String resendLabel;

  /// Label shown while [isVerifying] is true.
  final String verifyingLabel;

  /// Label shown once the finale has played.
  final String verifiedLabel;

  /// Whether the grabber bar is drawn at the top of the sheet.
  final bool showHandle;

  /// Called when the continue button is tapped.
  final VoidCallback? onContinue;

  /// Whether a continue button is shown instead of the lock label after success.
  final bool showContinueButton;

  /// Label of the continue button.
  final String continueLabel;

  /// Custom text style for the continue button.
  final TextStyle? continueLabelStyle;

  /// Builds the locked resend label. Receives the seconds remaining.
  final String Function(int secondsLeft)? resendCountdownBuilder;

  /// How long the resend action stays locked after it is tapped.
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

  /// Creates a [NexusOtpVerificationView].
  const NexusOtpVerificationView({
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
    this.boxHeight = 66.0,
    this.spacing = 14.0,
    this.borderRadius = 18.0,
    this.cardBackgroundColor,
    this.boxBackgroundColor,
    this.borderColor,
    this.accentColor,
    this.linkColor,
    this.successColor,
    this.errorColor,
    this.headingTextColor,
    this.bodyTextColor,
    this.isDark,
    this.titleStyle,
    this.subtitleStyle,
    this.digitTextStyle,
    this.successTitleStyle,
    this.successSubtitleStyle,
    this.resendHintStyle,
    this.resendLabelStyle,
    this.verifyingLabelStyle,
    this.verifiedLabelStyle,
    this.title = "Let's verify your number",
    this.subtitle,
    this.successTitle = 'Verified Successfully',
    this.successSubtitle = 'Your number has been verified.',
    this.resendHint = "Didn't receive the code? ",
    this.resendLabel = 'Resend',
    this.verifyingLabel = 'Verifying your code',
    this.verifiedLabel = 'Verified and Secure',
    this.showHandle = true,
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
  State<NexusOtpVerificationView> createState() =>
      _NexusOtpVerificationViewState();
}

class _NexusOtpVerificationViewState extends State<NexusOtpVerificationView> {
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
  void didUpdateWidget(covariant NexusOtpVerificationView oldWidget) {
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

  @override
  Widget build(BuildContext context) {
    final theme = OtpTheme.of(context);
    final verified = widget.isSuccess && _showVerifiedCopy;

    final rawCardBg = widget.cardBackgroundColor ??
        theme?.cardBackgroundColor ??
        const Color(0xFF1C1C1E);

    final isDarkTheme = widget.isDark ?? (rawCardBg.computeLuminance() < 0.5);

    final cardBg = widget.cardBackgroundColor ??
        theme?.cardBackgroundColor ??
        (isDarkTheme ? const Color(0xFF1C1C1E) : const Color(0xFFFFFFFF));

    final boxBg = widget.boxBackgroundColor ??
        theme?.boxBackgroundColor ??
        (isDarkTheme ? const Color(0xFF1F1F22) : const Color(0xFFF3F4F6));

    final borderColor = widget.borderColor ??
        theme?.defaultBorderColor ??
        (isDarkTheme ? const Color(0xFF34343A) : const Color(0xFFE5E7EB));

    final accent =
        widget.accentColor ?? theme?.glowColor ?? const Color(0xFFFF453A);
    final linkColor = widget.linkColor ?? (isDarkTheme ? const Color(0xFF52525B) : const Color(0xFFCBD5E1));
    final success =
        widget.successColor ?? theme?.successColor ?? const Color(0xFF3DDC84);
    final error =
        widget.errorColor ?? theme?.errorColor ?? const Color(0xFFFF453A);

    final isDarkCard = isDarkTheme;
    final headingColor = widget.headingTextColor ??
        theme?.headingTextColor ??
        (isDarkCard ? Colors.white : const Color(0xFF111827));
    final bodyColor = widget.bodyTextColor ??
        theme?.bodyTextColor ??
        (isDarkCard ? const Color(0xFF8E8E93) : const Color(0xFF6B7280));

    final titleStyle = widget.titleStyle ??
        theme?.titleStyle ??
        TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: headingColor,
        );
    final subtitleStyle = widget.subtitleStyle ??
        theme?.subtitleStyle ??
        TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: bodyColor,
          height: 1.45,
        );
    final digitStyle = widget.digitTextStyle ??
        theme?.digitTextStyle ??
        TextStyle(
          fontSize: widget.boxHeight * 0.42,
          fontWeight: FontWeight.w600,
          color: isDarkCard ? const Color(0xFFF5F5F7) : const Color(0xFF0F172A),
        );

    final successTStyle = widget.successTitleStyle ??
        theme?.successTitleStyle ??
        titleStyle.copyWith(color: success);
    final successSStyle = widget.successSubtitleStyle ??
        theme?.successSubtitleStyle ??
        subtitleStyle;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 30),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDarkCard ? 0.4 : 0.08),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showHandle)
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          widget.headerBuilder != null
              ? widget.headerBuilder!(context, verified)
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 420),
                  child: Column(
                    key: ValueKey(verified),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        verified ? widget.successTitle : widget.title,
                        textAlign: TextAlign.center,
                        style: verified ? successTStyle : titleStyle,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        verified
                            ? widget.successSubtitle
                            : widget.subtitle ??
                                "We've sent a ${widget.length}-digit code to your phone.\nIt'll auto-verify once entered.",
                        textAlign: TextAlign.center,
                        style: verified ? successSStyle : subtitleStyle,
                      ),
                    ],
                  ),
                ),
          const SizedBox(height: 34),
          NexusOtpInput(
            length: widget.length,
            onCompleted: widget.onCompleted,
            onChanged: widget.onChanged,
            controller: widget.controller,
            focusNode: widget.focusNode,
            restoreOnResume: widget.restoreOnResume,
            boxHeight: widget.boxHeight,
            spacing: widget.spacing,
            borderRadius: widget.borderRadius,
            accentColor: accent,
            boxBackgroundColor: boxBg,
            borderColor: borderColor,
            linkColor: linkColor,
            successColor: success,
            errorColor: error,
            textStyle: digitStyle,
            showLoadingAnimation: widget.isVerifying,
            showSuccessAnimation: widget.isSuccess,
            isError: widget.isError,
            onSuccessAnimationCompleted: _onFinaleCompleted,
          ),
          const SizedBox(height: 30),
          widget.footerBuilder != null
              ? widget.footerBuilder!(context, verified, widget.isVerifying)
              : SizedBox(
                  height: 22,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 380),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.5),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: _buildFooter(verified, bodyColor, headingColor, success, theme),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildFooter(
    bool verified,
    Color bodyColor,
    Color resendColor,
    Color success,
    OtpThemeData? theme,
  ) {
    if (verified) {
      if (widget.showContinueButton) {
        return Center(
          key: const ValueKey('continue'),
          child: TextButton(
            onPressed: widget.onContinue,
            child: Text(
              widget.continueLabel,
              style: widget.continueLabelStyle ??
                  theme?.continueLabelStyle ??
                  theme?.actionButtonStyle ??
                  TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: success),
            ),
          ),
        );
      }
      return Row(
        key: const ValueKey('verified'),
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_rounded, size: 15, color: success),
          const SizedBox(width: 6),
          Text(
            widget.verifiedLabel,
            style: widget.verifiedLabelStyle ??
                theme?.verifiedLabelStyle ??
                TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: success),
          ),
        ],
      );
    }

    if (widget.isSuccess) {
      // The finale is still playing; keep the footer out of the way.
      return const SizedBox.shrink(key: ValueKey('empty'));
    }

    if (widget.isVerifying) {
      return Center(
        key: const ValueKey('verifying'),
        child: Text(
          widget.verifyingLabel,
          style: widget.verifyingLabelStyle ??
              TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: bodyColor,
              ),
        ),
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
            style: widget.resendHintStyle ??
                theme?.hintTextStyle ??
                TextStyle(fontSize: 14, color: bodyColor),
          ),
        ),
        GestureDetector(
          onTap: locked ? null : _handleResend,
          child: Text(
            label,
            style: widget.resendLabelStyle ??
                theme?.resendLabelStyle ??
                theme?.resendTextStyle ??
                TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: locked ? bodyColor : resendColor,
                ),
          ),
        ),
      ],
    );
  }
}
