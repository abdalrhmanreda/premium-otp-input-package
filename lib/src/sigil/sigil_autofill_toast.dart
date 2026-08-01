import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// The message bubble that slides in over the footer when the code arrives.
///
/// It imitates the system's one-time-code suggestion: the sender, the message
/// with the code called out, and a single action that drops the digits into
/// the field. Purely presentational — the parent decides when it appears and
/// what [onFill] does.
class SigilAutofillToast extends StatelessWidget {
  /// The code quoted in the message.
  final String code;

  /// Name of the sender shown above the message.
  final String sender;

  /// Label above the message, joined to [sender] with a middle dot.
  final String channelLabel;

  /// Body of the message. `{code}` is replaced by [code] and rendered bold.
  final String messageTemplate;

  /// Label of the action button.
  final String actionLabel;

  /// Called when the action button is tapped.
  final VoidCallback? onFill;

  /// Fill color of the bubble.
  final Color backgroundColor;

  /// Border color of the bubble.
  final Color borderColor;

  /// Color of the message body.
  final Color textColor;

  /// Color of the sender line.
  final Color labelColor;

  /// Color of the leading icon badge.
  final Color accentColor;

  /// Fill color of the action button.
  final Color actionBackgroundColor;

  /// Text color of the action button.
  final Color actionTextColor;

  /// Explicitly toggles dark or light theme colors.
  /// If null, auto-detects theme based on [backgroundColor] luminance.
  final bool? isDark;

  /// Custom style for the channel label text.
  final TextStyle? channelLabelStyle;

  /// Custom style for the message template text.
  final TextStyle? messageStyle;

  /// Custom style for the highlighted code text.
  final TextStyle? codeStyle;

  /// Custom style for the action button text.
  final TextStyle? actionLabelStyle;

  /// Creates a [SigilAutofillToast].
  const SigilAutofillToast({
    super.key,
    required this.code,
    this.sender = 'SIGIL',
    this.channelLabel = 'MESSAGE',
    this.messageTemplate = '{code} is your verification code.',
    this.actionLabel = 'Fill',
    this.onFill,
    this.isDark,
    this.backgroundColor = const Color(0xFF1C1C28),
    this.borderColor = const Color(0xFF2E2E42),
    this.textColor = const Color(0xFFD8D8E6),
    this.labelColor = const Color(0xFF8B8BA7),
    this.accentColor = const Color(0xFFA855F7),
    this.actionBackgroundColor = const Color(0xFFF1F1F6),
    this.actionTextColor = const Color(0xFF14141C),
    this.channelLabelStyle,
    this.messageStyle,
    this.codeStyle,
    this.actionLabelStyle,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkTheme = isDark ?? (backgroundColor.computeLuminance() < 0.5);

    final effectiveBg = backgroundColor != const Color(0xFF1C1C28)
        ? backgroundColor
        : (isDarkTheme ? const Color(0xFF1C1C28) : const Color(0xFFFFFFFF));

    final effectiveBorder = borderColor != const Color(0xFF2E2E42)
        ? borderColor
        : (isDarkTheme ? const Color(0xFF2E2E42) : const Color(0xFFE2E8F0));

    final effectiveText = textColor != const Color(0xFFD8D8E6)
        ? textColor
        : (isDarkTheme ? const Color(0xFFD8D8E6) : const Color(0xFF1E293B));

    final effectiveLabel = labelColor != const Color(0xFF8B8BA7)
        ? labelColor
        : (isDarkTheme ? const Color(0xFF8B8BA7) : const Color(0xFF64748B));

    final effectiveActionBg = actionBackgroundColor != const Color(0xFFF1F1F6)
        ? actionBackgroundColor
        : (isDarkTheme ? const Color(0xFFF1F1F6) : accentColor);

    final effectiveActionText = actionTextColor != const Color(0xFF14141C)
        ? actionTextColor
        : (isDarkTheme ? const Color(0xFF14141C) : const Color(0xFFFFFFFF));
    final parts = messageTemplate.split('{code}');
    final head = parts.isNotEmpty ? parts.first : '';
    final tail = parts.length > 1 ? parts.sublist(1).join(code) : '';

    final effectiveChannelStyle = channelLabelStyle ??
        GoogleFonts.outfit(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
          color: effectiveLabel,
        );

    final effectiveMessageStyle = messageStyle ??
        GoogleFonts.outfit(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: effectiveText,
        );

    final effectiveCodeStyle = codeStyle ??
        effectiveMessageStyle.copyWith(fontWeight: FontWeight.w700);

    final effectiveActionStyle = actionLabelStyle ??
        GoogleFonts.outfit(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: effectiveActionText,
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: effectiveBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDarkTheme ? 0.35 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.20),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chat_bubble_rounded,
              size: 16,
              color: accentColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$channelLabel · $sender',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: effectiveChannelStyle,
                ),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: head),
                      TextSpan(
                        text: code,
                        style: effectiveCodeStyle,
                      ),
                      TextSpan(text: tail),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: effectiveMessageStyle,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: effectiveActionBg,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: onFill,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                child: Text(
                  actionLabel,
                  style: effectiveActionStyle,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
