import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'motion_otp_input.dart';
import 'motion_loading_indicator.dart';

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
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: widget.cardBackgroundColor,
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
          // Heading fades away while the boxes celebrate, but keeps its space
          // so the ring can expand into it.
          IgnorePointer(
            ignoring: widget.isSuccess,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOut,
              opacity: widget.isSuccess ? 0.0 : 1.0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    "Let's verify your number",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: widget.headingTextColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "We've sent an SMS with an activation code to your phone.",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: widget.bodyTextColor,
                    ),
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
            boxHeight: widget.boxHeight,
            spacing: widget.spacing,
            borderRadius: widget.borderRadius,
            activeBorderColor: widget.isError
                ? widget.errorColor
                : widget.primaryColor,
            inactiveBorderColor: widget.inactiveBorderColor,
            boxBackgroundColor: widget.boxBackgroundColor,
            showLoadingAnimation: widget.isVerifying,
            showSuccessAnimation: widget.isSuccess,
            successColor: widget.successColor,
            onSuccessAnimationCompleted: _onCelebrationCompleted,
            textStyle: GoogleFonts.outfit(
              fontSize: widget.boxHeight * 0.4,
              fontWeight: FontWeight.bold,
              color: widget.headingTextColor,
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOutCubic,
            height: (widget.isVerifying || widget.isSuccess) ? 64 : 32,
          ),
          SizedBox(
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
              child: _buildFooter(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    if (_showVerifiedLabel && widget.isSuccess) {
      return Row(
        key: const ValueKey('verified'),
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "Verified & Secured",
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: widget.successColor,
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.lock_rounded, size: 15, color: widget.successColor),
        ],
      );
    }

    if (widget.isSuccess) {
      // The choreography is still playing; keep the footer empty.
      return const SizedBox.shrink(key: ValueKey('empty'));
    }

    if (widget.isVerifying) {
      return Center(
        key: const ValueKey('verifying'),
        child: MotionLoadingIndicator(size: 50.0, color: widget.primaryColor),
      );
    }

    return Row(
      key: const ValueKey('resend'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Didn't receive code? ",
          style: GoogleFonts.outfit(fontSize: 14, color: widget.bodyTextColor),
        ),
        GestureDetector(
          onTap: widget.onResend,
          child: Text(
            "Resend",
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: widget.primaryColor,
            ),
          ),
        ),
      ],
    );
  }
}
