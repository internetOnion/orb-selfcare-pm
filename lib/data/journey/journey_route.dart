import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'journey_provider.dart';

/// Where a Stop sits on the route, as the Journey page shows it (#39).
///
/// The Trip (#36) adds the Stop the Companion is travelling to; the
/// Journey page then draws the Companion on the line between [current]
/// and that Stop.
enum RouteStopStatus {
  /// Reached, and the Companion has moved on.
  visited,

  /// Where the Companion is: "You are here".
  current,

  /// The Stop the Energy bar fills toward.
  next,

  /// Not reached yet: only its name is known.
  ahead,
}

/// One Stop on the Journey page, with its [status].
@immutable
class RouteStop {
  const RouteStop({required this.stop, required this.status, this.energyToGo});

  final Stop stop;
  final RouteStopStatus status;

  /// The Energy still needed to travel on, on the [RouteStopStatus.next]
  /// Stop only; null on every other Stop.
  final int? energyToGo;

  /// Whether the Companion has reached this Stop, so its photo is known.
  bool get reached =>
      status == RouteStopStatus.visited || status == RouteStopStatus.current;

  @override
  String toString() => 'RouteStop(${stop.id}, ${status.name})';
}

/// Every Stop in route order, each with its place relative to [state].
///
/// A pure function. It switches on the sealed [JourneyState], so a new
/// state (the Trip, #36) must decide here how the route looks.
List<RouteStop> journeyRouteFor(JourneyState state, List<Stop> stops) {
  final here = switch (state) {
    JourneyVisiting() || JourneyReady() || JourneyRouteEnd() => state.stopIndex,
  };
  return [
    for (final (i, stop) in stops.indexed)
      if (i < here)
        RouteStop(stop: stop, status: RouteStopStatus.visited)
      else if (i == here)
        RouteStop(stop: stop, status: RouteStopStatus.current)
      else if (i == here + 1 && state.next != null)
        RouteStop(
          stop: stop,
          status: RouteStopStatus.next,
          energyToGo: state.energyToGo,
        )
      else
        RouteStop(stop: stop, status: RouteStopStatus.ahead),
  ];
}

/// The route for the Journey page: every Stop in order with its status.
final journeyRouteProvider = Provider<AsyncValue<List<RouteStop>>>((ref) {
  final stops = ref.watch(journeyStopsProvider);
  return ref
      .watch(journeyProvider)
      .whenData((state) => journeyRouteFor(state, stops));
});
