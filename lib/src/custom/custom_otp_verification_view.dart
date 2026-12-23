import 'package:flutter/material.dart';
import '../standard/premium_otp_input_widget.dart';
import '../theme/otp_theme.dart';

/// A fully customizable OTP verification card container designed for maximum
/// layout and widget customization.
///
/// Allows developers to pass custom header widgets, custom OTP input widgets,
/// custom footer widgets, resend actions, and card decorations.
class CustomOtpVerificationView extends StatefulWidget {
  /// Number of digits in the OTP code.
  final int length;

  /// Called when all digits are entered.
  final ValueChanged<String>? onCompleted;

  /// Called on every character change.
  final ValueChanged<String>? onChanged;

  /// Called when resend action is tapped.
  final VoidCallback? onResend;

  /// Controls the success state.
  final bool isSuccess;

  /// Controls the error state.
  final bool isError;

  /// Controls the verifying loading state.
  final bool isVerifying;

  /// Controller for input text.
  final TextEditingController? controller;

  /// Focus node for keyboard focus.
  final FocusNode? focusNode;

  /// Whether digits wiped while the app was in the background are put back.
  ///
  /// Android autofill can empty the field during a trip to the messaging app.
  /// Set this to false if your app clears the code itself when backgrounded.
  final bool restoreOnResume;

  /// Custom header widget or builder.
  final Widget? header;

  /// Custom builder function for the header based on success state.
  final Widget Function(BuildContext context, bool isSuccess)? headerBuilder;

  /// Custom OTP input widget or builder. If null, defaults to [PremiumOtpInput].
  final Widget? otpInput;

  /// Custom builder for the OTP input widget.
  final Widget Function(BuildContext context)? otpInputBuilder;

  /// Custom footer widget or builder.
  final Widget? footer;

  /// Custom builder function for the footer based on success and verifying state.
  final Widget Function(
    BuildContext context,
    bool isSuccess,
    bool isVerifying,
  )? footerBuilder;

  /// Custom resend button widget or builder.
  final Widget Function(BuildContext context, VoidCallback? onResend)?
      resendButtonBuilder;

  /// Optional card background color.
  final Color? cardBackgroundColor;

  /// Optional card decoration. Overrides [cardBackgroundColor].
  final BoxDecoration? cardDecoration;

  /// Outer padding of the card container.
  final EdgeInsetsGeometry padding;

  /// Border radius of the default card container.
  final double borderRadius;

  /// Creates a [CustomOtpVerificationView].
  const CustomOtpVerificationView({
    super.key,
    this.length = 6,
    this.onCompleted,
    this.onChanged,
    this.onResend,
    this.isSuccess = false,
    this.isError = false,
    this.isVerifying = false,
    this.controller,
    this.focusNode,
    this.restoreOnResume = true,
    this.header,
    this.headerBuilder,
    this.otpInput,
    this.otpInputBuilder,
    this.footer,
    this.footerBuilder,
    this.resendButtonBuilder,
    this.cardBackgroundColor,
    this.cardDecoration,
    this.padding = const EdgeInsets.all(24.0),
    this.borderRadius = 24.0,
  });

  @override
  State<CustomOtpVerificationView> createState() =>
      _CustomOtpVerificationViewState();
}

class _CustomOtpVerificationViewState
    extends State<CustomOtpVerificationView> {
  @override
  Widget build(BuildContext context) {
    final otpTheme = OtpTheme.of(context);
    final effectiveBg = widget.cardBackgroundColor ??
        otpTheme?.cardBackgroundColor ??
        Theme.of(context).cardColor;

    final effectiveDecoration = widget.cardDecoration ??
        BoxDecoration(
          color: effectiveBg,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        );

    Widget headerWidget;
    if (widget.headerBuilder != null) {
      headerWidget = widget.headerBuilder!(context, widget.isSuccess);
    } else if (widget.header != null) {
      headerWidget = widget.header!;
    } else {
      headerWidget = Text(
        widget.isSuccess ? 'Verification Successful' : 'Enter Verification Code',
        textAlign: TextAlign.center,
        style: otpTheme?.titleStyle ??
            Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
      );
    }

    Widget inputWidget;
    if (widget.otpInputBuilder != null) {
      inputWidget = widget.otpInputBuilder!(context);
    } else if (widget.otpInput != null) {
      inputWidget = widget.otpInput!;
    } else {
      inputWidget = PremiumOtpInput(
        length: widget.length,
        onChanged: widget.onChanged,
        onCompleted: widget.onCompleted,
        isSuccess: widget.isSuccess,
        isError: widget.isError,
        isVerifying: widget.isVerifying,
        controller: widget.controller,
        focusNode: widget.focusNode,
        restoreOnResume: widget.restoreOnResume,
      );
    }

    Widget footerWidget;
    if (widget.footerBuilder != null) {
      footerWidget = widget.footerBuilder!(
        context,
        widget.isSuccess,
        widget.isVerifying,
      );
    } else if (widget.footer != null) {
      footerWidget = widget.footer!;
    } else if (widget.resendButtonBuilder != null) {
      footerWidget = widget.resendButtonBuilder!(context, widget.onResend);
    } else {
      footerWidget = widget.onResend != null && !widget.isSuccess
          ? TextButton(
              onPressed: widget.onResend,
              child: Text(
                'Resend Code',
                style: otpTheme?.resendLabelStyle ??
                    otpTheme?.resendTextStyle ??
                    TextStyle(
                      color: Theme.of(context).primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            )
          : const SizedBox.shrink();
    }

    return Container(
      padding: widget.padding,
      decoration: effectiveDecoration,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          headerWidget,
          const SizedBox(height: 24),
          inputWidget,
          const SizedBox(height: 24),
          footerWidget,
        ],
      ),
    );
  }
}
