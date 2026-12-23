import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/otp_digits_formatter.dart';
import '../theme/otp_theme.dart';
import 'slingshot_otp_input.dart';
import 'slingshot_painters.dart';
import 'slingshot_profile_card.dart';

/// A ready-made verification card built around [SlingshotOtpInput].
///
/// Colors left null fall back to the nearest [OtpTheme], then to a light or
/// dark default. Copy left null follows [style].
class SlingshotOtpVerificationView extends StatefulWidget {
  /// What is fired, and at what.
  final SlingshotStyle style;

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

  /// Fires the slingshot, and keeps the target busy until a verdict arrives.
  final bool isVerifying;

  /// Plays the success finale while true.
  final bool isSuccess;

  /// Turns the payload away while true.
  final bool isError;

  /// Optional external controller holding the entered value.
  final TextEditingController? controller;

  /// Optional external focus node.
  final FocusNode? focusNode;

  /// Whether digits wiped while the app was in the background are put back.
  ///
  /// Android autofill can empty the field during a trip to the messaging app.
  /// Set this to false if your app clears the code itself when backgrounded.
  final bool restoreOnResume;

  /// Picture fired by [SlingshotStyle.avatar]. Clipped to a circle.
  final Widget? avatar;

  /// Account revealed on success by [SlingshotStyle.avatar].
  final SlingshotProfile? profile;

  /// Height of the slingshot above the slots.
  final double stageHeight;

  /// Height of a single slot.
  final double boxHeight;

  /// Horizontal gap between two slots.
  final double spacing;

  /// Corner radius of the slots.
  final double borderRadius;

  /// Background color of the card.
  final Color? cardBackgroundColor;

  /// Fill color of the slots.
  final Color? slotBackgroundColor;

  /// Color of the elastic, the target and the focused slot.
  final Color? slingColor;

  /// Color of the key, and of the default avatar.
  final Color keyColor;

  /// Color of the verified state.
  final Color? successColor;

  /// Color used during error.
  final Color? errorColor;

  /// Color of the headline.
  final Color? headingTextColor;

  /// Color of the supporting copy.
  final Color? bodyTextColor;

  /// Toggles dark or light defaults. Follows the card color, then the ambient
  /// theme, when null.
  final bool? isDark;

  /// Headline shown while entering code.
  final String title;

  /// Supporting copy shown while entering code. Replaces the line built from
  /// [destination].
  final String? subtitle;

  /// Where the code was sent.
  final String? destination;

  /// Headline shown once the code is accepted.
  final String? successTitle;

  /// Supporting copy shown once the code is accepted.
  final String? successSubtitle;

  /// Headline shown once the code is rejected.
  final String? errorTitle;

  /// Supporting copy shown once the code is rejected, such as the number of
  /// tries left.
  final String? errorSubtitle;

  /// Text of the badge shown on success.
  final String? verifiedLabel;

  /// Label of the paste action.
  final String pasteLabel;

  /// Whether to offer pasting the code from the clipboard.
  final bool showPasteButton;

  /// Label of the resend action.
  final String resendLabel;

  /// Builds the locked resend label.
  final String Function(int secondsLeft)? resendCountdownBuilder;

  /// How long the resend action stays locked.
  final Duration resendCooldown;

  /// Label of the continue button.
  final String continueLabel;

  /// Whether to show a continue button once verified.
  final bool showContinueButton;

  /// Custom text style for the title.
  final TextStyle? titleStyle;

  /// Custom text style for the subtitle.
  final TextStyle? subtitleStyle;

  /// Custom text style for the success title.
  final TextStyle? successTitleStyle;

  /// Custom text style for the success subtitle.
  final TextStyle? successSubtitleStyle;

  /// Custom text style for the error title.
  final TextStyle? errorTitleStyle;

  /// Custom text style for the error subtitle.
  final TextStyle? errorSubtitleStyle;

  /// Custom text style for the success badge.
  final TextStyle? verifiedLabelStyle;

  /// Custom text style for the paste action.
  final TextStyle? pasteLabelStyle;

  /// Custom text style for the resend action.
  final TextStyle? resendLabelStyle;

  /// Custom text style for the continue button.
  final TextStyle? continueLabelStyle;

  /// Custom text style for entered digits.
  final TextStyle? digitTextStyle;

  /// Custom builder for the header title/subtitle block.
  final Widget Function(BuildContext context, bool isSuccess)? headerBuilder;

