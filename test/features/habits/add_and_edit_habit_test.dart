import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:orb_pm/app/orb_app.dart';
import 'package:orb_pm/app/router.dart';
import 'package:orb_pm/app/shell/orb_tab.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart'
    show clockProvider;
import 'package:orb_pm/data/db/app_database.dart';
import 'package:orb_pm/data/habit/habit_repository.dart';
import 'package:orb_pm/features/habits/habit_repeat.dart';
import 'package:orb_pm/features/habits/habit_routes.dart';
import 'package:orb_pm/features/habits/habit_row_actions.dart';
import 'package:orb_pm/shared/copy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_database.dart';

/// Repository wrapper that lets tests pause writes or simulate load errors.
class _FakeHabitRepository extends HabitRepository {
  _FakeHabitRepository(
    super.db, {
    super.now,
    this.addGate,
    this.getByIdError,
    this.failGetByIdOnce = false,
  });

  final Completer<void>? addGate;
  final Object? getByIdError;
  final bool failGetByIdOnce;
  int _getByIdCalls = 0;

  @override
  Future<int> add({
    required String title,
    required HabitTime time,
    required Set<int> repeatDays,
    Need? need,
    HabitIcon icon = HabitIcon.fallback,
  }) async {
    if (addGate != null) await addGate!.future;
    return super.add(
      title: title,
      time: time,
      repeatDays: repeatDays,
      need: need,
      icon: icon,
    );
  }

  @override
  Future<Habit?> getById(int id) async {
    _getByIdCalls++;
    if (getByIdError != null && (!failGetByIdOnce || _getByIdCalls == 1)) {
      throw getByIdError!;
    }
    return super.getById(id);
  }
}

