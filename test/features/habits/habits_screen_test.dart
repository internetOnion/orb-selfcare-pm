import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/app/orb_app.dart';
import 'package:orb_pm/app/router.dart';
import 'package:orb_pm/app/shell/orb_tab.dart';
import 'package:orb_pm/app/theme/app_theme.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/habit/habit_repository.dart';
import 'package:orb_pm/features/habits/habits_screen.dart';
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

  Future<ProviderContainer> pumpHomeHabits(
    WidgetTester tester, {
    required DateTime now,
    Future<void> Function(HabitRepository repo)? seed,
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
          home: const Scaffold(
            body: SingleChildScrollView(child: HomeHabitsSection()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  group('HabitsScreen', () {
    testWidgets(
      'shows heading, count, and 48dp Add button without time-of-day groups',
      (tester) async {
        var addTapped = false;
        final container = ProviderContainer(
          overrides: [
            overrideDatabase(),
            clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 9)),
          ],
        );
        addTearDown(container.dispose);
        await container.read(habitRepositoryProvider).add(
              title: 'Drink water',
              time: HabitTime.morning,
              repeatDays: allDays,
            );

        await tester.pumpWidget(
          ContainerScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light(),
              home: HabitsScreen(onAdd: () => addTapped = true),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(HabitsCopy.title), findsOneWidget);
        expect(find.text('0 of 1'), findsOneWidget);
        expect(find.text('Morning'), findsNothing);
        expect(find.text('Drink water'), findsNothing);

        final addButton = find.byKey(const ValueKey('habits-add-button'));
        expect(addButton, findsOneWidget);
        final size = tester.getSize(addButton);
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));

        await tester.tap(addButton);
        expect(addTapped, isTrue);
      },
    );
  });

  group('HomeHabitsSection', () {
    testWidgets(
      'groups due habits by time of day, opens current part of day, collapses others until tapped',
      (tester) async {
        await pumpHomeHabits(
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
            await repo.add(
              title: 'Thursday gym',
              time: HabitTime.afternoon,
              repeatDays: {DateTime.thursday},
            );
          },
        );

        expect(find.text('0 of 4 done'), findsOneWidget);
        expect(find.text('Thursday gym'), findsNothing);

        final morningTop = tester
            .getTopLeft(find.byKey(const ValueKey('home-habits-group-morning')))
            .dy;
        final afternoonTop = tester
            .getTopLeft(
              find.byKey(const ValueKey('home-habits-group-afternoon')),
            )
            .dy;
        final eveningTop = tester
            .getTopLeft(find.byKey(const ValueKey('home-habits-group-evening')))
            .dy;
        final anytimeTop = tester
            .getTopLeft(find.byKey(const ValueKey('home-habits-group-anytime')))
            .dy;
        expect(morningTop, lessThan(afternoonTop));
        expect(afternoonTop, lessThan(eveningTop));
        expect(eveningTop, lessThan(anytimeTop));

        expect(find.text('Short walk'), findsOneWidget);
        expect(find.text('Drink water'), findsNothing);
        expect(find.text('Read a chapter'), findsNothing);
        expect(find.text('Stretch'), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey('home-habits-group-header-morning')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Drink water'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey('home-habits-group-header-anytime')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Stretch'), findsOneWidget);
      },
    );

    testWidgets(
      'moves ticked habits into a collapsed Done group and shows quiet count',
      (tester) async {
        await pumpHomeHabits(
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

        expect(find.text('2 of 5 done'), findsOneWidget);
        expect(find.text('Take vitamins'), findsOneWidget);
        expect(find.text('Drink water'), findsNothing);
        expect(find.text('Make bed'), findsNothing);
        expect(
          find.byKey(const ValueKey('home-habits-group-done')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey('home-habits-group-header-done')),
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
          await pumpHomeHabits(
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
              hasScrollLeftAction: true,
              hasScrollRightAction: true,
            ),
          );

          await tester.tap(
            find.byKey(const ValueKey('home-habits-group-header-done')),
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

    testWidgets(
      'tapping a habit ticks it, moves it to Done, and Undo unticks it',
      (tester) async {
        late int drinkId;
        await pumpHomeHabits(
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

        expect(find.text('0 of 2 done'), findsOneWidget);
        await tester.tap(find.byKey(ValueKey('habit-row-$drinkId')));
        await tester.pumpAndSettle();

        expect(find.text('1 of 2 done'), findsOneWidget);
        expect(find.text('Drink water'), findsNothing);
        expect(
          find.byKey(const ValueKey('home-habits-group-done')),
          findsOneWidget,
        );
        expect(find.text(HabitsCopy.tickedSnackbar), findsOneWidget);
        expect(find.text(HabitsCopy.undo), findsOneWidget);

        final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(snackBar.duration, const Duration(seconds: 4));

        await tester.tap(find.text(HabitsCopy.undo));
        await tester.pumpAndSettle();

        expect(find.text('0 of 2 done'), findsOneWidget);
        expect(find.text('Drink water'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('home-habits-group-done')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'swiping right ticks a habit with Undo snackbar; swiping left does nothing',
      (tester) async {
        late int drinkId;
        await pumpHomeHabits(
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
        expect(find.text('0 of 1 done'), findsOneWidget);
        expect(find.text('Drink water'), findsOneWidget);

        await tester.drag(row, const Offset(400, 0));
        await tester.pumpAndSettle();
        expect(find.text('1 of 1 done'), findsOneWidget);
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
                body: SingleChildScrollView(child: HomeHabitsSection()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 of 1 done'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey('home-habits-group-header-done')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('habit-row-$drinkId')));
        await tester.pumpAndSettle();

        expect(find.text('0 of 1 done'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('home-habits-group-done')),
          findsNothing,
        );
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
                body: SingleChildScrollView(child: HomeHabitsSection()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 of 2 done'), findsOneWidget);
        expect(find.text('Wednesday stretch'), findsOneWidget);

        now = DateTime(2026, 11, 19, 0, 1);
        await tester.pump(const Duration(minutes: 2));
        await tester.pumpAndSettle();

        expect(find.text('0 of 1 done'), findsOneWidget);
        expect(find.text('Wednesday stretch'), findsNothing);
        expect(find.textContaining('missed', findRichText: true), findsNothing);
        expect(find.textContaining('Missed', findRichText: true), findsNothing);
      },
    );

    testWidgets(
      'ticking and unticking on Home updates Habits tab count straight away',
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

        expect(find.byKey(const ValueKey('home-habits-card')), findsOneWidget);
        expect(find.text('0 of 2 done'), findsOneWidget);

        // Tick Drink water directly on Home.
        final homeRow = find.byKey(ValueKey('habit-row-$drinkId'));
        await tester.scrollUntilVisible(homeRow, 200);
        await tester.ensureVisible(homeRow);
        await tester.pumpAndSettle();
        await tester.tap(homeRow);
        await tester.pumpAndSettle();

        expect(find.text('1 of 2 done'), findsOneWidget);
        expect(find.text(HabitsCopy.tickedSnackbar), findsOneWidget);

        // Switch to Habits tab: tab count updated straight away.
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(OrbTab.habits.label),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('1 of 2'), findsOneWidget);

        // Return to Home, open Done, and untick directly on Home.
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(OrbTab.home.label),
          ),
        );
        await tester.pumpAndSettle();
        final homeDoneHeader = find.byKey(
          const ValueKey('home-habits-group-header-done'),
        );
        await tester.scrollUntilVisible(homeDoneHeader, 200);
        await tester.ensureVisible(homeDoneHeader);
        await tester.pumpAndSettle();
        await tester.tap(homeDoneHeader);
        await tester.pumpAndSettle();

        final doneRow = find.byKey(ValueKey('habit-row-$drinkId'));
        await tester.ensureVisible(doneRow);
        await tester.pumpAndSettle();
        await tester.tap(doneRow);
        await tester.pumpAndSettle();
        expect(find.text('0 of 2 done'), findsOneWidget);
      },
    );
  });
}
