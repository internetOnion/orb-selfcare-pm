import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/habit/habit_repository.dart';

import '../../helpers/test_database.dart';

// A Habit's Need and icon (#60).
void main() {
  // 2026-11-18 is a Wednesday.
  final now = DateTime(2026, 11, 18, 9, 30);
  const everyDay = {1, 2, 3, 4, 5, 6, 7};
  late ProviderContainer container;

  /// A container on the in-memory database, kept alive as the Habits tab
  /// does.
  void setUpContainer() {
    container = ProviderContainer(
      overrides: [
        overrideDatabase(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    container.listen(activeHabitsProvider, (_, _) {});
    container.listen(todayHabitsProvider, (_, _) {});
  }

  /// Lets drift's stream queries and Riverpod settle in fake time.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  HabitRepository repo() => container.read(habitRepositoryProvider);

  Future<int> addHabit(String title, {Need? need, HabitIcon? icon}) =>
      repo().add(
        title: title,
        time: HabitTime.morning,
        repeatDays: everyDay,
        need: need,
        icon: icon ?? HabitIcon.fallback,
      );

  /// The only active Habit, once the providers have caught up.
  Future<Habit> onlyHabit(WidgetTester tester) async {
    await settle(tester);
    return container.read(activeHabitsProvider).requireValue.single;
  }

  /// Runs [body] in a fresh container, disposed at the end.
  void containerTest(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(name, (tester) async {
      setUpContainer();
      await body(tester);
      container.dispose();
    });
  }

  containerTest('a new Habit keeps its Need and icon', (tester) async {
    await addHabit('Breathe', need: Need.calmDown, icon: HabitIcon.breath);

    final habit = await onlyHabit(tester);
    expect(habit.need, Need.calmDown);
    expect(habit.icon, HabitIcon.breath);
  });

  containerTest('without a Need or icon, it has no Need and the default icon', (
    tester,
  ) async {
    await repo().add(
      title: 'Walk',
      time: HabitTime.morning,
      repeatDays: everyDay,
    );

    final habit = await onlyHabit(tester);
    expect(habit.need, isNull);
    expect(habit.icon, HabitIcon.fallback);
  });

  containerTest("today's Habits carry the Need and icon too", (tester) async {
    await addHabit('Walk', need: Need.move, icon: HabitIcon.walk);

    await settle(tester);
    final today = container.read(todayHabitsProvider).requireValue;
    expect(today.single.habit.need, Need.move);
    expect(today.single.habit.icon, HabitIcon.walk);
  });

  // The need column's CHECK lists the Need names by hand: a Need added to
  // the enum but not to the CHECK would fail here.
  containerTest('every Need can be saved and read back', (tester) async {
    for (final need in Need.values) {
      await addHabit(need.name, need: need);
    }

    await settle(tester);
    final habits = container.read(activeHabitsProvider).requireValue;
    expect(
      {for (final h in habits) h.title: h.need},
      {for (final need in Need.values) need.name: need},
    );
  });

  containerTest('edit changes the Need and icon and keeps the rest', (
    tester,
  ) async {
    final id = await addHabit('Read', need: Need.grow, icon: HabitIcon.book);

    await repo().edit(id, need: Need.sleepBetter, icon: HabitIcon.moon);

    final habit = await onlyHabit(tester);
    expect(habit.title, 'Read');
    expect(habit.need, Need.sleepBetter);
    expect(habit.icon, HabitIcon.moon);
  });

  containerTest('edit gives a Habit with no Need one', (tester) async {
    final id = await addHabit('Call home');

    await repo().edit(id, need: Need.connect);

    expect((await onlyHabit(tester)).need, Need.connect);
  });

  containerTest('clearNeed takes the Need away and keeps the icon', (
    tester,
  ) async {
    final id = await addHabit('Read', need: Need.grow, icon: HabitIcon.book);

    await repo().edit(id, clearNeed: true);

    final habit = await onlyHabit(tester);
    expect(habit.need, isNull);
    expect(habit.icon, HabitIcon.book);
  });

  containerTest('editing other fields keeps the Need and icon', (tester) async {
    final id = await addHabit('Read', need: Need.grow, icon: HabitIcon.book);

    await repo().edit(id, title: 'Read 10 pages', time: HabitTime.evening);

    final habit = await onlyHabit(tester);
    expect(habit.title, 'Read 10 pages');
    expect(habit.need, Need.grow);
    expect(habit.icon, HabitIcon.book);
  });

  containerTest('a Need and clearNeed together are refused', (tester) async {
    final id = await addHabit('Read', need: Need.grow);

    await expectLater(
      repo().edit(id, need: Need.move, clearNeed: true),
      throwsArgumentError,
    );
    expect((await onlyHabit(tester)).need, Need.grow);
  });

  containerTest('editing only the Need of a missing Habit is an error', (
    tester,
  ) async {
    await expectLater(repo().edit(99, need: Need.move), throwsStateError);
  });

  group('HabitIcon ids', () {
    test('every icon reads back from its id', () {
      for (final icon in HabitIcon.values) {
        expect(HabitIcon.fromId(icon.name), icon);
      }
    });

    test('a missing or unknown id reads as the default icon', () {
      expect(HabitIcon.fromId(null), HabitIcon.fallback);
      expect(HabitIcon.fromId('noSuchIcon'), HabitIcon.fallback);
    });

    test('the set is big enough for six suggestions per Need', () {
      expect(HabitIcon.values.length, greaterThanOrEqualTo(24));
    });
  });
}
