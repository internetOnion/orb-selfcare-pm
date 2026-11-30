import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/app/theme/app_theme.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/habit/habit_repository.dart';
import 'package:orb_pm/features/habits/habits_screen.dart';
import 'package:orb_pm/shared/copy.dart';

import '../../helpers/container_scope.dart';
import '../../helpers/test_database.dart';

void main() {
  // 2026-11-18 is a Wednesday.
  const allDays = {1, 2, 3, 4, 5, 6, 7};

  group('currentHabitTime', () {
    test('maps local hours to morning, afternoon, and evening', () {
      expect(currentHabitTime(DateTime(2026, 11, 18, 0, 0)), HabitTime.morning);
      expect(currentHabitTime(DateTime(2026, 11, 18, 8, 30)), HabitTime.morning);
      expect(
        currentHabitTime(DateTime(2026, 11, 18, 11, 59)),
        HabitTime.morning,
      );
      expect(
        currentHabitTime(DateTime(2026, 11, 18, 12, 0)),
        HabitTime.afternoon,
      );
      expect(
        currentHabitTime(DateTime(2026, 11, 18, 16, 59)),
        HabitTime.afternoon,
      );
      expect(
        currentHabitTime(DateTime(2026, 11, 18, 17, 0)),
        HabitTime.evening,
      );
      expect(
        currentHabitTime(DateTime(2026, 11, 18, 23, 59)),
        HabitTime.evening,
      );
    });
  });

  Future<ProviderContainer> pumpHabits(
    WidgetTester tester, {
    required DateTime now,
    Future<void> Function(HabitRepository repo)? seed,
    VoidCallback? onAdd,
  }) async {
    final container = ProviderContainer(
      overrides: [
        overrideDatabase(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);

    if (seed != null) {
      await seed(container.read(habitRepositoryProvider));
    }

    await tester.pumpWidget(
      ContainerScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: HabitsScreen(onAdd: onAdd),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  group('HabitsScreen', () {
    testWidgets('shows empty state, 0 of 0 count, and 48dp Add button', (
      tester,
    ) async {
      var addTapped = false;
      await pumpHabits(
        tester,
        now: DateTime(2026, 11, 18, 9),
        onAdd: () => addTapped = true,
      );

      expect(find.text(HabitsCopy.title), findsOneWidget);
      expect(find.text('0 of 0'), findsOneWidget);
      expect(find.text(HabitsCopy.emptyTitle), findsOneWidget);

      final addButton = find.byKey(const ValueKey('habits-add-button'));
      expect(addButton, findsOneWidget);
      final size = tester.getSize(addButton);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));

      await tester.tap(addButton);
      expect(addTapped, isTrue);
    });

    testWidgets(
      'groups due habits by time of day, opens current part of day, collapses others until tapped',
      (tester) async {
        // 14:00 -> Afternoon is the current part of the day.
        await pumpHabits(
          tester,
          now: DateTime(2026, 11, 18, 14),
          seed: (repo) async {
            await repo.add(
              title: 'Drink water',
              time: HabitTime.morning,
              repeatDays: allDays,
            );
            await repo.add(
              title: 'Short walk',
              time: HabitTime.afternoon,
              repeatDays: allDays,
            );
            await repo.add(
              title: 'Read a chapter',
              time: HabitTime.evening,
              repeatDays: allDays,
            );
            await repo.add(
              title: 'Stretch',
              time: HabitTime.anytime,
              repeatDays: allDays,
            );
            // Not due on Wednesday: must not appear.
            await repo.add(
              title: 'Thursday gym',
              time: HabitTime.afternoon,
              repeatDays: {DateTime.thursday},
            );
          },
        );

        expect(find.text('0 of 4'), findsOneWidget);
        expect(find.text('Thursday gym'), findsNothing);

        // Groups appear in Morning, Afternoon, Evening, Anytime order.
        final morningTop = tester
            .getTopLeft(find.byKey(const ValueKey('habits-group-morning')))
            .dy;
        final afternoonTop = tester
            .getTopLeft(find.byKey(const ValueKey('habits-group-afternoon')))
            .dy;
        final eveningTop = tester
            .getTopLeft(find.byKey(const ValueKey('habits-group-evening')))
            .dy;
        final anytimeTop = tester
            .getTopLeft(find.byKey(const ValueKey('habits-group-anytime')))
            .dy;
        expect(morningTop, lessThan(afternoonTop));
        expect(afternoonTop, lessThan(eveningTop));
        expect(eveningTop, lessThan(anytimeTop));

        // Only Afternoon is expanded initially.
        expect(find.text('Short walk'), findsOneWidget);
        expect(find.text('Drink water'), findsNothing);
        expect(find.text('Read a chapter'), findsNothing);
        expect(find.text('Stretch'), findsNothing);

        // Tapping Morning opens it.
        await tester.tap(
          find.byKey(const ValueKey('habits-group-header-morning')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Drink water'), findsOneWidget);

        // Tapping Anytime opens it.
        await tester.tap(
          find.byKey(const ValueKey('habits-group-header-anytime')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Stretch'), findsOneWidget);
      },
    );

    testWidgets(
      'moves ticked habits into a collapsed Done group and shows quiet count',
      (tester) async {
        await pumpHabits(
          tester,
          now: DateTime(2026, 11, 18, 9),
          seed: (repo) async {
            final a = await repo.add(
              title: 'Drink water',
              time: HabitTime.morning,
              repeatDays: allDays,
            );
            final b = await repo.add(
              title: 'Make bed',
              time: HabitTime.morning,
              repeatDays: allDays,
            );
            await repo.add(
              title: 'Take vitamins',
              time: HabitTime.morning,
              repeatDays: allDays,
            );
            await repo.add(
              title: 'Walk outside',
              time: HabitTime.afternoon,
              repeatDays: allDays,
            );
            await repo.add(
              title: 'Journal',
              time: HabitTime.evening,
              repeatDays: allDays,
            );
            await repo.tick(a);
            await repo.tick(b);
          },
        );

        // Quiet "2 of 5" count next to heading.
        expect(find.text('2 of 5'), findsOneWidget);

        // Ticked habits are not in Morning, and Done starts collapsed.
        expect(find.text('Take vitamins'), findsOneWidget);
        expect(find.text('Drink water'), findsNothing);
        expect(find.text('Make bed'), findsNothing);
        expect(find.byKey(const ValueKey('habits-group-done')), findsOneWidget);

        // Tapping Done expands it to reveal the ticked habits.
        await tester.tap(
          find.byKey(const ValueKey('habits-group-header-done')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Drink water'), findsOneWidget);
        expect(find.text('Make bed'), findsOneWidget);
      },
    );

    testWidgets(
      'every habit row has a 48dp touch target and a TalkBack label',
      (tester) async {
        late int untickedId;
        late int tickedId;

        final semantics = tester.ensureSemantics();
        try {
          await pumpHabits(
            tester,
            now: DateTime(2026, 11, 18, 9),
            seed: (repo) async {
              untickedId = await repo.add(
                title: 'Drink water',
                time: HabitTime.morning,
                repeatDays: allDays,
              );
              tickedId = await repo.add(
                title: 'Stretch',
                time: HabitTime.morning,
                repeatDays: allDays,
              );
              await repo.tick(tickedId);
            },
          );

          // Check unticked row size and TalkBack label.
          final untickedRow = find.byKey(ValueKey('habit-row-$untickedId'));
          expect(
            tester.getSize(untickedRow).height,
            greaterThanOrEqualTo(48),
          );
          expect(
            tester.getSemantics(untickedRow),
            matchesSemantics(label: 'Drink water, not done', isButton: true),
          );

          // Expand Done group and check ticked row size and TalkBack label.
          await tester.tap(
            find.byKey(const ValueKey('habits-group-header-done')),
          );
          await tester.pumpAndSettle();

          final tickedRow = find.byKey(ValueKey('habit-row-$tickedId'));
          expect(tester.getSize(tickedRow).height, greaterThanOrEqualTo(48));
          expect(
            tester.getSemantics(tickedRow),
            matchesSemantics(label: 'Stretch, done', isButton: true),
          );
        } finally {
          semantics.dispose();
        }
      },
    );
  });
}
