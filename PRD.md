# Guided tour ("coach mark" tutorial)

PRD §6.4. The dashboard's first-run walkthrough: a dimmed scrim with one widget
lit through it and a caption explaining that widget, stepping through the
dashboard top-to-bottom and then across the four other tabs.

**No package.** Every part of this — the scrim, the spotlight, the caption
card, the step machine, the scroll-and-measure choreography — is hand-built on
top of plain Flutter (`CustomPaint`, `InheritedWidget`, `TweenAnimationBuilder`,
`Scrollable.ensureVisible`). The only dependency involved is `flutter_riverpod`,
already used everywhere else in the app for state. See rules.md §1 / CLAUDE.md
§3 rule 7 — new primitives belong in `lib/ui/components/`, not pulled from
pub.dev.

## What is implemented

- **Primitive** (`lib/ui/components/coach_mark.dart` + 2 parts): `CoachMarkTour`,
  a self-contained overlay that walks a `List<CoachMarkStep>`.
- **Anchors** (`lib/features/tour/tour_anchors.dart`): a `TourAnchor` enum + an
  `InheritedWidget` scope that hands out the `GlobalKey` for each anchor without
  the dashboard needing to know a tour exists.
- **Content** (`lib/features/tour/dashboard_tour.dart`): the actual list of
  steps for the dashboard, and the localised chrome labels (Next/Back/Skip/Done
  + step counter).
- **State** (`lib/features/tour/tour_controller.dart`): a Riverpod `Notifier`
  for "is the tour on screen right now", backed by…
- **Persistence** (`lib/data/tour/tour_store.dart`): `TourStore` — a
  three-state flag (`null` / `false` armed / `true` seen) in the same
  key/value table as the PIN and the version-check watermark.
- **Host** (`lib/features/shell/app_shell.dart`): where the overlay is actually
  stacked into the widget tree, and where the anchor keys are published.
- **Entry points**: `OnboardingGate` arms it, `SettingsScreen` replays it,
  `DeleteAllController` resets it.

## File map

| File | Role |
| :-- | :-- |
| `lib/ui/components/coach_mark.dart` | `CoachMarkStep`, `CoachMarkLabels`, `CoachMarkTour` (the step/scroll/measure state machine) |
| `lib/ui/components/coach_mark_painter.dart` (part) | `_SpotlightPainter` (scrim + hole + double gold rule), `_SpotTween` |
| `lib/ui/components/coach_mark_caption.dart` (part) | `_CoachMarkCard` (counter, skip, scrollable body, Back/Next/Done) |
| `lib/features/tour/tour_anchors.dart` | `TourAnchor` enum, `TourAnchors` (key map), `TourAnchorScope` (`InheritedWidget`) |
| `lib/features/tour/dashboard_tour.dart` | `dashboardTourSteps()`, `tourLabels()` — the dashboard's own route through the primitive |
| `lib/features/tour/tour_controller.dart` | `TourState`, `TourController`, `tourControllerProvider`, `tourStoreProvider` |
| `lib/data/tour/tour_store.dart` | `TourStore` interface, `InMemoryTourStore`, `DriftTourStore` |
| `lib/features/shell/app_shell.dart` | Hosts `CoachMarkTour` above the `Scaffold`; owns the `TourAnchors` instance; publishes `TourAnchorScope` |
| `lib/features/dashboard/dashboard_screen.dart` | Wraps its own widgets with `TourAnchorScope.wrap` / `.keyFor` at the header, strip, ring, status word, why-link, action, fertile card, qadha line, footer, empty-state button |
| `lib/features/onboarding/onboarding_gate.dart` | Calls `arm()` the moment onboarding finishes |
| `lib/features/settings/settings_screen.dart` | "Lihat tur lagi" tile calls `replay()` |
| `lib/features/settings/delete_all_controller.dart` | Full deletion calls `reset()` |
| `lib/main.dart` | Overrides `tourStoreProvider` with the real `DriftTourStore` |
| `lib/design/tokens.dart` | `coachSpotInset/Radius/RuleGap/OuterRule/InnerRule`, `coachCardMaxWidth`, `coachMinCaptionSpace`, `coachSpotMove`/`coachCaptionFade` durations, `coachScrim`/`coachInnerRule` opacities |
| `assets/i18n/*.json` | Every `tour*Title`/`tour*Body` string, plus `tourNext`/`tourBack`/`tourSkip`/`tourFinish`/`tourStep`, `setTour`/`setTourNote` |

