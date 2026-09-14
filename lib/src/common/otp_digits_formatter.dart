import 'package:flutter/services.dart';

/// Keeps only digits in the hidden OTP field, converting digits typed in other
/// scripts to their Latin (`0-9`) form first.
///
/// [FilteringTextInputFormatter.digitsOnly] matches `0-9` alone, so a keyboard
/// that types Arabic-Indic digits (`٠-٩`) would have every keystroke silently
/// dropped. This formatter maps those — and the other common native digit sets
/// below — onto `0-9` so the slots fill and `onCompleted` receives a Latin code.
class OtpDigitsFormatter extends TextInputFormatter {
  /// Creates an [OtpDigitsFormatter].
  const OtpDigitsFormatter();

  /// Code points of `0` in each supported digit set; the next nine code points
  /// are `1-9` in order.
  static const List<int> _zeros = [
    0x0030, // Latin
    0x0660, // Arabic-Indic
    0x06F0, // Extended Arabic-Indic (Persian, Urdu)
    0x0966, // Devanagari
    0x09E6, // Bengali
    0xFF10, // Fullwidth
  ];

  /// Returns [input] with every supported digit converted to `0-9` and every
  /// other character removed.
  static String normalize(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      for (final zero in _zeros) {
        if (rune >= zero && rune <= zero + 9) {
          buffer.writeCharCode(0x30 + rune - zero);
          break;
        }
      }
    }
    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = normalize(newValue.text);
    if (digits == newValue.text) return newValue;
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}
