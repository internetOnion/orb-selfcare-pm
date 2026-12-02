import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/habit/habit_repository.dart';

import '../../helpers/test_database.dart';

void main() {
  const allDays = {1, 2, 3, 4, 5, 6, 7};
  // 2026-11-18 is a Wednesday.
  final now = DateTime(2026, 11, 18, 9);
  late ProviderContainer container;
  late HabitRepository repo;

  HabitProgress progress() => container.read(todayHabitProgressProvider);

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
    // Keep it alive, as Home and the Habits tab do.
    container.listen(todayHabitProgressProvider, (_, _) {});
    repo = container.read(habitRepositoryProvider);
  }

  testWidgets('is 0 of 0 with no Habits', (tester) async {
    setUpContainer();
    await settle(tester);

    expect(progress(), (done: 0, total: 0));
    expect(progress().allDone, isFalse);

    container.dispose();
  });

  testWidgets('counts only Habits due today', (tester) async {
    setUpContainer();
    await repo.add(
      title: 'Walk to class',
      time: HabitTime.morning,
      repeatDays: allDays,
    );
    await repo.add(
      title: 'Journal',
      time: HabitTime.evening,
      repeatDays: allDays,
    );
    await repo.add(
      title: 'Thursday gym',
      time: HabitTime.evening,
      repeatDays: {DateTime.thursday},
    );
    await settle(tester);

    expect(progress(), (done: 0, total: 2));

    container.dispose();
  });

  testWidgets('follows ticks and unticks', (tester) async {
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

    await repo.tick(walk);
    await settle(tester);
    expect(progress(), (done: 1, total: 2));
    expect(progress().allDone, isFalse);

    await repo.tick(journal);
    await settle(tester);
    expect(progress(), (done: 2, total: 2));
    expect(progress().allDone, isTrue);

    await repo.untick(walk);
    await settle(tester);
    expect(progress(), (done: 1, total: 2));
    expect(progress().allDone, isFalse);

    container.dispose();
  });

  testWidgets('stops counting a deleted Habit', (tester) async {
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
    await repo.tick(walk);
    await settle(tester);

    await repo.archive(journal);
    await settle(tester);

    expect(progress(), (done: 1, total: 1));
    expect(progress().allDone, isTrue);

    container.dispose();
  });
}