## Why it lives in three layers

1. **The primitive knows nothing about the dashboard.** `CoachMarkTour` takes
   a list of `{GlobalKey?, title, body, shape, inset, alignment}` and a
   `CoachMarkLabels`. It has no idea what a "ring" or a "qadha line" is — it
   just measures rectangles and lights them up. This is what lets it live in
   `lib/ui/components/` as a generic component rather than dashboard-specific
   code.
2. **The anchors are a contract, not a lookup table.** `TourAnchor` is one flat
   enum spanning the whole route (dashboard widgets *and* the four other nav
   tabs), so renaming or removing a target is a compile error in both the
   screen that owns the widget and the step list that points at it — nothing
   is wired by string key.
3. **The tour is hosted at the shell, not the dashboard.** See
   `app_shell.dart`'s doc comment: the tour also explains the bottom nav bar,
   so it has to be drawn above the whole `Scaffold`, and it owns the tab index
   so a replay from Settings can flip back to the dashboard before pointing at
   it.

## The anchor mechanism

```dart
// tour_anchors.dart
enum TourAnchor {
  header, emptyAction, strip, ring, statusWord, why, action, fertile,
  qadha, footer, navCalendar, navQadha, navGuides, navSettings,
}

class TourAnchors {
  final Map<TourAnchor, GlobalKey> _keys = {
    for (final a in TourAnchor.values) a: GlobalKey(debugLabel: 'tour.${a.name}'),
  };
  GlobalKey operator [](TourAnchor a) => _keys[a]!;
}
```

- **One `TourAnchors()` per `AppShell` instance**, created as a field (not in
  `build()`), so the keys keep their identity across rebuilds — a fresh
  `GlobalKey` every frame would detach whatever the spotlight is mid-measure
  on.
- `AppShell` wraps itself in `TourAnchorScope(anchors: _anchors, child: ...)`.
- Any widget under that scope can do one of two things:
  - `TourAnchorScope.wrap(context, TourAnchor.ring, someWidget)` — wraps
    `someWidget` in a `KeyedSubtree` carrying the anchor's key. Use this when
    you don't otherwise need the key.
  - `TourAnchorScope.keyFor(context, TourAnchor.statusWord)` — hands back the
    bare `GlobalKey` for a widget that takes a key parameter directly (a
    sub-part of `StatusCard`, a nav item).
- **Outside the scope, both are no-ops.** `maybeOf` returns null, `wrap`
  returns the child untouched, `keyFor` returns null. This is deliberate, not
  a fallback to paper over: the design index renders the *same* dashboard
  widget tree multiple times at once (one per status, for visual QA), and a
  `GlobalKey` can only be attached to one element at a time — attaching a
  shared key from a global provider would crash the moment two dashboards
  exist simultaneously. Scoping to the shell means the live app gets anchors,
  every preview/widget test finds no scope and quietly gets none, and neither
  side has to know the other exists.

Two anchors are conditional and **not special-cased**:
`TourAnchor.emptyAction` only exists on the empty-state dashboard (fresh
install), and everything from `strip` through `qadha` only exists once there's
history. Since `CoachMarkTour` silently skips any step whose target isn't in
the tree right now (see below), the *same* step list serves a brand-new
install and a returning user asking Settings → "see the tour again" months
later — whichever anchors are actually mounted are the ones shown.

## The step model

```dart
// coach_mark.dart
class CoachMarkStep {
  final GlobalKey? targetKey;   // null = "about the screen", not one widget
  final String title;           // pre-localised — the primitive formats nothing
  final String body;
  final CoachMarkShape shape;   // rect (default) or circle
  final double inset;           // breathing room around the target
  final double alignment;       // Scrollable.ensureVisible alignment (0=top..1=bottom)
}
```

`dashboardTourSteps(TourAnchors anchors)` in `dashboard_tour.dart` builds the
actual 16-step route: a target-less welcome step, header, empty-action **or**
strip/ring/statusWord/why/action/fertile/qadha (whichever exist), footer, the
four nav tabs, and a target-less closing step. Every string goes through
`Copy.t('tourXxxTitle')` at call time, so:

