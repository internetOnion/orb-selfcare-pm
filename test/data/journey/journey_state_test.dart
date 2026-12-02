import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/energy/journey_config.dart';
import 'package:orb_pm/data/journey/journey_state.dart';
import 'package:orb_pm/data/journey/stop.dart';

void main() {
  final now = DateTime(2026, 11, 18, 9, 30);

  JourneyState stateFor(
    int total, {
    JourneyPosition position = JourneyPosition.start,
    JourneyConfig config = journeyConfig,
  }) => journeyStateFor(
    totalEnergy: total,
    position: position,
    now: now,
    config: config,
    stops: journeyStops,
  );

  test('the Journey is 4 Stops in Phnom Penh, Wat Phnom first', () {
    expect(journeyStops, hasLength(4));
    expect(journeyStops.first.name, 'Wat Phnom');
    expect(journeyStops[1].name, 'Royal Palace');
    expect(journeyStops.map((s) => s.province).toSet(), {'Phnom Penh'});
    expect(journeyStops.map((s) => s.id).toSet(), hasLength(4));
    for (final stop in journeyStops) {
      expect(stop.sentences, isNotEmpty);
      expect(stop.funFact, isNotEmpty);
      expect(stop.photoCredit, isNotEmpty);
    }
  });

  test('with no Energy the Companion is Visiting the first Stop', () {
    final state = stateFor(0);

    expect(state, isA<JourneyVisiting>());
    expect(state.stopIndex, 0);
    expect(state.current, journeyStops[0]);
    expect(state.next, journeyStops[1]);
    expect(state.energyTowardNext, 0);
    expect(state.energyNeeded, journeyConfig.energyPerStop);
    expect(state.energyToGo, journeyConfig.energyPerStop);
    expect(state.spareEnergy, 0);
  });

  test('Energy toward the next Stop is the total less Energy spent', () {
    expect(stateFor(25).energyTowardNext, 25);
    expect(
      stateFor(
        55,
        position: const JourneyPosition(stopIndex: 1, energySpent: 40),
      ),
      isA<JourneyVisiting>()
          .having((s) => s.current, 'current', journeyStops[1])
          .having((s) => s.next, 'next', journeyStops[2])
          .having((s) => s.energyTowardNext, 'toward', 15)
          .having((s) => s.energyToGo, 'to go', 25),
    );
  });

  test('a full bar is Ready, and Energy beyond it is spare', () {
    expect(
      stateFor(40),
      isA<JourneyReady>()
          .having((s) => s.current, 'current', journeyStops[0])
          .having((s) => s.energyTowardNext, 'toward', 40)
          .having((s) => s.energyToGo, 'to go', 0)
          .having((s) => s.spareEnergy, 'spare', 0),
    );
    expect(
      stateFor(55),
      isA<JourneyReady>()
          .having((s) => s.energyTowardNext, 'toward', 40)
          .having((s) => s.spareEnergy, 'spare', 15),
    );
  });

  test('Energy toward the next Stop never goes below 0', () {
    final state = stateFor(
      30,
      position: const JourneyPosition(stopIndex: 1, energySpent: 40),
    );

    expect(state, isA<JourneyVisiting>());
    expect(state.energyTowardNext, 0);
  });

  test('the Energy per Stop follows the config', () {
    const config = JourneyConfig(energyPerStop: 20);

    expect(stateFor(19, config: config), isA<JourneyVisiting>());
    expect(
      stateFor(25, config: config),
      isA<JourneyReady>()
          .having((s) => s.energyNeeded, 'needed', 20)
          .having((s) => s.spareEnergy, 'spare', 5),
    );
  });

  test('a position at the last Stop never throws and has no next Stop', () {
    for (final stopIndex in [3, 7]) {
      final state = stateFor(
        130,
        position: JourneyPosition(stopIndex: stopIndex, energySpent: 120),
      );

      expect(state, isA<JourneyRouteEnd>(), reason: 'Stop index $stopIndex');
      expect(state.current, journeyStops.last);
      expect(state.next, isNull);
      expect(state.energyToGo, 0);
      expect(state.spareEnergy, 10);
    }
  });
}
