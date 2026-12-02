import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/habit/habit_repository.dart';
import 'package:orb_pm/features/habits/habits_screen.dart';

void main() {
  late DateTime now;
  late ProviderContainer container;
  late List<HabitTime> changes;

  HabitTime current() => container.read(currentHabitTimeProvider);

  /// A container whose clock reads [now], listened to as the list does.
  void setUpAt(DateTime start) {
    now = start;
    changes = [];
    container = ProviderContainer(
      overrides: [clockProvider.overrideWithValue(() => now)],
    );
    container.listen(currentHabitTimeProvider, (_, next) => changes.add(next));
  }

  void resume(WidgetTester tester) {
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
  }

  testWidgets('moves to the afternoon at 12:00 while the app stays open', (
    tester,
  ) async {
    setUpAt(DateTime(2026, 11, 18, 11, 59));
    expect(current(), HabitTime.morning);

    now = DateTime(2026, 11, 18, 12, 0, 1);
    await tester.pump(const Duration(minutes: 1, seconds: 1));

    expect(current(), HabitTime.afternoon);
    expect(changes, [HabitTime.afternoon]);
    container.dispose();
  });

  testWidgets('moves to the evening at 17:00', (tester) async {
    setUpAt(DateTime(2026, 11, 18, 16, 30));
    expect(current(), HabitTime.afternoon);

    now = DateTime(2026, 11, 18, 17, 0, 1);
    await tester.pump(const Duration(minutes: 30, seconds: 1));

    expect(current(), HabitTime.evening);
    container.dispose();
  });

  testWidgets('moves to the morning at midnight', (tester) async {
    setUpAt(DateTime(2026, 11, 18, 23, 59));
    expect(current(), HabitTime.evening);

    now = DateTime(2026, 11, 19, 0, 0, 1);
    await tester.pump(const Duration(minutes: 1, seconds: 1));

    expect(current(), HabitTime.morning);
    container.dispose();
  });

  testWidgets('catches up when the app comes back to the foreground', (
    tester,
  ) async {
    setUpAt(DateTime(2026, 11, 18, 9));
    expect(current(), HabitTime.morning);

    // The phone slept, so no timer ran.
    now = DateTime(2026, 11, 18, 19);
    resume(tester);
    await tester.pump();

    expect(current(), HabitTime.evening);
    expect(changes, [HabitTime.evening]);
    container.dispose();
  });

  testWidgets('does not tell listeners anything when the part of the day '
      'is the same after a resume', (tester) async {
    setUpAt(DateTime(2026, 11, 18, 9));
    expect(current(), HabitTime.morning);

    now = DateTime(2026, 11, 18, 10);
    resume(tester);
    await tester.pump();

    expect(current(), HabitTime.morning);
    expect(changes, isEmpty);
    container.dispose();
  });
}