void main() {
  // 2026-11-18 is a Wednesday.
  final wednesday = DateTime(2026, 11, 18, 9, 30);

  late AppDatabase db;
  late GoRouter router;
  late HabitRepository repo;

  Future<void> pumpApp(
    WidgetTester tester, {
    DateTime? now,
    Future<void> Function(HabitRepository repo)? seed,
    HabitRepository Function(AppDatabase db, DateTime Function() clock)?
    createRepo,
  }) async {
    SharedPreferences.setMockInitialValues({
      'profile.userName': 'Dara',
      'profile.pigName': 'Mochi',
      'profile.trait': 'gentle',
      'profile.onboardingDone': true,
    });
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1179, 2556);
    addTearDown(tester.view.reset);

    final clockNow = now ?? wednesday;
    db = memoryDatabase();
    repo =
        createRepo?.call(db, () => clockNow) ??
        HabitRepository(db, now: () => clockNow);
    if (seed != null) await seed(repo);
    router = createRouter();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          routerProvider.overrideWithValue(router),
          overrideDatabase(db),
          clockProvider.overrideWithValue(() => clockNow),
          if (createRepo != null)
            habitRepositoryProvider.overrideWithValue(repo),
        ],
        child: const OrbApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  String location() =>
      router.routerDelegate.currentConfiguration.last.matchedLocation;

  /// Reads the first emission of `repo.watchToday()` outside FakeAsync so
  /// drift's query stream timer completes immediately.
  Future<List<TodayHabit>> readToday(WidgetTester tester) async =>
      (await tester.runAsync(() => repo.watchToday().first))!;

  /// On the Need picker, opens Calm down and taps its "Take 3 slow breaths
  /// before class" suggestion (weekdays, morning).
  Future<void> pickSlowBreaths(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('add-habit-need-calmDown')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('habit-suggestion-slow-breaths-before-class')),
    );
    await tester.pumpAndSettle();
  }

  group('#61 Add a Habit by Need', () {
    testWidgets('Add opens the six Needs and Create my own, no bottom bar', (
      tester,
    ) async {
      await pumpApp(tester);

      router.push(HabitRoutes.add);
      await tester.pumpAndSettle();

      expect(location(), HabitRoutes.add);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text(HabitSetupCopy.needPickerTitle), findsOneWidget);
      for (final need in Need.values) {
        expect(
          find.byKey(ValueKey('add-habit-need-${need.name}')),
          findsOneWidget,
        );
      }
      expect(find.byKey(const ValueKey('habit-create-own')), findsOneWidget);
    });

    testWidgets(
      'picking a suggestion pre-fills setup, saves, and returns to caller',
      (tester) async {
        await pumpApp(tester);
        router.push(HabitRoutes.add);
        await tester.pumpAndSettle();

        await pickSlowBreaths(tester);

        expect(location(), HabitRoutes.setup);
        final field = tester.widget<TextField>(
          find.byKey(const ValueKey('habit-name-field')),
        );
        expect(field.controller?.text, 'Take 3 slow breaths before class');
        expect(find.text(HabitSetupCopy.addButton), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('habit-submit')));
        await tester.pumpAndSettle();

        // Setup, suggestions and the Need picker all popped back.
        expect(location(), '/home');
        final active = await repo.listActive();
        expect(active, hasLength(1));
        expect(active.single.title, 'Take 3 slow breaths before class');
        expect(active.single.time, HabitTime.morning);
        expect(active.single.repeatDays, weekdayOnlyDays);
        expect(active.single.need, Need.calmDown);
        expect(active.single.icon, HabitIcon.breath);

        final dueToday = await readToday(tester);
        expect(dueToday.map((t) => t.habit.title), [
          'Take 3 slow breaths before class',
        ]);
      },
    );

    testWidgets(
      'Create my own refuses an empty name and saves a custom Habit',
      (tester) async {
        await pumpApp(tester);
        router.push(HabitRoutes.add);
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('habit-create-own')),
          200,
        );
        await tester.tap(find.byKey(const ValueKey('habit-create-own')));
        await tester.pumpAndSettle();

        // Blank name is rejected inline without saving.
        await tester.tap(find.byKey(const ValueKey('habit-submit')));
        await tester.pumpAndSettle();
        expect(find.text(HabitSetupCopy.nameEmptyError), findsOneWidget);
        expect(await repo.listActive(), isEmpty);

        // Entering a real name clears the error and saves.
        await tester.enterText(
          find.byKey(const ValueKey('habit-name-field')),
          'Read 5 pages',
        );
        await tester.tap(find.byKey(const ValueKey('habit-time-evening')));
        await tester.pumpAndSettle();
        expect(find.text(HabitSetupCopy.nameEmptyError), findsNothing);

        await tester.tap(find.byKey(const ValueKey('habit-submit')));
        await tester.pumpAndSettle();

        expect(location(), '/home');
        final saved = (await repo.listActive()).single;
        expect(saved.title, 'Read 5 pages');
        expect(saved.time, HabitTime.evening);
        expect(saved.repeatDays, everyDayWeekdays);
        expect(saved.need, isNull);
      },
    );

    testWidgets(
      'over 8 active Habits shows a gentle note and never blocks adding',
      (tester) async {
        await pumpApp(
          tester,
          seed: (r) async {
            for (var i = 1; i <= 8; i++) {
              await r.add(
                title: 'Habit $i',
                time: HabitTime.anytime,
                repeatDays: everyDayWeekdays,
              );
            }
          },
        );

        router.push(HabitRoutes.add);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('add-habit-over-limit-note')),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('habit-create-own')),
          200,
        );
        await tester.tap(find.byKey(const ValueKey('habit-create-own')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('habit-over-limit-note')),
          findsOneWidget,
        );

        // User can still save a 9th Habit without being blocked.
        await tester.enterText(
          find.byKey(const ValueKey('habit-name-field')),
          'Habit 9',
        );
        await tester.tap(find.byKey(const ValueKey('habit-submit')));
        await tester.pumpAndSettle();

        expect(await repo.listActive(), hasLength(9));
      },
    );
  });

  group('PMG6-80 Edit or delete a Habit', () {
    testWidgets('opens pre-filled by id and saves edits', (tester) async {
      late int id;
      await pumpApp(
        tester,
        seed: (r) async {
          id = await r.add(
            title: 'Walk',
            time: HabitTime.morning,
            repeatDays: weekdayOnlyDays,
          );
        },
      );

      router.push(HabitRoutes.edit(id));
      await tester.pumpAndSettle();

      expect(find.text(HabitSetupCopy.setupEditTitle), findsOneWidget);
      final field = tester.widget<TextField>(
        find.byKey(const ValueKey('habit-name-field')),
      );
      expect(field.controller?.text, 'Walk');

      await tester.enterText(
        find.byKey(const ValueKey('habit-name-field')),
        'Evening walk',
      );
      await tester.tap(find.byKey(const ValueKey('habit-time-evening')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('habit-submit')));
      await tester.pumpAndSettle();

      expect(location(), '/home');
      final updated = (await repo.listActive()).single;
      expect(updated.title, 'Evening walk');
      expect(updated.time, HabitTime.evening);
      expect(updated.repeatDays, weekdayOnlyDays);
    });

    testWidgets(
      'leaving with unsaved changes asks Discard changes? on back arrow and system back',
      (tester) async {
        late Habit existing;
        await pumpApp(
          tester,
          seed: (r) async {
            final id = await r.add(
              title: 'Walk',
              time: HabitTime.morning,
              repeatDays: everyDayWeekdays,
            );
            existing = (await r.getById(id))!;
          },
        );

        router.push(HabitRoutes.edit(existing.id), extra: existing);
        await tester.pumpAndSettle();

        // Leaving with no changes pops directly without a dialog.
        await tester.tap(find.byKey(const ValueKey('habit-setup-back')));
        await tester.pumpAndSettle();
        expect(find.text(HabitSetupCopy.discardTitle), findsNothing);
        expect(location(), '/home');

        // Reopen and modify the title.
        router.push(HabitRoutes.edit(existing.id), extra: existing);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('habit-name-field')),
          'Edited walk',
        );
        await tester.pumpAndSettle();

        // AppBar back shows "Discard changes?". Keeping editing stays on screen.
        await tester.tap(find.byKey(const ValueKey('habit-setup-back')));
        await tester.pumpAndSettle();
        expect(find.text(HabitSetupCopy.discardTitle), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('habit-discard-keep')));
        await tester.pumpAndSettle();
        expect(location(), HabitRoutes.edit(existing.id));

        // Android system back also asks "Discard changes?".
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text(HabitSetupCopy.discardTitle), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('habit-discard-confirm')));
        await tester.pumpAndSettle();
        expect(location(), '/home');
        expect((await repo.listActive()).single.title, 'Walk');
      },
    );

    testWidgets(
      'Delete asks first, then archives the Habit while keeping past ticks',
      (tester) async {
        late Habit existing;
        await pumpApp(
          tester,
          seed: (r) async {
            final id = await r.add(
              title: 'Stretch',
              time: HabitTime.morning,
              repeatDays: everyDayWeekdays,
            );
            await r.tick(id);
            existing = (await r.getById(id))!;
          },
        );

        router.push(HabitRoutes.edit(existing.id), extra: existing);
        await tester.pumpAndSettle();

        // Tapping Delete asks first; Cancel leaves the Habit active.
        await tester.tap(find.byKey(const ValueKey('habit-delete')));
        await tester.pumpAndSettle();
        expect(find.text(HabitSetupCopy.deleteTitle), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('habit-delete-cancel')));
        await tester.pumpAndSettle();
        expect(await repo.listActive(), hasLength(1));

        // Confirming archives it so it disappears from active/today lists,
        // while keeping its tick row in habit_log.
        await tester.tap(find.byKey(const ValueKey('habit-delete')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('habit-delete-confirm')));
        await tester.pumpAndSettle();

        expect(location(), '/home');
        expect(await repo.listActive(), isEmpty);
        expect(await readToday(tester), isEmpty);
        expect(await db.select(db.habitLog).get(), hasLength(1));
      },
    );

    testWidgets('showHabitRowMenu offers Edit and Delete actions', (
      tester,
    ) async {
      var editTapped = false;
      var deleteTapped = false;
      final habit = Habit(
        id: 1,
        title: 'Drink water',
        time: HabitTime.morning,
        repeatDays: everyDayWeekdays,
        sortOrder: 0,
        createdAt: wednesday,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showHabitRowMenu(
                  context,
                  habit: habit,
                  onEdit: () => editTapped = true,
                  onDelete: () => deleteTapped = true,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('habit-menu-edit')));
      await tester.pumpAndSettle();
      expect(editTapped, isTrue);

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('habit-menu-delete')));
      await tester.pumpAndSettle();
      expect(deleteTapped, isTrue);
    });
  });

  group('PMG6-83 Custom weekday repeat', () {
    testWidgets(
      'custom repeat requires at least one weekday and controls due days',
      (tester) async {
        // Today is Wednesday (weekday 3).
        await pumpApp(tester, now: wednesday);
        router.push(HabitRoutes.setup);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('habit-name-field')),
          'Thursday swim',
        );

        // Switch to Choose days, unselect everything except Thursday (4).
        await tester.tap(find.byKey(const ValueKey('repeat-preset-custom')));
        await tester.pumpAndSettle();

        for (final day in [1, 2, 3, 5, 6, 7]) {
          await tester.tap(find.byKey(ValueKey('weekday-$day')));
          await tester.pump();
        }
        await tester.pumpAndSettle();

        // Trying to unselect the last remaining day keeps it and shows a note.
        await tester.tap(find.byKey(const ValueKey('weekday-4')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('habit-min-day-note')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('habit-submit')));
        await tester.pumpAndSettle();

        final active = await repo.listActive();
        expect(active.single.repeatDays, {DateTime.thursday});
        // Not due on Wednesday, so watchToday is empty.
        expect(await readToday(tester), isEmpty);
      },
    );

    testWidgets(
      'changing repeat days takes effect from today and keeps past ticks',
      (tester) async {
        // Tick on Tuesday, then edit on Wednesday to be Thursday-only.
        final tuesday = DateTime(2026, 11, 17, 19, 0);
        late Habit existing;

        await pumpApp(
          tester,
          now: wednesday,
          seed: (r) async {
            final tuesdayRepo = HabitRepository(db, now: () => tuesday);
            final id = await tuesdayRepo.add(
              title: 'Journal',
              time: HabitTime.evening,
              repeatDays: everyDayWeekdays,
            );
            await tuesdayRepo.tick(id);
            existing = (await r.getById(id))!;
          },
        );

        // Before editing, it is due on Wednesday.
        expect((await readToday(tester)).map((t) => t.habit.title), [
          'Journal',
        ]);

        router.push(HabitRoutes.edit(existing.id), extra: existing);
        await tester.pumpAndSettle();

        // Change to Thursday-only.
        await tester.tap(find.byKey(const ValueKey('repeat-preset-custom')));
        await tester.pumpAndSettle();
        for (final day in [1, 2, 3, 5, 6, 7]) {
          await tester.tap(find.byKey(ValueKey('weekday-$day')));
          await tester.pump();
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('habit-repeat-past-ticks-note')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('habit-submit')));
        await tester.pumpAndSettle();

        // No longer due today (Wednesday), but Tuesday's tick is untouched.
        expect(await readToday(tester), isEmpty);
        final logs = await db.select(db.habitLog).get();
        expect(logs, hasLength(1));
        expect(logs.single.day, '2026-11-17');
      },
    );
  });

  group('PR review edge cases', () {
    testWidgets(
      'pressing Back while a save is running does not pop two screens',
      (tester) async {
        final gate = Completer<void>();
        await pumpApp(
          tester,
          createRepo: (database, clock) =>
              _FakeHabitRepository(database, now: clock, addGate: gate),
        );

        router.push(HabitRoutes.add);
        await tester.pumpAndSettle();
        await pickSlowBreaths(tester);

        // Start saving (paused on gate).
        await tester.tap(find.byKey(const ValueKey('habit-submit')));
        await tester.pump();

        // AppBar back and Android system back are both blocked while saving.
        await tester.tap(find.byKey(const ValueKey('habit-setup-back')));
        await tester.pump();
        expect(location(), HabitRoutes.setup);

        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(location(), HabitRoutes.setup);

        // Once the write finishes, the flow pops cleanly back to /home.
        gate.complete();
        await tester.pumpAndSettle();
        expect(location(), '/home');
        expect(await repo.listActive(), hasLength(1));
      },
    );

    testWidgets(
      'invalid edit route /habits/abc/edit shows not-found instead of add mode',
      (tester) async {
        await pumpApp(tester);

        router.push('/habits/abc/edit');
        await tester.pumpAndSettle();

        expect(find.text(HabitSetupCopy.setupEditTitle), findsOneWidget);
        expect(find.text(HabitSetupCopy.habitNotFound), findsOneWidget);
        expect(find.byKey(const ValueKey('habit-name-field')), findsNothing);
        expect(find.byKey(const ValueKey('habit-submit')), findsNothing);
      },
    );

    testWidgets(
      'database error while loading reports the error, shows loadFailed, and Retry recovers',
      (tester) async {
        final reported = <FlutterErrorDetails>[];
        final previousOnError = FlutterError.onError;
        FlutterError.onError = reported.add;
        addTearDown(() => FlutterError.onError = previousOnError);

        late int id;
        await pumpApp(
          tester,
          seed: (r) async {
            id = await r.add(
              title: 'Morning stretch',
              time: HabitTime.morning,
              repeatDays: everyDayWeekdays,
            );
          },
          createRepo: (database, clock) => _FakeHabitRepository(
            database,
            now: clock,
            getByIdError: StateError('db read failed'),
            failGetByIdOnce: true,
          ),
        );

        router.push(HabitRoutes.edit(id));
        await tester.pumpAndSettle();

        expect(find.text(HabitSetupCopy.loadFailed), findsOneWidget);
        expect(find.text(HabitSetupCopy.habitNotFound), findsNothing);
        expect(find.byKey(const ValueKey('habit-load-retry')), findsOneWidget);
        expect(reported, hasLength(1));
        expect(reported.single.exception, isA<StateError>());

        // Tapping Retry reloads the Habit successfully.
        await tester.tap(find.byKey(const ValueKey('habit-load-retry')));
        await tester.pumpAndSettle();

        expect(find.text(HabitSetupCopy.loadFailed), findsNothing);
        final field = tester.widget<TextField>(
          find.byKey(const ValueKey('habit-name-field')),
        );
        expect(field.controller?.text, 'Morning stretch');
      },
    );

    testWidgets(
      'over-limit note stays visible on Add screen during setup slide-in',
      (tester) async {
        await pumpApp(
          tester,
          seed: (r) async {
            for (var i = 1; i <= 8; i++) {
              await r.add(
                title: 'Habit $i',
                time: HabitTime.anytime,
                repeatDays: everyDayWeekdays,
              );
            }
          },
        );

        router.push(HabitRoutes.add);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('add-habit-over-limit-note')),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('habit-create-own')),
          200,
        );
        await tester.tap(find.byKey(const ValueKey('habit-create-own')));
        // Mid-transition frame: Add screen is still animating out and keeps its note.
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          find.byKey(
            const ValueKey('add-habit-over-limit-note'),
            skipOffstage: false,
          ),
          findsOneWidget,
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'saving the 8th Habit does not flash the over-limit note while closing',
      (tester) async {
        await pumpApp(
          tester,
          seed: (r) async {
            for (var i = 1; i <= 7; i++) {
              await r.add(
                title: 'Habit $i',
                time: HabitTime.anytime,
                repeatDays: everyDayWeekdays,
              );
            }
          },
        );

        router.push(HabitRoutes.add);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('add-habit-over-limit-note')),
          findsNothing,
        );

        await pickSlowBreaths(tester);
        expect(
          find.byKey(const ValueKey('habit-over-limit-note')),
          findsNothing,
        );

        await tester.tap(find.byKey(const ValueKey('habit-submit')));
        // Step through frames during save & pop animations.
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          expect(
            find.byKey(const ValueKey('habit-over-limit-note')),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey('add-habit-over-limit-note')),
            findsNothing,
          );
        }
        await tester.pumpAndSettle();
        expect(location(), '/home');
        expect(await repo.listActive(), hasLength(8));
      },
    );
  });

  group('Habits tab entry points', () {
    testWidgets(
      'tapping Add on the Habits tab opens the Need picker and returns with the new Habit shown',
      (tester) async {
        await pumpApp(tester, now: wednesday);
        router.go(OrbTab.habits.path);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('habits-add-button')));
        await tester.pumpAndSettle();

        expect(location(), HabitRoutes.add);

        await pickSlowBreaths(tester);
        expect(location(), HabitRoutes.setup);

        await tester.tap(find.byKey(const ValueKey('habit-submit')));
        await tester.pumpAndSettle();

        expect(location(), OrbTab.habits.path);
        expect(find.text(HabitSuggestionCopy.slowBreaths), findsOneWidget);
      },
    );

    testWidgets(
      'the row menu button on the Habits tab opens Edit and Delete; long-press is a shortcut',
      (tester) async {
        late int id;
        await pumpApp(
          tester,
          now: wednesday,
          seed: (r) async {
            id = await r.add(
              title: 'Drink water',
              time: HabitTime.morning,
              repeatDays: everyDayWeekdays,
            );
          },
        );

        router.go(OrbTab.habits.path);
        await tester.pumpAndSettle();
        final row = find.byKey(ValueKey('habit-row-$id'));

        // Menu button → Edit Habit → pre-filled setup → save updates the row.
        expect(row, findsOneWidget);
        final menuButton = find.byKey(ValueKey('habit-menu-button-$id'));
        expect(
          find.byTooltip(HabitsCopy.rowMenu('Drink water')),
          findsOneWidget,
        );
        await tester.tap(menuButton);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('habit-menu-edit')));
        await tester.pumpAndSettle();

        expect(location(), HabitRoutes.edit(id));
        await tester.enterText(
          find.byKey(const ValueKey('habit-name-field')),
          'Drink warm water',
        );
        await tester.tap(find.byKey(const ValueKey('habit-submit')));
        await tester.pumpAndSettle();

        expect(location(), OrbTab.habits.path);
        expect(find.text('Drink warm water'), findsOneWidget);

        // Long-press → Delete Habit → confirm archives and removes the row.
        await tester.longPress(find.byKey(ValueKey('habit-row-$id')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('habit-menu-delete')));
        await tester.pumpAndSettle();
        expect(find.text(HabitSetupCopy.deleteTitle), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('habit-delete-confirm')));
        await tester.pumpAndSettle();

        expect(find.byKey(ValueKey('habit-row-$id')), findsNothing);
        expect(await repo.listActive(), isEmpty);
      },
    );
  });
}
