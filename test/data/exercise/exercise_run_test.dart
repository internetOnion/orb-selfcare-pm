import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/energy/energy_repository.dart';
import 'package:orb_pm/data/exercise/exercise_run_repository.dart';

import '../../helpers/test_database.dart';

void main() {
  late DateTime now;
  const breathing = 'one-minute-breathing';

  ProviderContainer containerWith([List<Override> overrides = const []]) {
    final container = ProviderContainer(
      overrides: [
        overrideDatabase(),
        clockProvider.overrideWithValue(() => now),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    container.listen(energyTotalProvider, (_, _) {});
    container.listen(exerciseRunsProvider, (_, _) {});
    return container;
  }

  Future<int> total(ProviderContainer container) async {
    await pumpEventQueue();
    return container.read(energyTotalProvider).requireValue;
  }

  Future<List<ExerciseRun>> runs(ProviderContainer container) async {
    await pumpEventQueue();
    return container.read(exerciseRunsProvider).requireValue;
  }

  ExerciseRunRepository repo(ProviderContainer container) =>
      container.read(exerciseRunRepositoryProvider);

  setUp(() => now = DateTime(2026, 12, 2, 9, 30));

  test('Start saves an unfinished run of the Exercise, started now', () async {
    final container = containerWith();

    final id = await repo(container).start(breathing);

    expect(await runs(container), [
      ExerciseRun(
        id: id,
        exerciseId: breathing,
        startedAt: now,
        finished: false,
      ),
    ]);
    expect(await total(container), 0);
  });

  test('a finished run earns Exercise Energy', () async {
    final container = containerWith();
    final id = await repo(container).start(breathing);

    now = now.add(const Duration(minutes: 1, seconds: 3));
    final earned = await repo(container).finish(id);

    expect(earned, journeyConfig.exerciseEnergy);
    expect(await total(container), journeyConfig.exerciseEnergy);
    expect((await runs(container)).single.finished, isTrue);
  });

  test('a run closed early stays unfinished and earns nothing', () async {
    final container = containerWith();

    // Closing needs no call: the run was saved unfinished at Start.
    await repo(container).start(breathing);
    now = now.add(const Duration(seconds: 20));

    expect((await runs(container)).single.finished, isFalse);
    expect(await total(container), 0);
  });

  test('finishing a run twice earns once', () async {
    final container = containerWith();
    final id = await repo(container).start(breathing);

    await repo(container).finish(id);
    final again = await repo(container).finish(id);

    expect(again, 0);
    expect(await total(container), journeyConfig.exerciseEnergy);
  });

  test('two finished runs on one day both earn', () async {
    final container = containerWith();

    final first = await repo(container).start(breathing);
    await repo(container).finish(first);
    now = now.add(const Duration(minutes: 5));
    final second = await repo(container).start(breathing);
    await repo(container).finish(second);
    // A third run closed early adds nothing.
    await repo(container).start(breathing);

    expect(await total(container), 2 * journeyConfig.exerciseEnergy);
    expect(
      [for (final r in await runs(container)) r.finished],
      [false, true, true],
    );
  });

  test('with Exercise Energy at 0, a finished run still saves', () async {
    final container = containerWith([
      journeyConfigProvider.overrideWithValue(
        const JourneyConfig(exerciseEnergy: 0),
      ),
    ]);
    final id = await repo(container).start(breathing);

    expect(await repo(container).finish(id), 0);

    expect((await runs(container)).single.finished, isTrue);
    expect(await total(container), 0);
  });

  test('a daily cap, when set, limits finished Exercises that earn', () async {
    final container = containerWith([
      journeyConfigProvider.overrideWithValue(
        const JourneyConfig(exercisesCountedPerDay: 1),
      ),
    ]);

    final first = await repo(container).start(breathing);
    await repo(container).finish(first);
    final second = await repo(container).start(breathing);
    expect(await repo(container).finish(second), 0);

    expect(await total(container), journeyConfig.exerciseEnergy);
    expect([for (final r in await runs(container)) r.finished], [true, true]);
  });

  test('Mood Ratings are saved on the run, or left empty', () async {
    final container = containerWith();

    final rated = await repo(container).start(breathing, moodBefore: 2);
    await repo(container).finish(rated, moodAfter: 4);
    now = now.add(const Duration(minutes: 1));
    await repo(container).start(breathing);

    final [skipped, withRatings] = await runs(container);
    expect(withRatings.moodBefore, 2);
    expect(withRatings.moodAfter, 4);
    expect(skipped.moodBefore, isNull);
    expect(skipped.moodAfter, isNull);
  });

  test('a Mood Rating outside 1 to 5 is refused', () async {
    final container = containerWith();

    expect(
      () => repo(container).start(breathing, moodBefore: 6),
      throwsRangeError,
    );
    final id = await repo(container).start(breathing);
    expect(() => repo(container).finish(id, moodAfter: 0), throwsRangeError);
  });
}
