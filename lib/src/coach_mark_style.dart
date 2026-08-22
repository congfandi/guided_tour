import 'package:flutter/material.dart';

/// Every literal colour, size, and duration [CoachMarkTour] draws with, in one
/// place — so a host app never has to reach into the package's widgets to
/// restyle it, and never accidentally forks its own copy to do so.
///
/// Every field is optional. Whatever is left null is derived from the
/// ambient [Theme] at build time (see [CoachMarkTour]), so the tour looks
/// at home in your app with zero configuration, and every value is a
/// deliberate override rather than a required one.
@immutable
class CoachMarkTourStyle {
  /// Colour the scrim is drawn in, before [scrimOpacity] is applied. Defaults
  /// to black — deliberately not the theme's "ink" text colour, which is
  /// often near-white in dark mode and would flash light for a moment rather
  /// than read as the screen going quiet.
  final Color? scrimColor;

  /// Opacity of the dimmed scrim, [scrimColor] excluded from the hole.
  final double scrimOpacity;

  /// Colour of the double rule traced around the spotlight's hole. Defaults
  /// to the theme's primary colour.
  final Color? ruleColor;

  /// Stroke width of the rule drawn on the hole's own edge.
  final double outerRuleWidth;

  /// Stroke width of the second rule, stepped outward into the dim.
  final double innerRuleWidth;

  /// Opacity of the inner rule (the outer rule is drawn at full opacity).
  final double innerRuleOpacity;

  /// Gap between the outer and inner rule.
  final double ruleGap;

  /// Corner radius of a [CoachMarkShape.rect] hole.
  final double spotRadius;

  /// Background colour of the caption card. Defaults to the theme's card /
  /// surface colour.
  final Color? cardColor;

  /// Border colour of the caption card. Defaults to the theme's divider
  /// colour.
  final Color? cardBorderColor;

  /// Corner radius of the caption card.
  final double cardBorderRadius;

  /// Padding inside the caption card.
  final EdgeInsets cardPadding;

  /// Horizontal margin between the caption card and the screen edges.
  final double cardHorizontalMargin;

  /// The caption card never grows wider than this, so a tour reads
  /// comfortably on a tablet rather than stretching edge to edge.
  final double cardMaxWidth;

  /// The floor under a usable band of free screen for the caption, scaled by
  /// the active text scale factor. Below this, the caption is parked at the
  /// foot of the screen and allowed to overlap the spotlight rather than be
  /// crushed into an unreadable strip.
  final double minCaptionSpace;

  /// Gap left between the spotlight and the caption card.
  final double bandGap;

  /// Extra breathing room kept clear of the safe area at the top and bottom
  /// of the screen when picking a band for the caption.
  final double edgeGap;

  /// Text style for the step's title. Defaults to the theme's
  /// `titleMedium`.
  final TextStyle? titleTextStyle;

  /// Text style for the step's body. Defaults to the theme's `bodyMedium`.
  final TextStyle? bodyTextStyle;

  /// Text style for the "N of M" counter. Defaults to the theme's
  /// `bodySmall`, muted.
  final TextStyle? counterTextStyle;

  /// How long the spotlight takes to travel between two measured targets, and
  /// how long the scroll that carries it into view takes — one duration, so
  /// the hole and the page underneath it move together.
  final Duration spotMoveDuration;

  /// How long the caption takes to fade in once its target has settled.
  final Duration captionFadeDuration;

  /// Curve the spotlight travels on.
  final Curve spotMoveCurve;

  /// Curve [Scrollable.ensureVisible] eases on when a step scrolls its
  /// target into view.
  final Curve scrollCurve;

  /// Style for the "Next"/"Done" button. Defaults to the theme's
  /// [FilledButton] style.
  final ButtonStyle? nextButtonStyle;

  /// Style for the "Back" button. Defaults to the theme's [OutlinedButton]
  /// style.
  final ButtonStyle? backButtonStyle;

  /// Style for the "Skip" link. Defaults to the theme's [TextButton] style.
  final ButtonStyle? skipButtonStyle;

  const CoachMarkTourStyle({
    this.scrimColor,
    this.scrimOpacity = 0.82,
    this.ruleColor,
    this.outerRuleWidth = 1.5,
    this.innerRuleWidth = 0.75,
    this.innerRuleOpacity = 0.6,
    this.ruleGap = 4,
    this.spotRadius = 12,
    this.cardColor,
    this.cardBorderColor,
    this.cardBorderRadius = 16,
    this.cardPadding = const EdgeInsets.all(16),
    this.cardHorizontalMargin = 16,
    this.cardMaxWidth = 420,
    this.minCaptionSpace = 200,
    this.bandGap = 16,
    this.edgeGap = 8,
    this.titleTextStyle,
    this.bodyTextStyle,
    this.counterTextStyle,
    this.spotMoveDuration = const Duration(milliseconds: 320),
    this.captionFadeDuration = const Duration(milliseconds: 200),
    this.spotMoveCurve = Curves.easeInOutCubic,
    this.scrollCurve = Curves.easeOutCubic,
    this.nextButtonStyle,
    this.backButtonStyle,
    this.skipButtonStyle,
  });

