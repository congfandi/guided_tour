part of 'guided_tour.dart';

/// The caption card: step counter, a skip out, the explanation, and the two
/// controls.
///
/// **Only the explanation scrolls.** The counter, the skip out, and
/// Back/Next are pinned, so the card is never taller than the band it was
/// given and the way onward is always on screen. Scrolling the *whole* card
/// instead — the obvious arrangement — can push "Next" off the bottom of a
/// small phone at a large text size: the tour still works, but only if the
/// user thinks to scroll a tooltip, and it is then reachable only by tapping
/// the scrim. A tutorial you have to work out how to leave is worse than no
/// tutorial.
class _GuidedTourCard extends StatelessWidget {
  final GuidedTourStep step;
  final GuidedTourLabels labels;
  final (int, int) position;
  final VoidCallback onNext;
  final VoidCallback? onBack;
  final VoidCallback onSkip;
  final bool isLast;
  final GuidedTourResolvedStyle style;

  const _GuidedTourCard({
    required this.step,
    required this.labels,
    required this.position,
    required this.onNext,
    required this.onBack,
    required this.onSkip,
    required this.isLast,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: style.cardHorizontalMargin),
      constraints: BoxConstraints(maxWidth: style.cardMaxWidth),
      padding: style.cardPadding,
      decoration: BoxDecoration(
        color: style.cardColor,
        border: Border.all(color: style.cardBorderColor),
        borderRadius: BorderRadius.circular(style.cardBorderRadius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Semantics(
        container: true,
        // Announced on every step change, so the tour is followable without
        // seeing the spotlight at all.
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    labels.counter(position.$1, position.$2),
                    style: style.counterTextStyle,
                  ),
                ),
                // Always present, on every step. A tutorial the user cannot
                // leave on the step she is on is a trap, and one of these
                // opens itself, unasked, on first launch.
                TextButton(
                  onPressed: onSkip,
                  style: style.skipButtonStyle,
                  child: Text(labels.skip),
                ),
              ],
            ),
            Container(
              height: 1,
              margin: const EdgeInsets.only(bottom: 12),
              color: style.ruleColor,
            ),
            // The one part allowed to scroll. `Flexible`, not `Expanded`: a
            // short caption keeps its natural height and the card stays
            // small, rather than every step inflating to fill the band.
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(step.title, style: style.titleTextStyle),
                    const SizedBox(height: 8),
                    Text(step.body, style: style.bodyTextStyle),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (onBack != null) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onBack,
                      style: style.backButtonStyle,
                      icon: const Icon(Icons.chevron_left, size: 18),
                      label: Text(labels.back),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: isLast
                      ? FilledButton.icon(
                          onPressed: onNext,
                          style: style.nextButtonStyle,
                          icon: const Icon(Icons.check, size: 18),
                          label: Text(labels.done),
                        )
                      : FilledButton(
                          onPressed: onNext,
                          style: style.nextButtonStyle,
                          child: Text(labels.next),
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
