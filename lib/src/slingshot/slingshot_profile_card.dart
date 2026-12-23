import 'package:flutter/material.dart';

import 'slingshot_painters.dart';

/// Account shown once the avatar has landed.
class SlingshotProfile {
  /// Display name.
  final String name;

  /// Secondary line, such as a handle or an email address.
  final String? handle;

  /// Figures shown in a row, as value and label.
  final List<(String value, String label)> stats;

  /// Short text below the stats.
  final String? bio;

  /// Creates a [SlingshotProfile].
  const SlingshotProfile({
    required this.name,
    this.handle,
    this.stats = const [],
    this.bio,
  });
}

/// Card the avatar settles into. Leaves room for it in the top left corner.
class SlingshotProfileCard extends StatelessWidget {
  /// Diameter of the avatar slot.
  static const double avatarSize = 52;

  /// Inner padding of the card.
  static const double padding = 16;

  /// Account to show.
  final SlingshotProfile profile;

  /// Fill color of the card.
  final Color backgroundColor;

  /// Color of the name and figures.
  final Color headingColor;

  /// Color of the remaining copy.
  final Color bodyColor;

  /// Style of the name.
  final TextStyle? nameStyle;

  /// Opacity of the name and handle, which wait for the avatar to pass.
  final double nameOpacity;

  /// Creates a [SlingshotProfileCard].
  const SlingshotProfileCard({
    super.key,
    required this.profile,
    required this.backgroundColor,
    required this.headingColor,
    required this.bodyColor,
    this.nameStyle,
    this.nameOpacity = 1,
  });

  @override
  Widget build(BuildContext context) {
    final body = TextStyle(fontSize: 13, color: bodyColor);
    return Container(
      padding: const EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      // The avatar is flown to the physical left edge, so the card keeps that
      // layout in right-to-left apps too.
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: avatarSize),
              child: Padding(
                padding: const EdgeInsets.only(left: avatarSize + 12),
                child: Opacity(
                  opacity: nameOpacity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        profile.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            nameStyle ??
                            TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: headingColor,
                            ),
                      ),
                      if (profile.handle != null)
                        Text(
                          profile.handle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: body,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (profile.stats.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  for (final (value, label) in profile.stats)
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: value,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: headingColor,
                            ),
                          ),
                          TextSpan(text: ' $label'),
                        ],
                      ),
                      style: body,
                    ),
                ],
              ),
            ],
            if (profile.bio != null) ...[
              const SizedBox(height: 8),
              Text(profile.bio!, style: body.copyWith(color: headingColor)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Avatar used when the caller does not supply one.
class SlingshotDefaultAvatar extends StatelessWidget {
  /// Base color of the avatar.
  final Color color;

  /// Creates a [SlingshotDefaultAvatar].
  const SlingshotDefaultAvatar({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [slingshotTint(color, 0.35), color],
        ),
      ),
      child: const FittedBox(
        child: Padding(
          padding: EdgeInsets.all(4),
          child: Icon(Icons.person_rounded, color: Colors.white),
        ),
      ),
    );
  }
}

/// The badge that drops in once the code is accepted.
class SlingshotVerifiedPill extends StatelessWidget {
  /// Text of the badge.
  final String label;

  /// Fill color of the badge.
  final Color color;

  /// Entrance progress, 0..1.
  final double t;

  /// Style of [label].
  final TextStyle? textStyle;

  /// Creates a [SlingshotVerifiedPill].
  const SlingshotVerifiedPill({
    super.key,
    required this.label,
    required this.color,
    required this.t,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    final pop = Curves.easeOutBack.transform((t / 0.5).clamp(0.0, 1.0));
    // A single highlight sweeps across after the badge has settled.
    final shine = ((t - 0.45) / 0.55).clamp(0.0, 1.0);

    return Opacity(
      opacity: (t / 0.25).clamp(0.0, 1.0),
      child: Transform.scale(
        scale: 0.6 + 0.4 * pop,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              colors: [
                color,
                Color.lerp(
                  color,
                  Colors.white,
                  shine > 0 && shine < 1 ? 0.45 : 0,
                )!,
                color,
              ],
              stops: [
                (shine - 0.25).clamp(0.0, 1.0),
                shine,
                (shine + 0.25).clamp(0.0, 1.0),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.35),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_rounded, size: 18, color: Colors.white),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      textStyle ??
                      const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
