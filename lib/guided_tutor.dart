/// A hand-rolled, dependency-free guided tour overlay for Flutter.
///
/// See [GuidedTour] for the widget itself, [GuidedTourStep] for how a
/// route through your screen is described, and [TourAnchorScope] for wiring
/// up the [GlobalKey]s a tour points at without your screens needing to know
/// a tour exists.
library;

export 'src/guided_tour_step.dart';
export 'src/guided_tour_style.dart';
export 'src/guided_tour.dart';
export 'src/tour_anchor_scope.dart';
