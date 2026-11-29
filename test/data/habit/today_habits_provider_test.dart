import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/habit/habit_repository.dart';

import '../../helpers/test_database.dart';

void main() {
  late DateTime now;
  late ProviderContainer container;

  // 2026-11-18 is a Wednesday, 2026-11-19 a Thursday.
  List<String>? today() => [
    for (final t in container.read(todayHabitsProvider).value ?? [])
      '${t.habit.title}:${t.ticked}',
  ];

  /// Lets drift's stream queries and Riverpod settle in fake time.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  /// A container whose clock is [now]: at 23:59 on Wednesday, with a
  /// Habit due every day (ticked) and one due only on Thursday.
  Future<void> setUpAt2359(WidgetTester tester) async {
    now = DateTime(2026, 11, 18, 23, 59);
    container = ProviderContainer(
      overrides: [
        overrideDatabase(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    // Keep the provider alive, as the Habits tab will.
    container.listen(todayHabitsProvider, (_, _) {});
    final repo = container.read(habitRepositoryProvider);
    final walk = await repo.add(
      title: 'Walk',
      time: HabitTime.morning,
      repeatDays: {1, 2, 3, 4, 5, 6, 7},
    );
    await repo.add(
      title: 'Gym',
      time: HabitTime.evening,
      repeatDays: {DateTime.thursday},
    );
    await repo.tick(walk);
    await settle(tester);
    expect(today(), ['Walk:true']);
  }

  testWidgets('refreshes at local midnight', (tester) async {
    await setUpAt2359(tester);

    // The phone stays awake past midnight: the timer fires.
    now = DateTime(2026, 11, 19, 0, 1);
    await tester.pump(const Duration(minutes: 2));
    await settle(tester);

    expect(today(), ['Walk:false', 'Gym:false']);

    container.dispose();
  });

  testWidgets('refreshes when the app comes back to the foreground', (
    tester,
  ) async {
    await setUpAt2359(tester);

    // The phone slept through midnight, so the timer never ran.
    now = DateTime(2026, 11, 19, 8);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);

    expect(today(), ['Walk:false', 'Gym:false']);

    container.dispose();
  });
}
