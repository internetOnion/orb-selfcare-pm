import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/habit/all_habits.dart';
import 'package:orb_pm/data/habit/habit_repository.dart';

import '../../helpers/test_database.dart';

void main() {
  const allDays = {1, 2, 3, 4, 5, 6, 7};
  // 2026-11-18 is a Wednesday.
  final now = DateTime(2026, 11, 18, 9);
  late ProviderContainer container;
  late HabitRepository repo;

  AllHabits? allHabits() => container.read(allHabitsProvider).value;

  /// Lets drift's stream queries and Riverpod settle in fake time.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  void setUpContainer() {
    container = ProviderContainer(
      overrides: [
        overrideDatabase(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    // Keep it alive, as the All Habits screen does.
    container.listen(allHabitsProvider, (_, _) {});
    repo = container.read(habitRepositoryProvider);
  }

  testWidgets('is empty with no Habits', (tester) async {
    setUpContainer();
    await settle(tester);

    expect(allHabits()!.active, isEmpty);
    expect(allHabits()!.paused, isEmpty);
    expect(allHabits()!.count, 0);

    container.dispose();
  });

  testWidgets(
    'lists every active Habit, due today or not, by time of day, with its '
    'repeat days, time of day and icon',
    (tester) async {
      setUpContainer();
      await repo.add(
        title: 'Journal',
        time: HabitTime.evening,
        repeatDays: allDays,
        icon: HabitIcon.moon,
      );
      await repo.add(
        title: 'Thursday gym',
        time: HabitTime.afternoon,
        repeatDays: {DateTime.thursday},
        icon: HabitIcon.weights,
      );
      await repo.add(
        title: 'Walk to class',
        time: HabitTime.morning,
        repeatDays: {1, 2, 3, 4, 5},
        icon: HabitIcon.walk,
      );
      await settle(tester);

      final active = allHabits()!.active;
      expect(active.map((h) => h.title), [
        'Walk to class',
        'Thursday gym',
        'Journal',
      ]);
      expect(active.map((h) => h.time), [
        HabitTime.morning,
        HabitTime.afternoon,
        HabitTime.evening,
      ]);
      expect(active[1].repeatDays, {DateTime.thursday});
      expect(active.map((h) => h.icon), [
        HabitIcon.walk,
        HabitIcon.weights,
        HabitIcon.moon,
      ]);
      expect(allHabits()!.count, 3);

      container.dispose();
    },
  );

  testWidgets('follows adds, edits and deletes', (tester) async {
    setUpContainer();
    final walk = await repo.add(
      title: 'Walk to class',
      time: HabitTime.morning,
      repeatDays: allDays,
    );
    final journal = await repo.add(
      title: 'Journal',
      time: HabitTime.evening,
      repeatDays: allDays,
    );
    await settle(tester);
    expect(allHabits()!.count, 2);

    await repo.edit(walk, title: 'Walk to the library', repeatDays: {6, 7});
    await settle(tester);
    final edited = allHabits()!.active.first;
    expect(edited.title, 'Walk to the library');
    expect(edited.repeatDays, {6, 7});

    await repo.archive(journal);
    await settle(tester);
    expect(allHabits()!.active.map((h) => h.title), ['Walk to the library']);
    expect(allHabits()!.count, 1);

    container.dispose();
  });

  testWidgets('ticking a Habit keeps it on the list', (tester) async {
    setUpContainer();
    final walk = await repo.add(
      title: 'Walk to class',
      time: HabitTime.morning,
      repeatDays: allDays,
    );
    await settle(tester);

    await repo.tick(walk);
    await settle(tester);

    expect(allHabits()!.active.map((h) => h.title), ['Walk to class']);

    container.dispose();
  });
}