  /// Custom builder for the entire footer block.
  final Widget Function(BuildContext context, bool isSuccess, bool isVerifying)?
  footerBuilder;

  /// Custom builder for the resend action button.
  final Widget Function(
    BuildContext context,
    VoidCallback? onResend,
    int secondsLeft,
  )?
  resendButtonBuilder;

  /// Creates a [SlingshotOtpVerificationView].
  const SlingshotOtpVerificationView({
    super.key,
    this.style = SlingshotStyle.key,
    this.length = 6,
    this.onCompleted,
    this.onChanged,
    this.onResend,
    this.onContinue,
    this.isVerifying = false,
    this.isSuccess = false,
    this.isError = false,
    this.controller,
    this.focusNode,
    this.restoreOnResume = true,
    this.avatar,
    this.profile,
    this.stageHeight = 320.0,
    this.boxHeight = 52.0,
    this.spacing = 8.0,
    this.borderRadius = 14.0,
    this.cardBackgroundColor,
    this.slotBackgroundColor,
    this.slingColor,
    this.keyColor = const Color(0xFFF0B02E),
    this.successColor,
    this.errorColor,
    this.headingTextColor,
    this.bodyTextColor,
    this.isDark,
    this.title = 'Enter the code',
    this.subtitle,
    this.destination,
    this.successTitle,
    this.successSubtitle,
    this.errorTitle,
    this.errorSubtitle,
    this.verifiedLabel,
    this.pasteLabel = 'Paste code',
    this.showPasteButton = true,
    this.resendLabel = 'Resend code',
    this.resendCountdownBuilder,
    this.resendCooldown = const Duration(seconds: 30),
    this.continueLabel = 'Continue',
    this.showContinueButton = false,
    this.titleStyle,
    this.subtitleStyle,
    this.successTitleStyle,
    this.successSubtitleStyle,
    this.errorTitleStyle,
    this.errorSubtitleStyle,
    this.verifiedLabelStyle,
    this.pasteLabelStyle,
    this.resendLabelStyle,
    this.continueLabelStyle,
    this.digitTextStyle,
    this.headerBuilder,
    this.footerBuilder,
    this.resendButtonBuilder,
  });

  @override
  State<SlingshotOtpVerificationView> createState() =>
      _SlingshotOtpVerificationViewState();
}

enum _Verdict { none, accepted, rejected }