- the tour is always in the language chosen during onboarding, and
- wording is *derived from the screen's own locked copy* rather than restated
  — e.g. the qadha step's body echoes `qadhaPrayerNote`/`qadhaFastNote`'s own
  reasoning rather than paraphrasing it. No step softens a PRD §5.9 status
  word; see CLAUDE.md §7 on why that specific rule has no other exception.

Two steps use non-default shape/alignment: the ring uses
`CoachMarkShape.circle` (a rectangular hole around a circle lights up four
empty corners — the same mistake `StatusCardSurface.bare` exists to avoid),
and the ring/action/fertile steps use `alignment: 0.38/0.4` to park a tall
target high rather than centred, leaving room for the caption underneath.

## The state machine inside `CoachMarkTour`

`_CoachMarkTourState` drives one `_index` through `widget.steps`. Advancing
(`_next`/`_back`/`initState`) all funnel through one recursive method:

```dart
Future<void> _enter(int index, int dir) async {
  if (index >= steps.length) { onClose(completed: true); return; }
  if (index < 0) return _enter(0, 1);         // backing off the front just lands on 0
  setState(() { _index = index; _settled = false; });

  final key = steps[index].targetKey;
  if (key == null) { setState(() { _spot = null; _settled = true; }); return; }

  await WidgetsBinding.instance.endOfFrame;    // let a just-built target lay out
  final ctx = key.currentContext;
  if (ctx == null || !ctx.mounted) {           // target absent on this build
    _absent.add(index);
    return _enter(index + dir, dir);           // step over it, same direction
  }

  await _scrollTo(ctx, steps[index].alignment); // Scrollable.ensureVisible
  await WidgetsBinding.instance.endOfFrame;      // let the scroll settle
  final rect = _measure(key.currentContext);
  if (rect == null) { _absent.add(index); return _enter(index + dir, dir); }

  setState(() { _spot = rect.inflate(steps[index].inset); _settled = true; });
}
```

The two things this buys, and why each exists:

- **Absent targets are passed over, not drawn empty.** The recursion always
  steps one further in a *fixed* direction, so it terminates — either landing
  on a real target or falling off the end of the list into `onClose`. This
  means the step counter (`(int, int) get _position`) reports what will
  actually be shown: it discounts every index already found absent, so the
  denominator the user sees is honest.
- **Scroll, then wait a frame, then measure — never measure immediately.**
  `_measure` reads the target's `RenderBox` against `_rootKey`'s `RenderBox`
  (so the rectangle is correct however the tour is positioned in its
  ancestry). Measuring before the scroll animation and the resulting relayout
  have both settled is "the classic way to get a spotlight sitting a few
  hundred pixels from the widget it's supposed to be lighting" (the code
  comment's words) — hence one `endOfFrame` after the `setState`, a full
  `Scrollable.ensureVisible`, and a second `endOfFrame` before `_measure` runs.

The spotlight rectangle itself is animated between steps with
`TweenAnimationBuilder<Rect?>` + `_SpotTween` (a `Tween<Rect?>` that special-cases
a null `begin` so the very first hole appears in place instead of "flying in"
from the top-left corner, which is what a null-aware `Rect.lerp` does by
default). Crucially, `_spot` is **not** cleared while the next target is being
scrolled to — the hole stays on the widget just explained and only moves once
the new target has been found, so the screen never flashes fully dimmed
between steps.

## Rendering: scrim + caption

Two widgets are stacked per frame (`_layers`):

1. **`_SpotlightPainter`** (`coach_mark_painter.dart`) — paints the dim as one
   `Path.combine(PathOperation.difference, fullScreen, hole)`, not four
   rectangles boxed around the target. Four rectangles can't round the hole's
   corners and visibly seam at the joins on a fractional device-pixel ratio.
   The hole is a rounded rect (`CoachMarkShape.rect`) or, for the ring, a
   circle sized to the target's *longest* side (so a not-quite-square target
   is still fully cleared, not corner-clipped). It also traces the manuscript
   double gold rule around the hole — an outer stroke on the hole's own edge,
   an inner one stepped *outward* into the dim (never inward, since the space
   inside the hole belongs to the widget being explained). A `GestureDetector`
   wraps the whole painter with `onTap: _next` and
   `HitTestBehavior.opaque` — tapping anywhere, including inside the lit hole,
   advances the tour; `CustomPainter.hitTest` is overridden to return `true`
   everywhere for the same reason. This is deliberate modality: a stray tap
   must never fall through to the log sheet underneath, because an accidental
   observation record changes a fiqh verdict.
