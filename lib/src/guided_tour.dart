import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'guided_tour_step.dart';
import 'guided_tour_style.dart';

// Split three ways, mirroring the shape of the problem: the tour and its
// step machine here, the scrim/spotlight painting in one part, the caption
// card in the other.
part 'guided_tour_caption.dart';
part 'guided_tour_painter.dart';

/// A guided tour drawn over a live screen: a scrim with one widget lit
/// through it, and a caption explaining that widget.
///
/// **Where it goes.** Above everything it describes, including a navigation
/// bar — so stack it over a `Scaffold` (or a whole `MaterialApp`), never
/// inside one:
///
/// ```dart
/// Stack(
///   children: [
///     scaffold,
///     if (showTour)
///       GuidedTour(
///         steps: mySteps,
///         labels: myLabels,
///         onClose: ({required completed}) => setState(() => showTour = false),
///       ),
///   ],
/// )
/// ```
///
/// It sizes itself to fill that `Stack`, and every rectangle it measures is
/// measured against its own render box, so it is correct wherever it is
/// placed in the tree.
///
/// **Scrolling is the hard part.** A tour of a scrolling screen is mostly a
/// question of "is the thing I am about to point at even on screen right
/// now?", and the answer is usually no. Each step therefore scrolls its
/// target into view with [Scrollable.ensureVisible], waits for the scroll
/// *and* the frame after it, and only then measures — measuring before the
/// scroll settles is the classic way to get a spotlight sitting a few hundred
/// pixels from the widget it is supposed to be lighting.
///
/// **Absent targets are skipped, not drawn empty.** Parts of a screen are
/// often conditional — a card behind an opt-in, a banner that only sometimes
/// shows. A step whose target has no [BuildContext] right now is passed over
/// in the direction of travel, so the tour never points at nothing and never
/// traps the user on a step they cannot leave. This is also why the step
/// counter in [GuidedTourLabels] is a builder: the denominator it reports is
/// what will actually be shown, not the length of [steps].
///
/// **It is modal.** The scrim absorbs every pointer, the lit hole included,
/// and the system back gesture leaves the tour rather than the screen
/// beneath it — a stray tap during a tour should never fall through to
/// whatever is underneath.
class GuidedTour extends StatefulWidget {
  /// The route through the screen. See [GuidedTourStep].
  final List<GuidedTourStep> steps;

  /// The tour's own chrome strings — Next/Back/Skip/Done and the counter.
  /// Defaults to [GuidedTourLabels.standard] (English); pass your own for
  /// any other language, since the package carries no copy beyond that
  /// one default.
  final GuidedTourLabels labels;

  /// Called once, when the tour leaves the screen. `completed` distinguishes
  /// "read to the end" from "skipped" for the caller's own bookkeeping; both
  /// mean the tour is over and this widget should be removed from the tree.
  final void Function({required bool completed}) onClose;

  /// Visual tuning. Leave null (or use a partially-filled
  /// [GuidedTourStyle]) to inherit sensible defaults from the ambient
  /// [Theme].
  final GuidedTourStyle style;

  /// Overrides whether the platform's reduce-motion preference is honoured.
  /// Left null, this is read from `MediaQuery.disableAnimationsOf`. Mostly
  /// useful for tests, which cannot easily fake that platform signal.
  final bool? reduceMotion;

  const GuidedTour({
    super.key,
    required this.steps,
    required this.onClose,
    this.labels = const GuidedTourLabels.standard(),
    this.style = const GuidedTourStyle(),
    this.reduceMotion,
  });

  /// The quick way to run a tour: no [Stack], no "is it showing" state of
  /// your own to track. This inserts [steps] into the nearest [Overlay] and
  /// removes itself again when the tour closes — call it from wherever
  /// you'd otherwise flip a `showTour` flag to true:
  ///
  /// ```dart
  /// onPressed: () => GuidedTour.show(context: context, steps: mySteps),
  /// ```
  ///
  /// [labels] defaults to [GuidedTourLabels.standard], so the smallest
  /// possible tour is just a list of [GuidedTourStep]s — a target key, a
  /// title, and a body each.
  ///
  /// By default the tour is inserted into the *root* overlay, so it is
  /// drawn above everything currently on screen, dialogs and nested routes
  /// included — matching [GuidedTour]'s own "above everything it
  /// describes" rule. Pass `rootOverlay: false` to confine it to the
  /// nearest enclosing [Overlay] instead.
  static void show({
    required BuildContext context,
    required List<GuidedTourStep> steps,
    GuidedTourLabels labels = const GuidedTourLabels.standard(),
    GuidedTourStyle style = const GuidedTourStyle(),
    bool? reduceMotion,
    bool rootOverlay = true,
    void Function({required bool completed})? onClose,
  }) {
    final overlay = Overlay.of(context, rootOverlay: rootOverlay);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => GuidedTour(
        steps: steps,
        labels: labels,
        style: style,
        reduceMotion: reduceMotion,
        onClose: ({required completed}) {
          entry.remove();
          onClose?.call(completed: completed);
        },
      ),
    );
    overlay.insert(entry);
  }

  @override
  State<GuidedTour> createState() => _GuidedTourState();
}

