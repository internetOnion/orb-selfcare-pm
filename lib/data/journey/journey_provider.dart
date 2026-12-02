import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../check_in/check_in_repository.dart' show clockProvider;
import '../energy/energy_repository.dart';
import 'journey_state.dart';
import 'stop.dart';

export 'journey_state.dart';
export 'stop.dart';

/// The Stops in route order. Tests override it to try other routes.
final journeyStopsProvider = Provider<List<Stop>>((ref) => journeyStops);

/// Where the Companion is. Every User starts Visiting the first Stop; the
/// Journey table (#36) replaces this with the stored position.
final journeyPositionProvider = Provider<JourneyPosition>(
  (ref) => JourneyPosition.start,
);

/// The Journey state: the one read model the UI and tests use.
///
/// Built from the Energy total, the position, the clock and the config,
/// so it follows every change to the Energy total.
final journeyProvider = Provider<AsyncValue<JourneyState>>((ref) {
  final position = ref.watch(journeyPositionProvider);
  final config = ref.watch(journeyConfigProvider);
  final stops = ref.watch(journeyStopsProvider);
  final now = ref.watch(clockProvider);
  return ref
      .watch(energyTotalProvider)
      .whenData(
        (total) => journeyStateFor(
          totalEnergy: total,
          position: position,
          now: now(),
          config: config,
          stops: stops,
        ),
      );
});
