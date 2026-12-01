import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/app/orb_app.dart';
import 'package:orb_pm/app/router.dart';
import 'package:orb_pm/app/theme/app_theme.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/habit/habit_repository.dart';
import 'package:orb_pm/features/habits/todays_habits_card.dart';
import 'package:orb_pm/shared/copy.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  Future<ProviderContainer> pumpHabitsCard(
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
          home: Scaffold(
            body: SingleChildScrollView(
              child: TodaysHabitsCard(onAdd: onAdd),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  group('TodaysHabitsCard (PMG6-78 & PMG6-81)', () {
    testWidgets('shows empty state, 0 of 0 count, and 48dp Add button', (
      tester,
    ) async {
      var addTapped = false;
      await pumpHabitsCard(
        tester,
        now: DateTime(2026, 11, 18, 9),
        onAdd: () => addTapped = true,
      );

      expect(find.text(HabitsCopy.title), findsOneWidget);
      expect(find.text('0 of 0'), findsOneWidget);
      expect(find.text(HabitsCopy.startSmall), findsOneWidget);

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
        await pumpHabitsCard(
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
        await pumpHabitsCard(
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
          await pumpHabitsCard(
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

          final untickedRow = find.byKey(ValueKey('habit-row-$untickedId'));
          expect(
            tester.getSize(untickedRow).height,
            greaterThanOrEqualTo(48),
          );
          expect(
            tester.getSemantics(untickedRow),
            matchesSemantics(
              label: 'Drink water, not done',
              isButton: true,
              hasLongPressAction: true,
              hasScrollLeftAction: true,
              hasScrollRightAction: true,
            ),
          );

          await tester.tap(
            find.byKey(const ValueKey('habits-group-header-done')),
          );
          await tester.pumpAndSettle();

          final tickedRow = find.byKey(ValueKey('habit-row-$tickedId'));
          expect(tester.getSize(tickedRow).height, greaterThanOrEqualTo(48));
          expect(
            tester.getSemantics(tickedRow),
            matchesSemantics(
              label: 'Stretch, done',
              isButton: true,
              hasLongPressAction: true,
            ),
          );
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'tapping a habit ticks it, moves it to Done, and Undo unticks it',
      (tester) async {
        late int drinkId;
        await pumpHabitsCard(
          tester,
          now: DateTime(2026, 11, 18, 9),
          seed: (repo) async {
            drinkId = await repo.add(
              title: 'Drink water',
              time: HabitTime.morning,
              repeatDays: allDays,
            );
            await repo.add(
              title: 'Stretch',
              time: HabitTime.morning,
              repeatDays: allDays,
            );
          },
        );

        expect(find.text('0 of 2'), findsOneWidget);
        await tester.tap(find.byKey(ValueKey('habit-row-$drinkId')));
        await tester.pumpAndSettle();

        expect(find.text('1 of 2'), findsOneWidget);
        expect(find.text('Drink water'), findsNothing);
        expect(find.byKey(const ValueKey('habits-group-done')), findsOneWidget);
        expect(find.text(HabitsCopy.tickedSnackbar), findsOneWidget);
        expect(find.text(HabitsCopy.undo), findsOneWidget);

        final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(snackBar.duration, const Duration(seconds: 4));

        await tester.tap(find.text(HabitsCopy.undo));
        await tester.pumpAndSettle();

        expect(find.text('0 of 2'), findsOneWidget);
        expect(find.text('Drink water'), findsOneWidget);
        expect(find.byKey(const ValueKey('habits-group-done')), findsNothing);
      },
    );

    testWidgets(
      'swiping right ticks a habit with Undo snackbar; swiping left does nothing',
      (tester) async {
        late int drinkId;
        await pumpHabitsCard(
          tester,
          now: DateTime(2026, 11, 18, 9),
          seed: (repo) async {
            drinkId = await repo.add(
              title: 'Drink water',
              time: HabitTime.morning,
              repeatDays: allDays,
            );
          },
        );

        final row = find.byKey(ValueKey('habit-row-$drinkId'));

        await tester.drag(row, const Offset(-400, 0));
        await tester.pumpAndSettle();
        expect(find.text('0 of 1'), findsOneWidget);
        expect(find.text('Drink water'), findsOneWidget);

        await tester.drag(row, const Offset(400, 0));
        await tester.pumpAndSettle();
        expect(find.text('1 of 1'), findsOneWidget);
        expect(find.text('Drink water'), findsNothing);
        expect(find.text(HabitsCopy.tickedSnackbar), findsOneWidget);
        expect(find.text(HabitsCopy.undo), findsOneWidget);
      },
    );

    testWidgets(
      'tapping a habit in Done unticks it for today only',
      (tester) async {
        final db = memoryDatabase();
        var now = DateTime(2026, 11, 17, 9);
        final yesterdayRepo = HabitRepository(db, now: () => now);
        final drinkId = await yesterdayRepo.add(
          title: 'Drink water',
          time: HabitTime.morning,
          repeatDays: allDays,
        );
        await yesterdayRepo.tick(drinkId);

        now = DateTime(2026, 11, 18, 9);
        final container = ProviderContainer(
          overrides: [
            overrideDatabase(db),
            clockProvider.overrideWithValue(() => now),
          ],
        );
        addTearDown(container.dispose);
        await container.read(habitRepositoryProvider).tick(drinkId);

        await tester.pumpWidget(
          ContainerScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const Scaffold(
                body: SingleChildScrollView(child: TodaysHabitsCard()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 of 1'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey('habits-group-header-done')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('habit-row-$drinkId')));
        await tester.pumpAndSettle();

        expect(find.text('0 of 1'), findsOneWidget);
        expect(find.byKey(const ValueKey('habits-group-done')), findsNothing);
        expect(find.text('Drink water'), findsOneWidget);

        final logs = await db.select(db.habitLog).get();
        expect(logs, hasLength(1));
        expect(logs.single.day, '2026-11-17');
      },
    );

    testWidgets(
      'at local midnight yesterday unticked habits drop off quietly with no missed UI',
      (tester) async {
        var now = DateTime(2026, 11, 18, 23, 59);
        final container = ProviderContainer(
          overrides: [
            overrideDatabase(),
            clockProvider.overrideWithValue(() => now),
          ],
        );
        addTearDown(container.dispose);

        final repo = container.read(habitRepositoryProvider);
        final walk = await repo.add(
          title: 'Walk',
          time: HabitTime.morning,
          repeatDays: allDays,
        );
        await repo.add(
          title: 'Wednesday stretch',
          time: HabitTime.evening,
          repeatDays: {DateTime.wednesday},
        );
        await repo.tick(walk);

        await tester.pumpWidget(
          ContainerScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const Scaffold(
                body: SingleChildScrollView(child: TodaysHabitsCard()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 of 2'), findsOneWidget);
        expect(find.text('Wednesday stretch'), findsOneWidget);

        now = DateTime(2026, 11, 19, 0, 1);
        await tester.pump(const Duration(minutes: 2));
        await tester.pumpAndSettle();

        expect(find.text('0 of 1'), findsOneWidget);
        expect(find.text('Wednesday stretch'), findsNothing);
        expect(find.textContaining('missed', findRichText: true), findsNothing);
        expect(find.textContaining('Missed', findRichText: true), findsNothing);
      },
    );

    testWidgets(
      'Today\'s Habits card renders on Home and updates straight away on tick',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'profile.userName': 'Dara',
          'profile.pigName': 'Mochi',
          'profile.trait': 'gentle',
          'profile.onboardingDone': true,
        });
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = const Size(1179, 2556);
        addTearDown(tester.view.reset);

        final now = DateTime(2026, 11, 18, 9);
        final db = memoryDatabase();
        final repo = HabitRepository(db, now: () => now);
        final drinkId = await repo.add(
          title: 'Drink water',
          time: HabitTime.morning,
          repeatDays: allDays,
        );
        await repo.add(
          title: 'Stretch',
          time: HabitTime.morning,
          repeatDays: allDays,
        );

        final router = createRouter();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              routerProvider.overrideWithValue(router),
              overrideDatabase(db),
              clockProvider.overrideWithValue(() => now),
            ],
            child: const OrbApp(),
          ),
        );
        await tester.pumpAndSettle();

        final card = find.byKey(const ValueKey('home-habits-card'));
        await tester.scrollUntilVisible(card, 200);
        expect(card, findsOneWidget);
        expect(find.text("Today's Habits"), findsOneWidget);
        expect(find.text('0 of 2'), findsOneWidget);

        final row = find.byKey(ValueKey('habit-row-$drinkId'));
        await tester.scrollUntilVisible(row, 200);
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        await tester.tap(row);
        await tester.pumpAndSettle();

        expect(find.text('1 of 2'), findsOneWidget);
        expect(find.text(HabitsCopy.tickedSnackbar), findsOneWidget);
      },
    );

    testWidgets('PMG6-82: no Habits shows a kind line and an Add button', (
      tester,
    ) async {
      var addTapped = false;
      await pumpHabitsCard(
        tester,
        now: DateTime(2026, 11, 18, 9),
        onAdd: () => addTapped = true,
      );

      expect(find.byKey(const ValueKey('habits-start-small')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('habits-empty-add-button')));
      expect(addTapped, isTrue);
    });

    testWidgets('PMG6-82: all due Habits ticked shows "All done for today"', (
      tester,
    ) async {
      await pumpHabitsCard(
        tester,
        now: DateTime(2026, 11, 18, 9),
        seed: (repo) async {
          final id = await repo.add(
            title: 'Drink water',
            time: HabitTime.morning,
            repeatDays: allDays,
          );
          await repo.tick(id);
        },
      );

      expect(find.byKey(const ValueKey('habits-all-done')), findsOneWidget);
      expect(find.text(HabitsCopy.allDoneToday), findsOneWidget);
    });

    testWidgets('PMG6-82: Habits exist but none due shows "Nothing due today"', (
      tester,
    ) async {
      await pumpHabitsCard(
        tester,
        now: DateTime(2026, 11, 18, 9), // a Wednesday
        seed: (repo) async {
          await repo.add(
            title: 'Thursday gym',
            time: HabitTime.afternoon,
            repeatDays: {DateTime.thursday},
          );
        },
      );

      expect(find.byKey(const ValueKey('habits-nothing-due')), findsOneWidget);
      expect(find.byKey(const ValueKey('habits-start-small')), findsNothing);
    });
  });
}