class _SlingshotOtpVerificationViewState
    extends State<SlingshotOtpVerificationView> {
  TextEditingController? _ownedController;

  /// What the payload has shown so far, which lags behind the widget flags.
  _Verdict _verdict = _Verdict.none;
  bool _finaleDone = false;

  Timer? _countdown;
  int _secondsLeft = 0;

  TextEditingController get _controller =>
      widget.controller ?? (_ownedController ??= TextEditingController());

  bool get _isKey => widget.style == SlingshotStyle.key;

  @override
  void initState() {
    super.initState();
    if (!widget.isSuccess) _startCountdown();
  }

  @override
  void didUpdateWidget(covariant SlingshotOtpVerificationView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!widget.isSuccess && oldWidget.isSuccess) {
      _verdict = _Verdict.none;
      _finaleDone = false;
      _startCountdown();
    } else if (!widget.isError && oldWidget.isError ||
        widget.isVerifying && !oldWidget.isVerifying) {
      _verdict = _Verdict.none;
    }

    if (widget.isSuccess && !oldWidget.isSuccess) _countdown?.cancel();
    if (widget.resendCooldown != oldWidget.resendCooldown &&
        !widget.isSuccess) {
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
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  void _handleResend() {
    widget.onResend?.call();
    setState(_startCountdown);
  }

  Future<void> _handlePaste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted || widget.isVerifying || widget.isSuccess) return;
    final code = _codeFrom(data?.text ?? '');
    if (code.isEmpty) return;
    _controller.value = TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
  }

  /// Picks the code out of copied text, which is often the whole message.
  String _codeFrom(String text) {
    for (final word in text.split(RegExp(r'[^\p{Nd}]+', unicode: true))) {
      final digits = OtpDigitsFormatter.normalize(word);
      if (digits.length == widget.length) return digits;
    }
    // Also accept a code split into groups, but nothing that would have to be
    // cut to fit.
    final digits = OtpDigitsFormatter.normalize(text);
    return digits.length <= widget.length ? digits : '';
  }

  void _onVerdict(bool matched) {
    if (!mounted) return;
    // The flag may already be gone again by the time the payload lands.
    if (matched ? !widget.isSuccess : !widget.isError) return;
    setState(() => _verdict = matched ? _Verdict.accepted : _Verdict.rejected);
  }

  @override
  Widget build(BuildContext context) {
    final theme = OtpTheme.of(context);
    final givenCard = widget.cardBackgroundColor ?? theme?.cardBackgroundColor;
    final dark =
        widget.isDark ??
        (givenCard != null
            ? givenCard.computeLuminance() < 0.5
            : Theme.of(context).brightness == Brightness.dark);

    final card =
        givenCard ?? (dark ? const Color(0xFF15141F) : const Color(0xFFFDFDFF));
    final slot =
        widget.slotBackgroundColor ??
        theme?.boxBackgroundColor ??
        (dark ? const Color(0xFF232131) : const Color(0xFFF3F2FB));
    final sling =
        widget.slingColor ??
        theme?.glowColor ??
        theme?.primaryColor ??
        (dark ? const Color(0xFF7D6DF5) : const Color(0xFF6B5BEB));
    final success =
        widget.successColor ??
        theme?.successColor ??
        (dark ? const Color(0xFF22B864) : const Color(0xFF12A150));
    final error =
        widget.errorColor ??
        theme?.errorColor ??
        (dark ? const Color(0xFFE5484D) : const Color(0xFFD1293D));
    final heading =
        widget.headingTextColor ??
        theme?.headingTextColor ??
        (dark ? const Color(0xFFF4F3FA) : const Color(0xFF0F0E1A));
    final body =
        widget.bodyTextColor ??
        theme?.bodyTextColor ??
        (dark ? const Color(0xFFA3A1B5) : const Color(0xFF6B6A7B));

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
      // Keeps the success wave inside the card.
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: dark
                ? Colors.black.withValues(alpha: 0.45)
                : sling.withValues(alpha: 0.16),
            blurRadius: 40,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          widget.headerBuilder?.call(context, _verdict == _Verdict.accepted) ??
              _buildHeader(theme, heading, body, success, error, dark),
          const SizedBox(height: 18),
          SlingshotOtpInput(
            style: widget.style,
            length: widget.length,
            onCompleted: widget.onCompleted,
            onChanged: widget.onChanged,
            controller: _controller,
            focusNode: widget.focusNode,
            restoreOnResume: widget.restoreOnResume,
            stageHeight: widget.stageHeight,
            boxHeight: widget.boxHeight,
            spacing: widget.spacing,
            borderRadius: widget.borderRadius,
            slingColor: sling,
            keyColor: widget.keyColor,
            slotBackgroundColor: slot,
            successColor: success,
            errorColor: error,
            headingTextColor: heading,
            bodyTextColor: body,
            profileCardColor: dark ? slot : Colors.white,
            textStyle: widget.digitTextStyle ?? theme?.digitTextStyle,
            avatar: widget.avatar,
            profile: widget.profile,
            successLabel:
                widget.verifiedLabel ?? (_isKey ? 'Unlocked' : 'Verified'),
            successLabelStyle:
                widget.verifiedLabelStyle ?? theme?.verifiedLabelStyle,
            showLoadingAnimation: widget.isVerifying,
            showSuccessAnimation: widget.isSuccess,
            isError: widget.isError,
            onVerdict: _onVerdict,
            onSuccessAnimationCompleted: () {
              if (mounted) setState(() => _finaleDone = true);
            },
          ),
          const SizedBox(height: 10),
          widget.footerBuilder?.call(
                context,
                _verdict == _Verdict.accepted,
                widget.isVerifying,
              ) ??
              _buildFooter(theme, heading, body, sling, success),
        ],
      ),
    );
  }

  Widget _buildHeader(
    OtpThemeData? theme,
    Color heading,
    Color body,
    Color success,
    Color error,
    bool dark,
  ) {
    TextStyle title(Color color) =>
        TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: color);
    final plain = TextStyle(fontSize: 13.5, color: body);
    Color readable(Color color) =>
        dark ? slingshotTint(color, 0.25) : slingshotShade(color, 0.2);

    final (Widget headline, Widget copy) = switch (_verdict) {
      _Verdict.none => (
        Text(
          widget.title,
          textAlign: TextAlign.center,
          style: widget.titleStyle ?? theme?.titleStyle ?? title(heading),
        ),
        _buildSubtitle(
          widget.subtitleStyle ?? theme?.subtitleStyle ?? plain,
          heading,
        ),
      ),
      _Verdict.accepted => (
        Text(
          widget.successTitle ?? (_isKey ? 'Unlocked' : 'Welcome'),
          textAlign: TextAlign.center,
          style:
              widget.successTitleStyle ??
              theme?.successTitleStyle ??
              title(readable(success)),
        ),
        Text(
          widget.successSubtitle ??
              (_isKey ? 'Every cut matched' : 'Your code was accepted'),
          textAlign: TextAlign.center,
          style:
              widget.successSubtitleStyle ??
              theme?.successSubtitleStyle ??
              plain,
        ),
      ),
      _Verdict.rejected => (
        Text(
          widget.errorTitle ?? (_isKey ? 'Wrong key' : 'Not a match'),
          textAlign: TextAlign.center,
          style: widget.errorTitleStyle ?? title(readable(error)),
        ),
        Text(
          widget.errorSubtitle ??
              (_isKey ? "The cuts don't match" : "That code didn't match"),
          textAlign: TextAlign.center,
          style: widget.errorSubtitleStyle ?? plain,
        ),
      ),
    };

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      child: Column(
        key: ValueKey(_verdict),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [headline, const SizedBox(height: 5), copy],
      ),
    );
  }

  Widget _buildSubtitle(TextStyle style, Color heading) {
    if (widget.subtitle != null) {
      return Text(widget.subtitle!, textAlign: TextAlign.center, style: style);
    }
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'Sent to '),
          TextSpan(
            text: widget.destination ?? 'your phone',
            style: TextStyle(fontWeight: FontWeight.w600, color: heading),
          ),
        ],
      ),
      textAlign: TextAlign.center,
      style: style,
    );
  }

  Widget _buildFooter(
    OtpThemeData? theme,
    Color heading,
    Color body,
    Color sling,
    Color success,
  ) {
    final Widget content;
    if (widget.isSuccess) {
      content = widget.showContinueButton && _finaleDone
          ? FilledButton(
              key: const ValueKey('continue'),
              onPressed: widget.onContinue,
              style: FilledButton.styleFrom(
                backgroundColor: success,
                foregroundColor: Colors.white,
                textStyle:
                    widget.continueLabelStyle ??
                    theme?.continueLabelStyle ??
                    theme?.actionButtonStyle,
                padding: const EdgeInsets.symmetric(horizontal: 40),
              ),
              child: Text(widget.continueLabel),
            )
          : const SizedBox.shrink(key: ValueKey('empty'));
    } else if (widget.isVerifying || _verdict == _Verdict.rejected) {
      content = const SizedBox.shrink(key: ValueKey('empty'));
    } else {
      content = _buildActions(theme, heading, body, sling);
    }

    // At least a comfortable tap target, but free to grow with large text.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Center(
        heightFactor: 1,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          child: content,
        ),
      ),
    );
  }

  Widget _buildActions(
    OtpThemeData? theme,
    Color heading,
    Color body,
    Color sling,
  ) {
    final locked = _secondsLeft > 0;
    final resendStyle =
        widget.resendLabelStyle ??
        theme?.resendLabelStyle ??
        theme?.resendTextStyle ??
        TextStyle(
          fontSize: 13,
          fontWeight: locked ? FontWeight.w400 : FontWeight.w600,
          color: locked ? body : sling,
        );

    return Wrap(
      key: const ValueKey('actions'),
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (widget.showPasteButton)
          TextButton.icon(
            onPressed: _handlePaste,
            style: TextButton.styleFrom(
              foregroundColor: heading,
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            icon: const Icon(Icons.content_paste_rounded, size: 15),
            label: Text(
              widget.pasteLabel,
              style:
                  widget.pasteLabelStyle ??
                  TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: heading,
                  ),
            ),
          ),
        widget.resendButtonBuilder?.call(
              context,
              locked ? null : _handleResend,
              _secondsLeft,
            ) ??
            TextButton(
              onPressed: locked ? null : _handleResend,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                locked
                    ? (widget.resendCountdownBuilder?.call(_secondsLeft) ??
                          'Resend in ${_secondsLeft ~/ 60}:'
                              '${(_secondsLeft % 60).toString().padLeft(2, '0')}')
                    : widget.resendLabel,
                style: resendStyle,
              ),
            ),
      ],
    );
  }
}