  /// Fills in every null field from [context]'s ambient [Theme].
  CoachMarkResolvedStyle resolve(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    return CoachMarkResolvedStyle(
      scrimColor: scrimColor ?? Colors.black,
      scrimOpacity: scrimOpacity,
      ruleColor: ruleColor ?? colors.primary,
      outerRuleWidth: outerRuleWidth,
      innerRuleWidth: innerRuleWidth,
      innerRuleOpacity: innerRuleOpacity,
      ruleGap: ruleGap,
      spotRadius: spotRadius,
      cardColor: cardColor ?? theme.cardColor,
      cardBorderColor: cardBorderColor ?? colors.outlineVariant,
      cardBorderRadius: cardBorderRadius,
      cardPadding: cardPadding,
      cardHorizontalMargin: cardHorizontalMargin,
      cardMaxWidth: cardMaxWidth,
      minCaptionSpace: minCaptionSpace,
      bandGap: bandGap,
      edgeGap: edgeGap,
      titleTextStyle:
          titleTextStyle ??
          text.titleMedium ??
          const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      bodyTextStyle: bodyTextStyle ?? text.bodyMedium ?? const TextStyle(),
      counterTextStyle:
          counterTextStyle ??
          text.bodySmall?.copyWith(color: colors.onSurfaceVariant) ??
          TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
      spotMoveDuration: spotMoveDuration,
      captionFadeDuration: captionFadeDuration,
      spotMoveCurve: spotMoveCurve,
      scrollCurve: scrollCurve,
      nextButtonStyle: nextButtonStyle,
      backButtonStyle: backButtonStyle,
      skipButtonStyle: skipButtonStyle,
    );
  }
}

/// [CoachMarkTourStyle] with every field resolved to a concrete value — what
/// the tour's widgets actually paint with. Hosts configure
/// [CoachMarkTourStyle]; the tour calls [CoachMarkTourStyle.resolve] once per
/// build to get one of these. Not normally constructed directly.
class CoachMarkResolvedStyle {
  final Color scrimColor;
  final double scrimOpacity;
  final Color ruleColor;
  final double outerRuleWidth;
  final double innerRuleWidth;
  final double innerRuleOpacity;
  final double ruleGap;
  final double spotRadius;
  final Color cardColor;
  final Color cardBorderColor;
  final double cardBorderRadius;
  final EdgeInsets cardPadding;
  final double cardHorizontalMargin;
  final double cardMaxWidth;
  final double minCaptionSpace;
  final double bandGap;
  final double edgeGap;
  final TextStyle titleTextStyle;
  final TextStyle bodyTextStyle;
  final TextStyle counterTextStyle;
  final Duration spotMoveDuration;
  final Duration captionFadeDuration;
  final Curve spotMoveCurve;
  final Curve scrollCurve;
  final ButtonStyle? nextButtonStyle;
  final ButtonStyle? backButtonStyle;
  final ButtonStyle? skipButtonStyle;

  const CoachMarkResolvedStyle({
    required this.scrimColor,
    required this.scrimOpacity,
    required this.ruleColor,
    required this.outerRuleWidth,
    required this.innerRuleWidth,
    required this.innerRuleOpacity,
    required this.ruleGap,
    required this.spotRadius,
    required this.cardColor,
    required this.cardBorderColor,
    required this.cardBorderRadius,
    required this.cardPadding,
    required this.cardHorizontalMargin,
    required this.cardMaxWidth,
    required this.minCaptionSpace,
    required this.bandGap,
    required this.edgeGap,
    required this.titleTextStyle,
    required this.bodyTextStyle,
    required this.counterTextStyle,
    required this.spotMoveDuration,
    required this.captionFadeDuration,
    required this.spotMoveCurve,
    required this.scrollCurve,
    required this.nextButtonStyle,
    required this.backButtonStyle,
    required this.skipButtonStyle,
  });

  /// [d] scaled by the platform/user's reduce-motion preference: instant
  /// rather than merely faster, since "faster" is still motion.
  Duration scaled(Duration d, {required bool reduceMotion}) =>
      reduceMotion ? Duration.zero : d;
}
