import 'package:flutter/widgets.dart';

/// The shape punched out of the tour's scrim.
enum GuidedTourShape {
  /// A rounded rectangle — the default, and correct for anything laid out as
  /// a box: a card, a button, a row, a strip.
  rect,

  /// A circle sized to the target's longest side. Use this for a target whose
  /// corners are empty space that a rectangular hole would light up for no
  /// reason (a ring, an avatar, a fab).
  circle,
}

/// One stop on a guided tour: a widget to light up and what to say about it.
///
/// [targetKey] is the key of the widget being explained; a **null** key is a
/// legitimate step meaning "this is about the screen, not about one thing on
/// it" — the scrim then dims everything and the caption centres. A key whose
/// widget is not currently in the tree is not an error either: the step is
/// silently passed over (see [GuidedTour]), which is what lets the same
/// step list serve both a fresh, empty screen and a screen full of data.
@immutable
class GuidedTourStep {
  /// The widget to spotlight, or null for a step that is about the screen as
  /// a whole rather than one thing on it.
  final GlobalKey? targetKey;

  /// Both are shown as-is — the tour formats nothing, so pass in whatever is
  /// already localised/styled text your app uses to describe this widget
  /// elsewhere, and the tour can never drift out of step with it.
  final String title;
  final String body;

  final GuidedTourShape shape;

  /// Breathing room punched around the target, on top of its own padding.
  final double inset;

  /// Where the target is parked in the viewport when the tour scrolls to it,
  /// as [Scrollable.ensureVisible]'s alignment: 0 = top, 0.5 = centred, 1 =
  /// bottom. Centred suits most targets; a tall one reads better parked high,
  /// since that leaves the caption a usable strip underneath it.
  final double alignment;

  const GuidedTourStep({
    required this.title,
    required this.body,
    this.targetKey,
    this.shape = GuidedTourShape.rect,
    this.inset = 8,
    this.alignment = 0.5,
  });
}

/// The strings the tour's own chrome needs, supplied by the caller so the
/// package carries no baked-in copy or locale of its own.
///
/// [counter] is a builder rather than a plain "step X of Y" string because the
/// *position* it reports is not a step's index: steps whose target turns out
/// to be absent are passed over, so the tour counts what it actually shows,
/// not what was requested.
@immutable
class GuidedTourLabels {
  /// Label for the button that moves to the next step.
  final String next;

  /// Label for the button that moves to the previous step. Never shown on
  /// the first step — the tour omits the button entirely there rather than
  /// disabling it.
  final String back;

  /// Label for the link that closes the tour early. Shown on every step.
  final String skip;

  /// Label for the button on the final step, in place of [next].
  final String done;

  /// Builds the "N of M" counter text shown alongside [skip].
  final String Function(int position, int total) counter;

  /// All five are required — the tour has no bundled copy of its own to
  /// fall back to in any language. Localise your own app, then pass its
  /// strings straight through here. For a quick start (or an app that only
  /// ships English), see [GuidedTourLabels.standard].
  const GuidedTourLabels({
    required this.next,
    required this.back,
    required this.skip,
    required this.done,
    required this.counter,
  });

  /// English chrome — "Next"/"Back"/"Skip"/"Done" and a "N/M" counter — so a
  /// first tour can be wired up without writing a [GuidedTourLabels] by
  /// hand. [GuidedTour.labels] defaults to this.
  const GuidedTourLabels.standard()
    : this(
        next: 'Next',
        back: 'Back',
        skip: 'Skip',
        done: 'Done',
        counter: _standardCounter,
      );

  static String _standardCounter(int position, int total) => '$position/$total';
}