class _GuidedTourState extends State<GuidedTour> {
  final _rootKey = GlobalKey();

  int _index = 0;

  /// The measured target, already inflated by the step's inset. Null means
  /// either "this step has no target" or "not measured yet" — [_settled]
  /// separates the two.
  Rect? _spot;

  /// False from the moment a step is entered until its target has been
  /// scrolled to and measured. The caption is held back until then: a caption
  /// placed against a stale rectangle jumps across the screen a frame later.
  bool _settled = false;

  /// Steps whose target turned out to be absent, so the counter reports what
  /// the user is actually being shown rather than what was requested.
  final _absent = <int>{};

  @override
  void initState() {
    super.initState();
    _enter(0, 1);
  }

  bool get _reduceMotion =>
      widget.reduceMotion ??
      (MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  /// Move to [index], travelling in direction [dir] (+1 forward, -1 back).
  ///
  /// Recursive over absent targets, and terminating: every recursion steps
  /// the index one further in a fixed direction, so it either lands on a
  /// measurable target or falls off the end and closes.
  Future<void> _enter(int index, int dir) async {
    if (index >= widget.steps.length) {
      widget.onClose(completed: true);
      return;
    }
    // Backing off the front is not an exit — the first step is a fine place
    // to arrive at. Turning round also means a missing step 0 is skipped
    // forwards rather than searched for below zero forever.
    if (index < 0) return _enter(0, 1);

    setState(() {
      _index = index;
      _settled = false;
    });

    final step = widget.steps[index];
    final key = step.targetKey;
    if (key == null) {
      if (mounted) {
        setState(() {
          _spot = null;
          _settled = true;
        });
      }
      return;
    }

    // One frame, so a target that was built by the `setState` above (or by
    // the caller switching tabs/screens to get here) has been laid out.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || _index != index) return;

    // Absent, or present-but-defunct: either way there is nothing on screen
    // to point at, so the step does not apply to this build of the screen.
    final ctx = key.currentContext;
    if (ctx == null || !ctx.mounted) {
      _absent.add(index);
      return _enter(index + dir, dir);
    }

    await _scrollTo(ctx, step.alignment);
    if (!mounted || _index != index) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || _index != index) return;

    final rect = _measure(key.currentContext);
    if (rect == null) {
      _absent.add(index);
      return _enter(index + dir, dir);
    }
    _absent.remove(index);
    setState(() {
      _spot = rect.inflate(step.inset);
      _settled = true;
    });
  }

  /// How long the spotlight takes to travel, and how long the scroll that
  /// carries it takes — one duration, so the hole and the page underneath it
  /// move together rather than the scroll finishing under a still spotlight.
  Duration get _travel => widget.style
      .resolve(context)
      .scaled(widget.style.spotMoveDuration, reduceMotion: _reduceMotion);

  /// Brings a target into view. Split out so the target's `BuildContext` is
  /// used in a method with no `await` before it — the context comes from
  /// `GlobalKey.currentContext`, which is null unless the element is mounted,
  /// but the analyzer can only see that when there is no async gap in scope.
  Future<void> _scrollTo(BuildContext target, double alignment) =>
      Scrollable.ensureVisible(
        target,
        alignment: alignment,
        duration: _travel,
        curve: widget.style.scrollCurve,
      );

  /// The target's rectangle **in this overlay's coordinates**, or null if it
  /// is gone, detached, unlaid-out, or empty. Measured against [_rootKey]
  /// rather than the screen so the tour is correct inside any ancestor that
  /// offsets it.
  Rect? _measure(BuildContext? ctx) {
    if (ctx == null) return null;
    final target = ctx.findRenderObject();
    final root = _rootKey.currentContext?.findRenderObject();
    if (target is! RenderBox || root is! RenderBox) return null;
    if (!target.attached || !root.attached || !target.hasSize) return null;
    final rect =
        target.localToGlobal(Offset.zero, ancestor: root) & target.size;
    return rect.isEmpty ? null : rect;
  }

  void _next() => _enter(_index + 1, 1);
  void _back() => _enter(_index - 1, -1);
  void _skip() => widget.onClose(completed: false);

  /// Position among the steps that will actually be shown, 1-based, and how
  /// many those are. Steps already found to be absent are discounted; steps
  /// not yet visited are assumed present, which is the only honest guess
  /// available before their targets have been looked for.
  (int, int) get _position {
    var position = 1;
    for (var i = 0; i < _index; i++) {
      if (!_absent.contains(i)) position++;
    }
    return (position, widget.steps.length - _absent.length);
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_index];
    final reduceMotion = _reduceMotion;
    final resolved = widget.style.resolve(context);
    final move = resolved.scaled(
      resolved.spotMoveDuration,
      reduceMotion: reduceMotion,
    );

