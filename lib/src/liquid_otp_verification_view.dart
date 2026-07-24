import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'liquid_otp_input.dart';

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

    // Checkmark Pop Animation: 0 -> 1.2 -> 1.0 (300ms, easeOutBack)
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
    return Card(
      elevation: 8,
      color: widget.cardBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24.0),
      ),
      child: Container(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Icon / Header Space (Fixed size so card height is static / doesn't bounce)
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
                              color: widget.successColor,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: widget.successColor.withValues(alpha: 0.4),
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
                            color: widget.primaryColor.withValues(alpha: 0.10),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.lock_outline_rounded,
                            color: widget.primaryColor.withValues(alpha: 0.8),
                            size: 26,
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Heading Text
            Text(
              widget.headingText,
              textAlign: Alignment.center.x == 0 ? TextAlign.center : TextAlign.start,
              style: GoogleFonts.outfit(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: widget.headingTextColor,
              ),
            ),
            const SizedBox(height: 4),

            // Subtitle Text
            Text(
              widget.subtitleText,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: widget.subtitleTextColor,
              ),
            ),
            const SizedBox(height: 28),

            // Body text with AnimatedSwitcher (Verification Code -> Verification Successful)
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
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: widget.isSuccess ? widget.successColor : widget.bodyTextColor,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // OTP Input
            LiquidOtpInput(
              length: widget.length,
              onCompleted: widget.onCompleted,
              onChanged: widget.onChanged,
              isSuccess: widget.isSuccess,
              isError: widget.isError,
              isVerifying: widget.isVerifying,
              controller: widget.controller,
              focusNode: widget.focusNode,
              boxHeight: widget.boxHeight,
              spacing: widget.spacing,
              borderRadius: widget.borderRadius,
              activeBorderColor: widget.primaryColor,
              inactiveBorderColor: widget.inactiveBorderColor,
              completedFillColor: widget.primaryColor,
              errorColor: widget.errorColor,
              successColor: widget.successColor,
              boxBackgroundColor: widget.boxBackgroundColor,
            ),
            const SizedBox(height: 24),

            // Didn't receive? Resend OTP
            if (!widget.isSuccess)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Didn't receive? ",
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      color: widget.hintTextColor,
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onResend,
                    child: Text(
                      "Resend OTP",
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: widget.primaryColor,
                      ),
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