2. **`_CoachMarkCard`** (`coach_mark_caption.dart`) — the counter row + skip
   link (pinned), a gold hairline, the *only scrolling part* (title + body, via
   `Flexible` + `SingleChildScrollView`, sized `MainAxisSize.min` so a short
   caption stays short), then Back/Next-or-Done (pinned). Only the explanation
   scrolls, not the whole card — scrolling the whole card pushed "Next" off
   the bottom of a 360×800 phone at large text sizes; reachable only by
   scrolling a tooltip, which the code comment calls out explicitly: *"A
   tutorial you have to work out how to leave is worse than no tutorial."*
   Skip is **always present, on every step** for the same reason — this tour
   opens itself, unasked, on first launch.

`_caption()` in `coach_mark.dart` picks *which band* of free screen the card
sits in — under the spotlight if there's more room there, otherwise above it,
falling back to the foot of the screen (allowed to overlap the spotlight) only
when neither side clears `coachMinCaptionSpace`, itself scaled by
`MediaQuery.textScalerOf` so 2× text doesn't get handed a band its own pinned
buttons don't fit in. The card's opacity is held at 0 via `AnimatedOpacity`
until `_settled` — i.e. it fades in only once its target has actually been
found, rather than sliding in from the previous step's position.

Accessibility: the caption card is `Semantics(container: true, liveRegion:
true)`, so a screen-reader user hears each step announced without needing to
see the spotlight at all (PRD §9.11).

## Lifecycle / persistence

`TourState { loaded, showing }` + `TourController extends Notifier<TourState>`
in `tour_controller.dart`. Exactly three transitions move this state, and each
one is deliberate about *why*:

| Method | Called from | Effect |
| :-- | :-- | :-- |
| `arm()` | `OnboardingGate.onDone`, right after `markCompleted()` | writes `seen=false` ("owed"), `showing=true` |
| `finish()` | `AppShell`'s `onClose` (both completed and skipped) | writes `seen=true`, `showing=false` |
| `replay()` | Settings → "Lihat tur lagi" tile | `showing=true`, **does not touch the store** |
| `reset()` | `DeleteAllController` (full deletion, PRD §6.9) | writes `seen=false` again, `showing=false` (the *next* onboarding's `arm()` will flip it to showing) |

Backing store is `TourStore` (`lib/data/tour/tour_store.dart`), a three-state
flag namespaced `app.dashboardTourSeen` in the same key/value table as the PIN
and the version-check watermark — deliberately **not** in `CycleData`, because
it's device-local operational state, not the user's own data, and must not
ride along in a `.nurani` backup (restoring a backup onto a new phone should
still offer the tour there).

- `null` — never recorded; install predates the feature. Left alone forever —
  an app that starts explaining itself after an update reads as a fault, not
  help, to someone who's used the dashboard for months. (Settings → replay
  still works for them.)
- `false` — **armed**: onboarding just finished on *this* device, tour is
  owed. This is the only thing that makes the tour open unprompted, and it's
  set explicitly by `arm()` rather than inferred from "is the install empty?"
  — by the time onboarding finishes the install already has a profile row, so
  every empty-database inference gets a fresh install exactly backwards.
- `true` — shown, read to the end or skipped. Both endings are treated
  identically: a user who skipped has told you something, and showing it to
  her again tomorrow ignores that.

`tourStoreProvider` (`Provider<TourStore?>`) defaults to `null` — meaning the
question is never asked and the tour never opens by itself. This is the
correct default for the design index and widget tests (no overlay on top of
the screen being checked) and for a no-persistence launch (nowhere to record
"seen", so it would otherwise reopen every cold start). `main.dart` overrides
it with the real `DriftTourStore` for the shipped app.

## Where it's hosted

`AppShell` (`lib/features/shell/app_shell.dart`) — not `DashboardScreen` — for
two reasons stated directly in its doc comment: the tour also explains the
navigation bar, so it must be drawn over both the `Scaffold`'s body and its
`bottomNavigationBar`; and it owns the tab index, so a replay requested from
the Settings tab can flip back to tab 0 *before* the tour starts (otherwise
the first eight dashboard steps would all find no target and the tour the
user just asked for would open on four nav icons).

