import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/energy/energy_repository.dart';
import 'package:orb_pm/data/habit/habit_repository.dart';

import '../../helpers/test_database.dart';

void main() {
  // todayHabitsProvider listens for the app coming back to the foreground.
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  const everyDay = {1, 2, 3, 4, 5, 6, 7};
  final tick = journeyConfig.habitTickEnergy;

  ProviderContainer containerWith([List<Override> overrides = const []]) {
    final container = ProviderContainer(
      overrides: [
        overrideDatabase(),
        clockProvider.overrideWithValue(() => now),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    // Keep the providers alive, as Home does.
    container.listen(energyTotalProvider, (_, _) {});
    container.listen(todayHabitsProvider, (_, _) {});
    return container;
  }

  /// The live Energy total, once drift and Riverpod have settled.
  Future<int> total(ProviderContainer container) async {
    await pumpEventQueue();
    return container.read(energyTotalProvider).requireValue;
  }

  /// How many of today's Habits are ticked, from the live provider.
  Future<int> tickedToday(ProviderContainer container) async {
    await pumpEventQueue();
    return container
        .read(todayHabitsProvider)
        .requireValue
        .where((t) => t.ticked)
        .length;
  }

  HabitRepository habits(ProviderContainer container) =>
      container.read(habitRepositoryProvider);

  /// Adds [count] Habits due every day and returns their ids.
  Future<List<int>> addHabits(ProviderContainer container, int count) async => [
    for (var i = 0; i < count; i++)
      await habits(
        container,
      ).add(title: 'Habit $i', time: HabitTime.morning, repeatDays: everyDay),
  ];

  setUp(() => now = DateTime(2026, 11, 18, 9, 30));

  test('ticking a Habit earns Habit Energy', () async {
    final container = containerWith();
    final [walk] = await addHabits(container, 1);

    await habits(container).tick(walk);

    expect(await total(container), tick);
  });

  test('ticking an already ticked Habit earns no more', () async {
    final container = containerWith();
    final [walk] = await addHabits(container, 1);

    await habits(container).tick(walk);
    await habits(container).tick(walk);

    expect(await total(container), tick);
  });

  test('a tick that is refused earns nothing', () async {
    final container = containerWith();
    final thursdayOnly = await habits(container).add(
      title: 'Gym',
      time: HabitTime.evening,
      repeatDays: {DateTime.thursday},
    );

    await expectLater(habits(container).tick(thursdayOnly), throwsStateError);

    expect(await total(container), 0);
  });

  test('only the first 5 ticks of a day earn; the 6th is saved', () async {
    final container = containerWith();
    final ids = await addHabits(container, 6);

    for (final id in ids) {
      await habits(container).tick(id);
    }

    expect(await tickedToday(container), 6);
    expect(await total(container), 5 * tick);
  });

  test('the cap starts again the next day', () async {
    final container = containerWith();
    final ids = await addHabits(container, 6);
    for (final id in ids) {
      await habits(container).tick(id);
    }

    now = DateTime(2026, 11, 19, 8);
    container.invalidate(todayHabitsProvider);
    for (final id in ids) {
      await habits(container).tick(id);
    }

    expect(await total(container), 10 * tick);
  });

  test('unticking the same day takes back that tick’s Energy', () async {
    final container = containerWith();
    final [walk, read] = await addHabits(container, 2);
    await habits(container).tick(walk);
    await habits(container).tick(read);

    await habits(container).untick(walk);

    expect(await tickedToday(container), 1);
    expect(await total(container), tick);
  });

  test('unticking a tick that earned nothing takes nothing back', () async {
    final container = containerWith();
    final ids = await addHabits(container, 6);
    for (final id in ids) {
      await habits(container).tick(id);
    }

    await habits(container).untick(ids.last);

    expect(await total(container), 5 * tick);
  });

  test(
    'after an untick, a capped tick stays unpaid but the next tick earns',
    () async {
      final container = containerWith();
      final ids = await addHabits(container, 7);
      for (final id in ids.take(6)) {
        await habits(container).tick(id);
      }

      await habits(container).untick(ids.first);
      expect(await total(container), 4 * tick);

      // Tapping the 6th again changes nothing: it is already ticked.
      await habits(container).tick(ids[5]);
      expect(await total(container), 4 * tick);

      // A new tick fills the free place, and the cap holds again.
      await habits(container).tick(ids[6]);
      expect(await total(container), 5 * tick);
      await habits(container).tick(ids.first);
      expect(await total(container), 5 * tick);
    },
  );

  test('unticking and ticking again earns once', () async {
    final container = containerWith();
    final [walk] = await addHabits(container, 1);

    await habits(container).tick(walk);
    await habits(container).untick(walk);
    await habits(container).tick(walk);

    expect(await total(container), tick);
  });

  test('unticking today keeps the Energy of earlier days', () async {
    final container = containerWith();
    final [walk] = await addHabits(container, 1);
    await habits(container).tick(walk);

    now = DateTime(2026, 11, 19, 8);
    await habits(container).tick(walk);
    await habits(container).untick(walk);

    expect(await total(container), tick);
  });

  test('deleting a Habit keeps the Energy it earned', () async {
    final container = containerWith();
    final [walk, read] = await addHabits(container, 2);
    await habits(container).tick(walk);
    await habits(container).tick(read);

    await habits(container).archive(walk);

    expect(await tickedToday(container), 1);
    expect(await total(container), 2 * tick);
  });

  test('editing a Habit off today keeps the Energy it earned', () async {
    final container = containerWith();
    final [walk] = await addHabits(container, 1);
    await habits(container).tick(walk);

    await habits(container).edit(walk, repeatDays: {DateTime.thursday});

    expect(await total(container), tick);
  });

  test('Habit Energy and the cap follow the config', () async {
    final container = containerWith([
      journeyConfigProvider.overrideWithValue(
        const JourneyConfig(habitTickEnergy: 3, habitTicksCountedPerDay: 2),
      ),
    ]);
    final ids = await addHabits(container, 3);

    for (final id in ids) {
      await habits(container).tick(id);
    }

    expect(await tickedToday(container), 3);
    expect(await total(container), 6);
  });

  test('with Habit Energy at 0, ticks still save', () async {
    final container = containerWith([
      journeyConfigProvider.overrideWithValue(
        const JourneyConfig(habitTickEnergy: 0),
      ),
    ]);
    final [walk] = await addHabits(container, 1);

    await habits(container).tick(walk);

    expect(await tickedToday(container), 1);
    expect(await total(container), 0);
  });
}
