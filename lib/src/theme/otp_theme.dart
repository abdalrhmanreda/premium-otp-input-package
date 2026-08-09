import 'package:flutter/material.dart';

/// Comprehensive theme configuration for all OTP widgets and verification views in the package.
class OtpThemeData {
  /// Background color of the container/card in verification views.
  final Color? cardBackgroundColor;

  /// Background fill color of individual OTP boxes.
  final Color? boxBackgroundColor;

  /// Default/inactive border color for OTP boxes.
  final Color? defaultBorderColor;

  /// Active border color when an OTP box is focused.
  final Color? activeBorderColor;

  /// Focused border color when an OTP box is being edited.
  final Color? focusedBorderColor;

  /// Primary color for highlights, active elements, resend actions, buttons.
  final Color? primaryColor;

  /// Accent glow color for electric/lightning/sigil effects.
  final Color? glowColor;

  /// Error color for error state highlights and borders.
  final Color? errorColor;

  /// Success color for success checkmarks, verified states, green glow.
  final Color? successColor;

  /// Color of the main heading text.
  final Color? headingTextColor;

  /// Color of the subtitle text.
  final Color? subtitleTextColor;

  /// Color of the body text.
  final Color? bodyTextColor;

  /// Color of hint/helper text.
  final Color? hintTextColor;

  /// Text style for the primary heading / title text.
  final TextStyle? titleStyle;

  /// Text style for the subtitle text.
  final TextStyle? subtitleStyle;

  /// Text style for body text.
  final TextStyle? bodyStyle;

  /// Text style for success title text.
  final TextStyle? successTitleStyle;

  /// Text style for success subtitle text.
  final TextStyle? successSubtitleStyle;

  /// Text style for entered digits inside OTP boxes.
  final TextStyle? digitTextStyle;

  /// Text style for hint/helper copy (e.g. "Didn't receive code?").
  final TextStyle? hintTextStyle;

  /// Text style for the resend button label.
  final TextStyle? resendTextStyle;

  /// Text style for verifying status label.
  final TextStyle? verifyingLabelStyle;

  /// Text style for verified/completed status label.
  final TextStyle? verifiedLabelStyle;

  /// Text style for action buttons (e.g. Continue button).
  final TextStyle? actionButtonStyle;

  /// Text style for the resend label (tap-to-resend button).
  /// Falls back to [resendTextStyle] when null.
  final TextStyle? resendLabelStyle;

  /// Text style for the continue / proceed button label.
  /// Falls back to [actionButtonStyle] when null.
  final TextStyle? continueLabelStyle;

  /// Height of OTP input boxes.
  final double? boxHeight;

  /// Spacing between OTP boxes.
  final double? spacing;

  /// Border radius of OTP boxes and cards.
  final double? borderRadius;

  /// Creates an [OtpThemeData].
  const OtpThemeData({
    this.cardBackgroundColor,
    this.boxBackgroundColor,
    this.defaultBorderColor,
    this.activeBorderColor,
    this.focusedBorderColor,
    this.primaryColor,
    this.glowColor,
    this.errorColor,
    this.successColor,
    this.headingTextColor,
    this.subtitleTextColor,
    this.bodyTextColor,
    this.hintTextColor,
    this.titleStyle,
    this.subtitleStyle,
    this.bodyStyle,
    this.successTitleStyle,
    this.successSubtitleStyle,
    this.digitTextStyle,
    this.hintTextStyle,
    this.resendTextStyle,
    this.verifyingLabelStyle,
    this.verifiedLabelStyle,
    this.actionButtonStyle,
    this.resendLabelStyle,
    this.continueLabelStyle,
    this.boxHeight,
    this.spacing,
    this.borderRadius,
  });

