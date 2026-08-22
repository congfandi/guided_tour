/// A hand-rolled, dependency-free guided tour / coach-mark overlay for
/// Flutter.
///
/// See [CoachMarkTour] for the widget itself, [CoachMarkStep] for how a
/// route through your screen is described, and [TourAnchorScope] for wiring
/// up the [GlobalKey]s a tour points at without your screens needing to know
/// a tour exists.
library;

export 'src/coach_mark_step.dart';
export 'src/coach_mark_style.dart';
export 'src/coach_mark_tour.dart';
export 'src/tour_anchor_scope.dart';
