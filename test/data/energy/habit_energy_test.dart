import 'dart:math';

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

  /// Ticks [ids] in order, a minute apart, so their tick times differ.
  Future<void> tickInOrder(ProviderContainer container, List<int> ids) async {
    for (final id in ids) {
      now = now.add(const Duration(minutes: 1));
      await habits(container).tick(id);
    }
  }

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

  test('unticking a capped tick changes nothing', () async {
    final container = containerWith();
    final ids = await addHabits(container, 6);
    await tickInOrder(container, ids);

    await habits(container).untick(ids.last);

    expect(await tickedToday(container), 5);
    expect(await total(container), 5 * tick);
  });

  test('unticking a paid tick pays the earliest unpaid one', () async {
    final container = containerWith();
    final [a, b, c, d, e, f] = await addHabits(container, 6);
    await tickInOrder(container, [a, b, c, d, e, f]);

    await habits(container).untick(b);
    expect(await total(container), 5 * tick);

    // F is paid now: unticking it takes its Energy back.
    await habits(container).untick(f);
    expect(await total(container), 4 * tick);
  });

  test('two paid unticks pay the two earliest unpaid ticks', () async {
    final container = containerWith();
    final [a, b, c, d, e, f, g] = await addHabits(container, 7);
    await tickInOrder(container, [a, b, c, d, e, f, g]);

    await habits(container).untick(a);
    await habits(container).untick(b);
    expect(await total(container), 5 * tick);

    // F and G are both paid now.
    await habits(container).untick(f);
    expect(await total(container), 4 * tick);
    await habits(container).untick(g);
    expect(await total(container), 3 * tick);
  });

  test('the earliest unpaid tick is paid first, by tick time', () async {
    final container = containerWith();
    final [a, b, c, d, e, f, g] = await addHabits(container, 7);
    // G is ticked before F, so G is the earlier unpaid tick.
    await tickInOrder(container, [a, b, c, d, e, g, f]);

    await habits(container).untick(a);
    expect(await total(container), 5 * tick);

    // Unticking F (still unpaid) changes nothing; G was paid.
    await habits(container).untick(f);
    expect(await total(container), 5 * tick);
  });

  test(
    'Habit Energy for a day is always min(ticked, 5) × 5, never above 25',
    () async {
      final container = containerWith();
      final ids = await addHabits(container, 8);
      final random = Random(34);
      for (var step = 0; step < 200; step++) {
        now = now.add(const Duration(seconds: 1));
        final id = ids[random.nextInt(ids.length)];
        if (random.nextBool()) {
          await habits(container).tick(id);
        } else {
          await habits(container).untick(id);
        }
        final ticked = await tickedToday(container);
        final energy = await total(container);
        expect(energy, min(ticked, 5) * tick, reason: 'step $step');
        expect(energy, lessThanOrEqualTo(5 * tick));
      }
    },
  );

  test('Undo after midnight unticks the day of its tick', () async {
    final container = containerWith();
    final [walk] = await addHabits(container, 1);
    now = DateTime(2026, 11, 18, 23, 59, 58);
    final day = await habits(container).tick(walk);
    expect(await total(container), tick);

    now = DateTime(2026, 11, 19, 0, 0, 1);
    await habits(container).untick(walk, day: day);

    expect(await total(container), 0);
    now = DateTime(2026, 11, 18, 23, 59, 59);
    container.invalidate(todayHabitsProvider);
    expect(await tickedToday(container), 0);
  });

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
