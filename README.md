# guided_tutor

A hand-rolled, dependency-free guided tour / coach-mark overlay for Flutter:
a scrim with one widget spotlighted through it and a caption explaining it,
stepping through your screen — including scrolling to targets that start
off-screen — one step at a time.

No state-management dependency, no bundled localisation: you own the copy,
the step list, and whatever you do with "has this been seen" — the package
is just the overlay.

## Why

Most "onboarding tour" packages come with an opinionated look, their own
localisation story, and often a state-management dependency you didn't ask
for. `guided_tutor` is the opposite bet: it's a single, self-contained
widget you drop into a `Stack`, styled from your app's own `Theme` by
default, that:

- **skips steps whose target isn't currently in the tree**, instead of
  drawing a spotlight around nothing — so the same step list works for an
  empty state and a screen full of data, and the step counter reports what
  is actually being shown, not the length of your list;
- **scrolls a target into view before measuring it**, waiting a frame for
  layout and a frame for the scroll to settle, which is the difference
  between a spotlight that lands on the widget and one that lands a few
  hundred pixels away from it;
- **never traps the user** — a "Skip" link is on screen on every step, the
  system back gesture leaves the tour rather than the screen under it, and
  only the caption's explanation scrolls, never its Back/Next controls off
  the bottom of the card.

## Usage

```dart
import 'package:guided_tutor/guided_tutor.dart';

final _headerKey = GlobalKey();

// Stack it over your Scaffold, not inside one — the tour needs to be able
// to draw over everything it describes, a navigation bar included.
Stack(
  children: [
    scaffold,
    if (showTour)
      CoachMarkTour(
        steps: [
          const CoachMarkStep(
            title: 'Welcome',
            body: 'A step with no target dims the whole screen.',
          ),
          CoachMarkStep(
            targetKey: _headerKey,
            title: 'The header',
            body: 'A step with a target spotlights it.',
          ),
        ],
        labels: CoachMarkLabels(
          next: 'Next',
          back: 'Back',
          skip: 'Skip',
          done: 'Done',
          // A builder, not a template string: the position it reports is
          // what's actually being shown once absent targets are skipped.
          counter: (position, total) => '$position of $total',
        ),
        onClose: ({required completed}) => setState(() => showTour = false),
      ),
  ],
)
```

Persistence — whether a given user has seen the tour, and whether it should
open on its own — is deliberately left to you; wire `showTour` up to whatever
you already use for state and storage.

### Anchors, without your screen needing to know a tour exists

`TourAnchors<T>` + `TourAnchorScope<T>` give you the `GlobalKey` plumbing for
free, generic over your own enum of "everything this tour can point at":

```dart
enum HomeAnchor { header, list, fab }

class _HomeState extends State<Home> {
  final _anchors = TourAnchors<HomeAnchor>(HomeAnchor.values); // once, as a field

  @override
  Widget build(BuildContext context) {
    return TourAnchorScope<HomeAnchor>(
      anchors: _anchors,
      child: Scaffold(
        appBar: AppBar(
          title: TourAnchorScope.wrap(context, HomeAnchor.header, const Text('Home')),
        ),
        // ...
      ),
    );
  }
}
```

Outside a `TourAnchorScope`, `wrap`/`keyFor` are no-ops — a widget test or a
design-preview index that builds your screen without a tour above it just
gets no anchors, quietly, rather than a crash from a shared `GlobalKey`
attached to more than one element at once.

### Styling

Every colour, size, and duration is read from `CoachMarkTourStyle`, whose
fields are all optional — leave them all unset and the tour reads its
colours and text styles from the ambient `Theme`:

```dart
CoachMarkTour(
  steps: steps,
  labels: labels,
  onClose: onClose,
  style: const CoachMarkTourStyle(
    ruleColor: Colors.amber,
    cardMaxWidth: 360,
  ),
)
```

See the doc comments on `CoachMarkTourStyle` for the full list.

### Circular targets

A rectangular hole around a circular widget (a FAB, an avatar, a ring) lights
up its empty corners for no reason. Set `shape: CoachMarkShape.circle` on
that step and the hole is a circle sized to the target's longest side
instead.

## Example

See `example/` for a runnable demo covering a target-less step, an
off-screen target the tour scrolls to, a step whose target is conditionally
absent, and a circular spotlight.

## What this package does not do

- No persistence. "Has this user seen the tour" is your app's concern, not
  this widget's.
- No bundled copy or localisation. Every string is handed in through
  `CoachMarkStep`/`CoachMarkLabels`, already in whatever language you chose.
- No animation/state-management dependency. `CoachMarkTour` is a plain
  `StatefulWidget`; wire it up to Riverpod, Bloc, `setState`, or nothing at
  all.

## License

MIT. See `LICENSE`.
