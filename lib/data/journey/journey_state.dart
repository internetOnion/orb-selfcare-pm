import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../energy/journey_config.dart';
import 'stop.dart';

/// Where the Companion is on the Journey: what the single Journey row
/// holds.
///
/// Until the Journey table exists (#36), every User is at [start].
/// #36 adds the Trip start time here.
@immutable
class JourneyPosition {
  const JourneyPosition({required this.stopIndex, required this.energySpent})
    : assert(stopIndex >= 0),
      assert(energySpent >= 0);

  /// A new User: Visiting the first Stop, no Energy spent.
  static const start = JourneyPosition(stopIndex: 0, energySpent: 0);

  /// The Stop the Companion is at, as an index into the Stop list.
  final int stopIndex;

  /// The Energy spent on Trips so far. Energy toward the next Stop is the
  /// Energy total minus this.
  final int energySpent;
}

/// The Journey as the User sees it. Built only by [journeyStateFor].
///
/// Every state carries the current Stop, the next one, the Energy toward
/// the next Stop, the Energy it needs and any spare Energy.
///
/// The states so far:
/// - [JourneyVisiting]: at a Stop, collecting Energy.
/// - [JourneyReady]: at a Stop with enough Energy for the next one.
///
/// The Trip (#36), Arrival (#37) and the end of the route (#38) add their
/// own subclasses here. The class is sealed, so every `switch` on it must
/// handle each new state.
@immutable
sealed class JourneyState {
  const JourneyState({
    required this.stopIndex,
    required this.current,
    required this.energyTowardNext,
    required this.energyNeeded,
    required this.spareEnergy,
  });

  /// The index of [current] in the Stop list.
  final int stopIndex;

  /// The Stop the Companion is at.
  final Stop current;

  /// The Stop after [current], or null at the end of the route.
  Stop? get next;

  /// The Energy toward [next], from 0 up to [energyNeeded]. Anything past
  /// that is [spareEnergy].
  final int energyTowardNext;

  /// The Energy that fills the way to [next].
  final int energyNeeded;

  /// The Energy beyond what [next] needs. It counts toward the Stop after,
  /// so nothing earned is lost (ADR 0001).
  final int spareEnergy;

  /// The Energy [next] still needs.
  int get energyToGo => energyNeeded - energyTowardNext;
}

/// The Companion waits at [current] while the User collects Energy for
/// [next].
final class JourneyVisiting extends JourneyState {
  const JourneyVisiting({
    required super.stopIndex,
    required super.current,
    required this.next,
    required super.energyTowardNext,
    required super.energyNeeded,
  }) : super(spareEnergy: 0);

  @override
  final Stop next;

  @override
  String toString() =>
      'JourneyVisiting($current, $energyTowardNext/$energyNeeded to $next)';
}

/// The Companion is still at [current], and the bar to [next] is full.
/// It travels only when the User taps Travel (ADR 0001, #36).
final class JourneyReady extends JourneyState {
  const JourneyReady({
    required super.stopIndex,
    required super.current,
    required this.next,
    required super.energyNeeded,
    required super.spareEnergy,
  }) : super(energyTowardNext: energyNeeded);

  @override
  final Stop next;

  @override
  String toString() => 'JourneyReady($current, to $next, +$spareEnergy spare)';
}

/// The Journey state for [totalEnergy] ever earned, the Companion's
/// [position], the time [now], the [config] numbers and the [stops] in
/// route order.
///
/// A pure function: the same inputs always give the same state. [now] is
/// for the Trip (#36), which ends a fixed time after it starts.
///
/// Energy toward the next Stop is [totalEnergy] minus the Energy spent,
/// never below 0 (taking back an action can lower the total).
JourneyState journeyStateFor({
  required int totalEnergy,
  required JourneyPosition position,
  required DateTime now,
  required JourneyConfig config,
  required List<Stop> stops,
}) {
  final index = position.stopIndex;
  // The last Stop is the end of the route, which comes with #38.
  assert(index < stops.length - 1, 'No Stop after Stop $index');
  final current = stops[index];
  final next = stops[index + 1];
  final needed = config.energyPerStop;
  final toward = math.max(0, totalEnergy - position.energySpent);

  if (toward >= needed) {
    return JourneyReady(
      stopIndex: index,
      current: current,
      next: next,
      energyNeeded: needed,
      spareEnergy: toward - needed,
    );
  }
  return JourneyVisiting(
    stopIndex: index,
    current: current,
    next: next,
    energyTowardNext: toward,
    energyNeeded: needed,
  );
}
