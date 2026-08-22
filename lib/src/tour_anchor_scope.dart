import 'package:flutter/widgets.dart';

/// The [GlobalKey] for each value of an anchor enum [T], created once and
/// handed down the tree by [TourAnchorScope].
///
/// Typical use: define one flat enum of everything your tour can point at —
/// widgets on the current screen *and* other destinations, like nav-bar
/// items, that a step might scroll or switch to — and build one
/// `TourAnchors<T>` for it:
///
/// ```dart
/// enum HomeAnchor { header, list, fab, navSettings }
///
/// class _HomeShellState extends State<HomeShell> {
///   final _anchors = TourAnchors<HomeAnchor>(HomeAnchor.values);
///   // ...
/// }
/// ```
///
/// Create it once as a field (not inside `build()`), so the keys keep their
/// identity across rebuilds — a fresh [GlobalKey] every frame would detach
/// whatever the tour is mid-measure on.
class TourAnchors<T> {
  final Map<T, GlobalKey> _keys;

  TourAnchors(Iterable<T> values)
    : _keys = {
        for (final value in values) value: GlobalKey(debugLabel: 'tour.$value'),
      };

  GlobalKey operator [](T anchor) => _keys[anchor]!;
}

/// Publishes an app's [TourAnchors] to the screens underneath, so a screen can
/// mark up its own widgets without knowing whether a tour exists, let alone
/// where it is hosted.
///
/// **Why an inherited scope rather than a global/static lookup.** A
/// [GlobalKey] may be attached to exactly one element at a time; reaching for
/// the same key from a global source would crash the moment two copies of the
/// same screen exist at once — a design-preview index, a golden test that
/// renders every state side by side, an A/B rendered twice. Scoping the keys
/// means the live screen gets them, and every preview or widget test that
/// builds the screen with no scope above it quietly gets none — "not on tour"
/// is the normal case here, not an error, which is also why [wrap] and
/// [keyFor] degrade to no-ops outside a scope instead of throwing.
///
/// ```dart
/// return TourAnchorScope<HomeAnchor>(
///   anchors: _anchors,
///   child: Scaffold(
///     body: TourAnchorScope.wrap(
///       context,
///       HomeAnchor.header,
///       const HeaderWidget(),
///     ),
///   ),
/// );
/// ```
class TourAnchorScope<T> extends InheritedWidget {
  final TourAnchors<T> anchors;

  const TourAnchorScope({
    super.key,
    required this.anchors,
    required super.child,
  });

  static TourAnchors<T>? maybeOf<T>(BuildContext context) =>
      context.getInheritedWidgetOfExactType<TourAnchorScope<T>>()?.anchors;

  /// Attaches [anchor]'s key to [child] by wrapping it in a [KeyedSubtree],
  /// or returns [child] unchanged when this subtree is not under a
  /// `TourAnchorScope<T>`.
  static Widget wrap<T>(BuildContext context, T anchor, Widget child) {
    final anchors = maybeOf<T>(context);
    return anchors == null
        ? child
        : KeyedSubtree(key: anchors[anchor], child: child);
  }

  /// The bare key itself, for a widget that takes a `key:` parameter
  /// directly rather than being wrapped. Null outside a scope, same as
  /// [wrap] is a no-op outside one.
  static GlobalKey? keyFor<T>(BuildContext context, T anchor) =>
      maybeOf<T>(context)?[anchor];

  /// The keys never change identity, so nothing downstream ever needs to
  /// rebuild because of this widget.
  @override
  bool updateShouldNotify(TourAnchorScope<T> oldWidget) => false;
}
