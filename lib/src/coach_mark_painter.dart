part of 'coach_mark_tour.dart';

/// The scrim with a hole in it, plus the double rule traced around the hole.
///
/// Drawn as one `Path.combine(difference)` rather than four rectangles
/// boxed around the target: a four-rectangle scrim cannot round the hole's
/// corners, and it seams visibly at the joins on a fractional device-pixel
/// ratio.
///
/// A null [spot] paints a plain full-screen dim — the correct picture for a
/// step that introduces the screen as a whole rather than one widget on it.
class _SpotlightPainter extends CustomPainter {
  final Rect? spot;
  final CoachMarkShape shape;
  final CoachMarkResolvedStyle style;

  const _SpotlightPainter({
    required this.spot,
    required this.shape,
    required this.style,
  });

  /// The hole, as the shape the step asked for. Circles are sized to the
  /// target's **longest** side so a not-quite-square target is still fully
  /// cleared rather than clipped at the corners.
  Path? _hole(Rect? r) {
    if (r == null) return null;
    return switch (shape) {
      CoachMarkShape.circle =>
        Path()..addOval(
          Rect.fromCircle(
            center: r.center,
            radius: math.max(r.width, r.height) / 2,
          ),
        ),
      CoachMarkShape.rect =>
        Path()..addRRect(
          RRect.fromRectAndRadius(r, Radius.circular(style.spotRadius)),
        ),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final screen = Offset.zero & size;
    final hole = _hole(spot);
    final dim = Paint()
      ..color = style.scrimColor.withValues(alpha: style.scrimOpacity);

    if (hole == null) {
      canvas.drawRect(screen, dim);
      return;
    }

    canvas.drawPath(
      Path.combine(PathOperation.difference, Path()..addRect(screen), hole),
      dim,
    );

    // The double rule: the outer line on the hole's own edge, the inner one
    // stepped outwards into the dim. Outwards rather than inwards because
    // the space inside the hole belongs to the widget being explained — a
    // rule drawn there would sit on top of it.
    canvas.drawPath(
      hole,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = style.outerRuleWidth
        ..color = style.ruleColor,
    );
    canvas.drawPath(
      _hole(spot!.inflate(style.ruleGap))!,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = style.innerRuleWidth
        ..color = style.ruleColor.withValues(alpha: style.innerRuleOpacity),
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      old.spot != spot || old.shape != shape || old.style != style;

  /// The whole overlay absorbs pointers, the lit hole included — see the
  /// modality note on [CoachMarkTour]. Left explicit so a later change to
  /// make the hole tappable is a deliberate decision rather than a default.
  @override
  bool hitTest(Offset position) => true;
}

/// Interpolates the spotlight between two targets.
///
/// [Rect.lerp] against a null start grows the hole out of the top-left
/// corner, which reads as the spotlight flying in from off-screen. The first
/// step has no previous rect at all, so it simply appears where it belongs.
class _SpotTween extends Tween<Rect?> {
  // `begin` is filled in by TweenAnimationBuilder from the value it is
  // currently showing, which is why it is not a constructor parameter.
  _SpotTween({super.end});

  @override
  Rect? lerp(double t) =>
      begin == null || end == null ? end : Rect.lerp(begin, end, t);
}