    return PopScope(
      // Back leaves the tour, not the screen underneath it.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _skip();
      },
      child: SizedBox.expand(
        key: _rootKey,
        // `TweenAnimationBuilder` requires a non-null end, and a step with no
        // target legitimately has none — so the animated form is used only
        // when there is something to travel to. The spotlight is **not**
        // cleared while the next target is being scrolled to: it stays on
        // the widget just explained, and moves once the new one has been
        // found, so the screen never flashes undimmed between steps.
        child: _spot == null
            ? _layers(context, null, step, reduceMotion, resolved)
            : TweenAnimationBuilder<Rect?>(
                tween: _SpotTween(end: _spot),
                duration: move,
                curve: resolved.spotMoveCurve,
                builder: (context, spot, _) =>
                    _layers(context, spot, step, reduceMotion, resolved),
              ),
      ),
    );
  }

  Widget _layers(
    BuildContext context,
    Rect? spot,
    GuidedTourStep step,
    bool reduceMotion,
    GuidedTourResolvedStyle resolved,
  ) {
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          // Anywhere on the scrim advances: the whole screen is the "next"
          // target, so getting through the tour never depends on hitting a
          // small button.
          onTap: _next,
          behavior: HitTestBehavior.opaque,
          child: CustomPaint(
            painter: _SpotlightPainter(
              spot: spot,
              shape: step.shape,
              style: resolved,
            ),
          ),
        ),
        // Placed from the **settled** rectangle, not the animating one: a
        // caption that re-picks its band on every frame of the travel slides
        // around under a spotlight that is still moving, and mid-flight the
        // band is briefly far smaller than either end of the move. The
        // caption is invisible until [_settled] anyway, so it costs nothing
        // to place it late.
        _caption(context, _spot, reduceMotion, resolved),
      ],
    );
  }

  /// The caption, parked in whichever band of free screen is larger.
  ///
  /// The band is a **bounded box** the card is aligned inside, not a fixed
  /// offset: at a large text scale a three-line caption can be taller than
  /// the gap under a centred target, and a card positioned by its top edge
  /// would simply run off the screen. Inside a bounded box it scrolls
  /// instead.
  Widget _caption(
    BuildContext context,
    Rect? spot,
    bool reduceMotion,
    GuidedTourResolvedStyle resolved,
  ) {
    final size = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);
    final top = safe.top + resolved.edgeGap;
    final bottom = safe.bottom + resolved.edgeGap;
    final gap = resolved.bandGap;

    // The floor under a usable band, scaled with the user's text size: at a
    // large scale the pinned controls alone are taller, so a fixed minimum
    // would hand the caption a band its own buttons do not fit in.
    final minBand = MediaQuery.textScalerOf(context)
        .scale(resolved.minCaptionSpace);

    final (
      double regionTop,
      double regionBottom,
      Alignment align,
    ) = switch (spot) {
      null => (top, bottom, Alignment.center),
      _ => _band(spot, size, top, bottom, gap, minBand),
    };

    return Positioned(
      left: 0,
      right: 0,
      top: regionTop,
      bottom: regionBottom,
      child: AnimatedOpacity(
        // Held at zero until the target has been found, so the caption fades
        // in where it belongs instead of sliding there from the previous
        // step's position.
        opacity: _settled ? 1 : 0,
        duration: resolved.scaled(
          resolved.captionFadeDuration,
          reduceMotion: reduceMotion,
        ),
        // No scroll view around the card: the card bounds itself to the band
        // and scrolls its own explanation, so its controls stay pinned and
        // reachable. See [_GuidedTourCard].
        child: Align(
          alignment: align,
          child: _GuidedTourCard(
            step: widget.steps[_index],
            labels: widget.labels,
            position: _position,
            onNext: _next,
            onBack: _index == 0 ? null : _back,
            onSkip: _skip,
            isLast: _index == widget.steps.length - 1,
            style: resolved,
          ),
        ),
      ),
    );
  }

  /// Picks the band of screen the caption sits in: under the spotlight if
  /// there is more room there, otherwise over it.
  ///
  /// When *neither* side clears [minBand] — a target taller than the
  /// viewport has no clear side — the caption takes the foot of the screen
  /// and is allowed to overlap the spotlight. An overlapping caption is
  /// readable; a caption crushed into a sliver is not.
  (double, double, Alignment) _band(
    Rect spot,
    Size size,
    double top,
    double bottom,
    double gap,
    double minBand,
  ) {
    final below = size.height - bottom - spot.bottom - gap;
    final above = spot.top - gap - top;
    if (math.max(below, above) < minBand) {
      return (top, bottom, Alignment.bottomCenter);
    }
    return below >= above
        ? (spot.bottom + gap, bottom, Alignment.topCenter)
        : (top, size.height - spot.top + gap, Alignment.bottomCenter);
  }
}