```dart
return TourAnchorScope(
  anchors: _anchors,
  child: Stack(
    children: [
      scaffold,
      if (tour.showing)
        Material(
          type: MaterialType.transparency,   // paints nothing of its own
          child: CoachMarkTour(
            steps: dashboardTourSteps(_anchors),
            labels: tourLabels(),
            onClose: ({required completed}) =>
                ref.read(tourControllerProvider.notifier).finish(),
          ),
        ),
    ],
  ),
);
```

`ref.listen<TourState>` inside `build()` watches for `showing` flipping true
while the current tab isn't 0, and snaps back to the dashboard tab in that
case — the replay-from-Settings path described above.

## i18n

Every visible tour string is a locale key, never a literal, resolved through
`Copy.t(...)` at call time (never precomputed into a `static const`, since the
active locale can change at runtime):

- Content: `tourWelcomeTitle`/`Body`, `tourHeaderTitle`/`Body`,
  `tourStartTitle`/`Body`, `tourStripTitle`/`Body`, `tourRingTitle`/`Body`,
  `tourStatusTitle`/`Body`, `tourWhyTitle`/`Body`, `tourActionTitle`/`Body`,
  `tourFertileTitle`/`Body`, `tourQadhaTitle`/`Body`, `tourFooterTitle`/`Body`,
  `tourCalendarTitle`/`Body`, `tourQadhaTabTitle`/`Body`,
  `tourGuidesTitle`/`Body`, `tourSettingsTitle`/`Body`, `tourDoneTitle`/`Body`.
- Chrome: `tourNext`, `tourBack`, `tourSkip`, `tourFinish`, `tourStep` (a
  template with `{n}`/`{total}` placeholders, filled by `tourLabels()`'s
  `counter` builder — not a plain string, because the *position* it reports is
  the count of steps actually shown, which is only known once absent targets
  have been skipped).
- Settings entry: `setTour`, `setTourNote`.

All 21 locales under `assets/i18n/` carry the full set (`id.json` is the
source of truth per CLAUDE.md §4).

## Design tokens used

Everything visual is pulled from `lib/design/tokens.dart` — no literal color,
size, or duration lives in the coach-mark files themselves (CLAUDE.md §3 rule
6): `coachSpotInset`, `coachSpotRadius`, `coachRuleGap`, `coachOuterRule`,
`coachInnerRule` (shape), `coachCardMaxWidth`, `coachMinCaptionSpace` (size),
`coachSpotMove`, `coachCaptionFade` (motion, both run through
`NuraniMotion.scaled(..., reduceMotion: context.reduceMotion)` so
Settings → Reduce Motion is honoured), `coachScrim`, `coachInnerRule`
(opacity).

## Extending the tour (adding a step)

1. If the target is a *new* anchor: add a value to `TourAnchor` in
   `tour_anchors.dart`.
2. In the screen that owns the widget, wrap it with
   `TourAnchorScope.wrap(context, TourAnchor.newThing, widget)` (or pass
   `TourAnchorScope.keyFor(context, TourAnchor.newThing)` into a `key:`
   parameter if the widget already takes one).
3. Add a `CoachMarkStep(targetKey: anchors[TourAnchor.newThing], title: ...,
   body: ...)` to `dashboardTourSteps()` in the position that matches where
   the widget actually reads on screen — the ordering **is** the route, not a
   build-order artifact.
4. Add `tourNewThingTitle`/`tourNewThingBody` to every file in
   `assets/i18n/`, worded from the screen's own locked copy, never a
   paraphrase of a PRD §5.9 status word.
5. If the target can legitimately be absent on some builds of the screen
   (opt-in feature, empty state), you don't need to special-case anything —
   `CoachMarkTour` already skips missing targets and the counter already
   accounts for it.

## Testing

- `test/tour/` (if present) / widget tests that build `DashboardScreen`
  outside `AppShell` get no `TourAnchorScope` in scope, so `wrap`/`keyFor` are
  no-ops and no coach mark can attach — the dashboard renders exactly as if no
  tour existed.
- The design index renders multiple `DashboardScreen` instances at once for
  visual QA; this is precisely why anchors are scope-local rather than global
  providers (see "The anchor mechanism" above) — a shared `GlobalKey` would
  crash the moment two copies of the same anchor exist simultaneously.
- Confirm before shipping any change here: fresh install → onboarding →
  dashboard opens the tour unprompted, once; Settings → replay works from
  every tab; full delete → re-onboarding re-arms it; an upgraded install with
  a pre-existing (`null`) flag never sees it appear on its own.
