import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
      expect(
        currentHabitTime(DateTime(2026, 11, 18, 8, 30)),
        HabitTime.morning,
      );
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

  Future<ProviderContainer> pumpHabitsScreen(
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
        child: MaterialApp(theme: AppTheme.light(), home: const HabitsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  group('HabitsScreen', () {
    testWidgets('shows heading, count, 48dp Add button, and today\'s habits', (
      tester,
    ) async {
      var addTapped = false;
      final container = ProviderContainer(
        overrides: [
          overrideDatabase(),
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 18, 9)),
        ],
      );
      addTearDown(container.dispose);
      await container
          .read(habitRepositoryProvider)
          .add(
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
      expect(find.text('Morning'), findsOneWidget);
      expect(find.text('Drink water'), findsOneWidget);

      final addButton = find.byKey(const ValueKey('habits-add-button'));
      expect(addButton, findsOneWidget);
      final size = tester.getSize(addButton);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));

      await tester.tap(addButton);
      expect(addTapped, isTrue);
    });
  });

  group('HabitsScreen list (PMG6-78, PMG6-81)', () {
    testWidgets(
      'groups due habits by time of day, opens current part of day, collapses others until tapped',
      (tester) async {
        await pumpHabitsScreen(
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

        expect(find.text('0 of 4'), findsOneWidget);
        expect(find.text('Thursday gym'), findsNothing);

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

        expect(find.text('Short walk'), findsOneWidget);
        expect(find.text('Drink water'), findsNothing);
        expect(find.text('Read a chapter'), findsNothing);
        expect(find.text('Stretch'), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey('habits-group-header-morning')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Drink water'), findsOneWidget);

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
        await pumpHabitsScreen(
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

        expect(find.text('2 of 5'), findsOneWidget);
        expect(find.text('Take vitamins'), findsOneWidget);
        expect(find.text('Drink water'), findsNothing);
        expect(find.text('Make bed'), findsNothing);
        expect(find.byKey(const ValueKey('habits-group-done')), findsOneWidget);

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
          await pumpHabitsScreen(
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
          expect(tester.getSize(untickedRow).height, greaterThanOrEqualTo(48));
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

    testWidgets(
      'tapping a habit ticks it, moves it to Done, and Undo unticks it',
      (tester) async {
        late int drinkId;
        await pumpHabitsScreen(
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
        await pumpHabitsScreen(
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

    testWidgets('tapping a habit in Done unticks it for today only', (
      tester,
    ) async {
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
            home: const HabitsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 of 1'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('habits-group-header-done')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('habit-row-$drinkId')));
      await tester.pumpAndSettle();

      expect(find.text('0 of 1'), findsOneWidget);
      expect(find.byKey(const ValueKey('habits-group-done')), findsNothing);
      expect(find.text('Drink water'), findsOneWidget);

      final logs = await db.select(db.habitLog).get();
      expect(logs, hasLength(1));
      expect(logs.single.day, '2026-11-17');
    });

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
              home: const HabitsScreen(),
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
      'the Habits tab shows the list, ticks update its count straight away, and Home has no habit list',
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

        // Home leaves the habit list to the Habits tab.
        expect(find.byKey(const ValueKey('habits-list')), findsNothing);
        expect(find.text('Drink water'), findsNothing);

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(OrbTab.habits.label),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(HabitsScreen), findsOneWidget);
        expect(find.text('0 of 2'), findsOneWidget);

        await tester.tap(find.byKey(ValueKey('habit-row-$drinkId')));
        await tester.pumpAndSettle();
        expect(find.text('1 of 2'), findsOneWidget);
        expect(find.text(HabitsCopy.tickedSnackbar), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey('habits-group-header-done')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('habit-row-$drinkId')));
        await tester.pumpAndSettle();
        expect(find.text('0 of 2'), findsOneWidget);
      },
    );
  });

  group('HabitsScreen kind messages (PMG6-82)', () {
    final wednesday9am = DateTime(2026, 11, 18, 9);

    testWidgets('with no Habits: a kind Start small line and an Add button', (
      tester,
    ) async {
      var addTapped = false;
      final container = ProviderContainer(
        overrides: [
          overrideDatabase(),
          clockProvider.overrideWithValue(() => wednesday9am),
        ],
      );
      addTearDown(container.dispose);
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

      expect(find.text(HabitsCopy.startSmall), findsOneWidget);
      expect(find.text(HabitsCopy.nothingDue), findsNothing);
      final add = find.byKey(const ValueKey('habits-empty-add-button'));
      expect(tester.getSize(add).height, greaterThanOrEqualTo(48));
      await tester.tap(add);
      expect(addTapped, isTrue);
    });

    testWidgets('with Habits but none due today: "Nothing due today"', (
      tester,
    ) async {
      await pumpHabitsScreen(
        tester,
        now: wednesday9am,
        seed: (repo) => repo.add(
          title: 'Thursday walk',
          time: HabitTime.morning,
          repeatDays: {4},
        ),
      );

      expect(find.text(HabitsCopy.nothingDue), findsOneWidget);
      expect(find.text(HabitsCopy.startSmall), findsNothing);
      expect(find.byKey(const ValueKey('habits-list')), findsNothing);
    });

    testWidgets(
      'when every due Habit is ticked: "All done for today" above Done, no pig',
      (tester) async {
        await pumpHabitsScreen(
          tester,
          now: wednesday9am,
          seed: (repo) async {
            final id = await repo.add(
              title: 'Drink water',
              time: HabitTime.morning,
              repeatDays: allDays,
            );
            await repo.tick(id);
          },
        );

        final allDone = find.byKey(const ValueKey('habits-all-done'));
        final done = find.byKey(const ValueKey('habits-group-done'));
        expect(find.text(HabitsCopy.allDoneToday), findsOneWidget);
        expect(
          tester.getTopLeft(allDone).dy,
          lessThan(tester.getTopLeft(done).dy),
        );
        expect(find.byType(SvgPicture), findsNothing);
      },
    );

    testWidgets('"All done for today" is hidden while a Habit is left', (
      tester,
    ) async {
      await pumpHabitsScreen(
        tester,
        now: wednesday9am,
        seed: (repo) async {
          final id = await repo.add(
            title: 'Drink water',
            time: HabitTime.morning,
            repeatDays: allDays,
          );
          await repo.add(
            title: 'Stretch',
            time: HabitTime.morning,
            repeatDays: allDays,
          );
          await repo.tick(id);
        },
      );

      expect(find.text(HabitsCopy.allDoneToday), findsNothing);
    });
  });

  group('Home Habits card (PMG6-84)', () {
    testWidgets('shows Habits left today and opens the Habits tab on tap', (
      tester,
    ) async {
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
      for (final title in ['Drink water', 'Stretch', 'Journal']) {
        await repo.add(
          title: title,
          time: HabitTime.morning,
          repeatDays: allDays,
        );
      }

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
      // Into the middle of the screen, below the Journey card.
      final card = find.byKey(const ValueKey('home-habits-left-card'));
      await tester.scrollUntilVisible(card, 200);
      await Scrollable.ensureVisible(tester.element(card), alignment: 0.5);
      await tester.pumpAndSettle();

      expect(find.text('3 Habits left today'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('home-habits-left-card')));
      await tester.pumpAndSettle();
      expect(find.byType(HabitsScreen), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        OrbTab.habits.path,
      );
    });

    testWidgets('is not on Home when the user has no Habits', (tester) async {
      SharedPreferences.setMockInitialValues({
        'profile.userName': 'Dara',
        'profile.pigName': 'Mochi',
        'profile.trait': 'gentle',
        'profile.onboardingDone': true,
      });
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(1179, 2556);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            routerProvider.overrideWithValue(createRouter()),
            overrideDatabase(),
          ],
          child: const OrbApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('home-habits-left-card')), findsNothing);
    });
  });
}
