import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/energy/energy_repository.dart';
import 'package:orb_pm/data/journey/journey_provider.dart';

import '../../helpers/test_database.dart';

void main() {
  late DateTime now;

  ProviderContainer containerWith([List<Override> overrides = const []]) {
    final container = ProviderContainer(
      overrides: [
        overrideDatabase(),
        clockProvider.overrideWithValue(() => now),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    // Keep the provider alive, as Home does.
    container.listen(journeyProvider, (_, _) {});
    return container;
  }

  /// The Journey state, once drift and Riverpod have settled.
  Future<JourneyState> journey(ProviderContainer container) async {
    await pumpEventQueue();
    return container.read(journeyProvider).requireValue;
  }

  Future<void> checkIn(ProviderContainer container) =>
      container.read(checkInRepositoryProvider).saveToday(level: 4);

  /// Finishes an Exercise run with [runId], as the Exercise frame will.
  Future<void> finishExercise(ProviderContainer container, int runId) =>
      container
          .read(energyRepositoryProvider)
          .add(EnergySource.exercise, runId, at: now);

  setUp(() => now = DateTime(2026, 11, 18, 9, 30));

  test('on first open the Companion is Visiting Wat Phnom', () async {
    final state = await journey(containerWith());

    expect(state, isA<JourneyVisiting>());
    expect(state.current.name, 'Wat Phnom');
    expect(state.next?.name, 'Royal Palace');
    expect(state.energyTowardNext, 0);
    expect(state.energyNeeded, 40);
  });

  test('Energy toward the next Stop follows the total', () async {
    final container = containerWith();

    await checkIn(container);
    expect((await journey(container)).energyTowardNext, 10);

    await finishExercise(container, 1);
    await finishExercise(container, 2);
    final state = await journey(container);
    expect(state, isA<JourneyVisiting>());
    expect(state.current.name, 'Wat Phnom');
    expect(state.energyTowardNext, 30);
    expect(state.energyToGo, 10);
  });

  test('taking back Energy lowers the bar again', () async {
    final container = containerWith();
    await checkIn(container);
    await finishExercise(container, 1);

    await container
        .read(energyRepositoryProvider)
        .remove(EnergySource.exercise, 1, day: dayKey(now));

    expect((await journey(container)).energyTowardNext, 10);
  });

  test('a full bar is Ready, with any extra saved as spare', () async {
    final container = containerWith();
    await checkIn(container);
    for (var run = 1; run <= 4; run++) {
      await finishExercise(container, run);
    }

    expect(
      await journey(container),
      isA<JourneyReady>()
          .having((s) => s.current.name, 'current', 'Wat Phnom')
          .having((s) => s.next.name, 'next', 'Royal Palace')
          .having((s) => s.energyTowardNext, 'toward', 40)
          .having((s) => s.spareEnergy, 'spare', 10),
    );
  });

  test('the Energy per Stop follows the config', () async {
    final container = containerWith([
      journeyConfigProvider.overrideWithValue(
        const JourneyConfig(energyPerStop: 10),
      ),
    ]);

    await checkIn(container);

    expect(
      await journey(container),
      isA<JourneyReady>().having((s) => s.energyNeeded, 'needed', 10),
    );
  });
}
