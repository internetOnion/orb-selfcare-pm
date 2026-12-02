import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/app/theme/app_theme.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/habit/habit_repository.dart';
import 'package:orb_pm/features/habits/habits_left_card.dart';
import 'package:orb_pm/shared/copy.dart';

import '../../helpers/container_scope.dart';
import '../../helpers/test_database.dart';

void main() {
  const allDays = {1, 2, 3, 4, 5, 6, 7};
  final now = DateTime(2026, 11, 18, 9);

  Future<void> pumpCard(
    WidgetTester tester, {
    Future<void> Function(HabitRepository repo)? seed,
    VoidCallback? onTap,
  }) async {
    final container = ProviderContainer(
      overrides: [
        overrideDatabase(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    if (seed != null) await seed(container.read(habitRepositoryProvider));

    await tester.pumpWidget(
      ContainerScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: HabitsLeftCard(onTap: onTap ?? () {})),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('is hidden when the user has no Habits', (tester) async {
    await pumpCard(tester);
    expect(find.byKey(const ValueKey('home-habits-left-card')), findsNothing);
  });

  testWidgets('shows how many Habits are left and opens on tap', (
    tester,
  ) async {
    var tapped = false;
    await pumpCard(
      tester,
      onTap: () => tapped = true,
      seed: (repo) async {
        final a = await repo.add(
          title: 'Drink water',
          time: HabitTime.morning,
          repeatDays: allDays,
        );
        await repo.add(
          title: 'Stretch',
          time: HabitTime.morning,
          repeatDays: allDays,
        );
        await repo.add(
          title: 'Journal',
          time: HabitTime.evening,
          repeatDays: allDays,
        );
        await repo.tick(a);
      },
    );

    expect(find.text(HabitsCopy.leftToday(2)), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-habits-left-card')));
    expect(tapped, isTrue);
  });

  testWidgets('says "All done for today" when everything is ticked', (
    tester,
  ) async {
    await pumpCard(
      tester,
      seed: (repo) async {
        final id = await repo.add(
          title: 'Drink water',
          time: HabitTime.morning,
          repeatDays: allDays,
        );
        await repo.tick(id);
      },
    );

    expect(find.text(HabitsCopy.allDoneToday), findsOneWidget);
  });

  testWidgets('is hidden when the user has Habits but none are due today', (
    tester,
  ) async {
    // 2026-11-18 is a Wednesday; this Habit is Thursdays only.
    await pumpCard(
      tester,
      seed: (repo) => repo.add(
        title: 'Thursday walk',
        time: HabitTime.morning,
        repeatDays: {4},
      ),
    );
    expect(find.byKey(const ValueKey('home-habits-left-card')), findsNothing);
  });
}