  /// Creates a copy of this theme data with the given fields replaced with new values.
  OtpThemeData copyWith({
    Color? cardBackgroundColor,
    Color? boxBackgroundColor,
    Color? defaultBorderColor,
    Color? activeBorderColor,
    Color? focusedBorderColor,
    Color? primaryColor,
    Color? glowColor,
    Color? errorColor,
    Color? successColor,
    Color? headingTextColor,
    Color? subtitleTextColor,
    Color? bodyTextColor,
    Color? hintTextColor,
    TextStyle? titleStyle,
    TextStyle? subtitleStyle,
    TextStyle? bodyStyle,
    TextStyle? successTitleStyle,
    TextStyle? successSubtitleStyle,
    TextStyle? digitTextStyle,
    TextStyle? hintTextStyle,
    TextStyle? resendTextStyle,
    TextStyle? verifyingLabelStyle,
    TextStyle? verifiedLabelStyle,
    TextStyle? actionButtonStyle,
    TextStyle? resendLabelStyle,
    TextStyle? continueLabelStyle,
    double? boxHeight,
    double? spacing,
    double? borderRadius,
  }) {
    return OtpThemeData(
      cardBackgroundColor: cardBackgroundColor ?? this.cardBackgroundColor,
      boxBackgroundColor: boxBackgroundColor ?? this.boxBackgroundColor,
      defaultBorderColor: defaultBorderColor ?? this.defaultBorderColor,
      activeBorderColor: activeBorderColor ?? this.activeBorderColor,
      focusedBorderColor: focusedBorderColor ?? this.focusedBorderColor,
      primaryColor: primaryColor ?? this.primaryColor,
      glowColor: glowColor ?? this.glowColor,
      errorColor: errorColor ?? this.errorColor,
      successColor: successColor ?? this.successColor,
      headingTextColor: headingTextColor ?? this.headingTextColor,
      subtitleTextColor: subtitleTextColor ?? this.subtitleTextColor,
      bodyTextColor: bodyTextColor ?? this.bodyTextColor,
      hintTextColor: hintTextColor ?? this.hintTextColor,
      titleStyle: titleStyle ?? this.titleStyle,
      subtitleStyle: subtitleStyle ?? this.subtitleStyle,
      bodyStyle: bodyStyle ?? this.bodyStyle,
      successTitleStyle: successTitleStyle ?? this.successTitleStyle,
      successSubtitleStyle: successSubtitleStyle ?? this.successSubtitleStyle,
      digitTextStyle: digitTextStyle ?? this.digitTextStyle,
      hintTextStyle: hintTextStyle ?? this.hintTextStyle,
      resendTextStyle: resendTextStyle ?? this.resendTextStyle,
      verifyingLabelStyle: verifyingLabelStyle ?? this.verifyingLabelStyle,
      verifiedLabelStyle: verifiedLabelStyle ?? this.verifiedLabelStyle,
      actionButtonStyle: actionButtonStyle ?? this.actionButtonStyle,
      resendLabelStyle: resendLabelStyle ?? this.resendLabelStyle,
      continueLabelStyle: continueLabelStyle ?? this.continueLabelStyle,
      boxHeight: boxHeight ?? this.boxHeight,
      spacing: spacing ?? this.spacing,
      borderRadius: borderRadius ?? this.borderRadius,
    );
  }

  /// Retrieve the closest [OtpThemeData] instance from the build context.
  static OtpThemeData? of(BuildContext context) {
    final themeWidget = context.dependOnInheritedWidgetOfExactType<OtpTheme>();
    return themeWidget?.data;
  }
}

/// An inherited widget that defines the visual theme for all OTP widgets in its subtree.
class OtpTheme extends InheritedWidget {
  /// Theme configuration data.
  final OtpThemeData data;

  /// Creates an [OtpTheme].
  const OtpTheme({
    super.key,
    required this.data,
    required super.child,
  });

  /// Retrieves the closest [OtpThemeData] from the context.
  static OtpThemeData? of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<OtpTheme>()?.data;
  }

  @override
  bool updateShouldNotify(covariant OtpTheme oldWidget) {
    return data != oldWidget.data;
  }
}
