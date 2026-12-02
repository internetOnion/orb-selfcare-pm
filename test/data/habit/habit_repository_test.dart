import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/db/app_database.dart';
import 'package:orb_pm/data/habit/habit_repository.dart';

void main() {
  late AppDatabase db;
  late DateTime now;
  late HabitRepository repo;

  // 2026-11-18 is a Wednesday.
  const wednesday = DateTime.wednesday;
  const thursday = DateTime.thursday;
  const everyDay = {1, 2, 3, 4, 5, 6, 7};

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    now = DateTime(2026, 11, 18, 9, 30);
    repo = HabitRepository(db, now: () => now);
  });
  tearDown(() => db.close());

  Future<int> addHabit(
    String title, {
    HabitTime time = HabitTime.morning,
    Set<int> days = everyDay,
  }) => repo.add(title: title, time: time, repeatDays: days);

  Future<List<TodayHabit>> today() => repo.watchToday().first;

  Future<List<String>> todayTitles() async => [
    for (final t in await today()) t.habit.title,
  ];

  group('add, edit, archive, list', () {
    test('add stores a trimmed Habit and listActive returns it', () async {
      final id = await addHabit(
        '  Drink water ',
        time: HabitTime.evening,
        days: {5, 1, 3},
      );

      final habit = (await repo.listActive()).single;
      expect(habit.id, id);
      expect(habit.title, 'Drink water');
      expect(habit.time, HabitTime.evening);
      expect(habit.repeatDays, {1, 3, 5});
      expect(habit.createdAt, now);
      expect((await db.select(db.habits).getSingle()).repeatDays, '1,3,5');
    });

    test('a blank title or bad repeat days are refused', () async {
      await expectLater(addHabit('   '), throwsArgumentError);
      await expectLater(addHabit('Walk', days: {}), throwsArgumentError);
      await expectLater(addHabit('Walk', days: {0, 3}), throwsArgumentError);
      await expectLater(addHabit('Walk', days: {8}), throwsArgumentError);
      expect(await repo.listActive(), isEmpty);
    });

    test(
      'the list is by time of day, then the order they were added',
      () async {
        await addHabit('Stretch', time: HabitTime.anytime);
        await addHabit('Read', time: HabitTime.evening);
        await addHabit('Water', time: HabitTime.morning);
        await addHabit('Walk', time: HabitTime.afternoon);
        await addHabit('Sun', time: HabitTime.morning);

        expect((await repo.listActive()).map((h) => h.title), [
          'Water',
          'Sun',
          'Walk',
          'Read',
          'Stretch',
        ]);
      },
    );

    test('a new Habit goes last within its own time of day', () async {
      await addHabit('Read', time: HabitTime.evening);
      await addHabit('Journal', time: HabitTime.evening);
      await addHabit('Water', time: HabitTime.morning);

      final orders = {
        for (final h in await repo.listActive()) h.title: h.sortOrder,
      };
      expect(orders, {'Water': 0, 'Read': 0, 'Journal': 1});
    });

    test('edit changes only the given fields', () async {
      final id = await addHabit('Walk', days: {wednesday});

      await repo.edit(id, title: ' Long walk ', repeatDays: {1, 2});

      final habit = (await repo.listActive()).single;
      expect(habit.title, 'Long walk');
      expect(habit.time, HabitTime.morning);
      expect(habit.repeatDays, {1, 2});
    });

    test('edit with no fields changes nothing and does not throw', () async {
      final id = await addHabit('Walk');
      final before = await db.select(db.habits).getSingle();

      await repo.edit(id);

      expect(await db.select(db.habits).getSingle(), before);
    });

    test('moving a Habit to another time of day puts it last there', () async {
      await addHabit('Water', time: HabitTime.morning);
      await addHabit('Sun', time: HabitTime.morning);
      final read = await addHabit('Read', time: HabitTime.evening);

      await repo.edit(read, time: HabitTime.morning);

      final orders = {
        for (final h in await repo.listActive()) h.title: h.sortOrder,
      };
      expect(orders, {'Water': 0, 'Sun': 1, 'Read': 2});
    });

    test('editing only the title keeps the sortOrder', () async {
      await addHabit('Water');
      final sun = await addHabit('Sun');

      await repo.edit(sun, title: 'Sunlight', time: HabitTime.morning);

      expect((await repo.listActive()).last.sortOrder, 1);
    });

    test("editing days so today isn't due keeps today's tick", () async {
      final id = await addHabit('Walk', days: {wednesday});
      await repo.tick(id);

      await repo.edit(id, repeatDays: {thursday});

      expect(await today(), isEmpty);
      expect((await db.select(db.habitLog).getSingle()).day, '2026-11-18');
    });

    test('edit refuses a blank title or bad repeat days', () async {
      final id = await addHabit('Walk');

      await expectLater(repo.edit(id, title: ' '), throwsArgumentError);
      await expectLater(repo.edit(id, repeatDays: {}), throwsArgumentError);
      expect((await repo.listActive()).single.title, 'Walk');
    });

    test('edit or archive of a missing Habit throws', () async {
      await expectLater(repo.edit(99, title: 'X'), throwsStateError);
      await expectLater(repo.archive(99), throwsStateError);
    });

    test('archive hides the Habit but keeps its row and ticks', () async {
      final id = await addHabit('Walk');
      await repo.tick(id);

      await repo.archive(id);

      expect(await repo.listActive(), isEmpty);
      expect(await today(), isEmpty);
      expect(await db.select(db.habits).get(), hasLength(1));
      expect(await db.select(db.habitLog).get(), hasLength(1));
    });

    test(
      'getById returns active Habits and null for missing or archived',
      () async {
        final id = await addHabit('Water', days: {thursday});

        final found = await repo.getById(id);
        expect(found?.id, id);
        expect(found?.title, 'Water');
        expect(found?.repeatDays, {thursday});
        expect(await repo.getById(999), isNull);

        await repo.archive(id);
        expect(await repo.getById(id), isNull);
      },
    );

    test(
      'watchActive emits all non-archived Habits regardless of due day',
      () async {
        final emitted = <List<String>>[];
        final sub = repo.watchActive().listen(
          (list) => emitted.add([for (final h in list) h.title]),
        );
        addTearDown(sub.cancel);

        await pumpEventQueue();
        final wedId = await addHabit('Wed walk', days: {wednesday});
        await pumpEventQueue();
        await addHabit('Thu gym', days: {thursday});
        await pumpEventQueue();
        await repo.archive(wedId);
        await pumpEventQueue();

        expect(emitted, [
          <String>[],
          ['Wed walk'],
          ['Wed walk', 'Thu gym'],
          ['Thu gym'],
        ]);
      },
    );
  });

  group('tick and untick', () {
    test('tick marks the Habit as ticked today', () async {
      final id = await addHabit('Walk');

      await repo.tick(id);

      expect((await today()).single.ticked, isTrue);
      final log = await db.select(db.habitLog).getSingle();
      expect(log.day, '2026-11-18');
      expect(log.tickedAt, now);
    });

    test('ticking twice keeps one row and the first time', () async {
      final id = await addHabit('Walk');
      await repo.tick(id);
      final first = now;
      now = now.add(const Duration(hours: 2));

      await repo.tick(id);

      final log = await db.select(db.habitLog).getSingle();
      expect(log.tickedAt, first);
    });

    test("untick removes only today's tick", () async {
      final id = await addHabit('Walk');
      now = DateTime(2026, 11, 17, 20);
      await repo.tick(id);
      now = DateTime(2026, 11, 18, 9);
      await repo.tick(id);

      await repo.untick(id);

      expect((await today()).single.ticked, isFalse);
      expect((await db.select(db.habitLog).getSingle()).day, '2026-11-17');
    });

    test('untick with no tick does nothing', () async {
      final id = await addHabit('Walk');

      await repo.untick(id);

      expect((await today()).single.ticked, isFalse);
    });

    test('ticking on a not-due day is refused', () async {
      final id = await addHabit('Walk', days: {thursday});

      await expectLater(repo.tick(id), throwsStateError);
      expect(await db.select(db.habitLog).get(), isEmpty);
    });

    test('ticking an archived or missing Habit is refused', () async {
      final id = await addHabit('Walk');
      await repo.archive(id);

      await expectLater(repo.tick(id), throwsStateError);
      await expectLater(repo.tick(99), throwsStateError);
      expect(await db.select(db.habitLog).get(), isEmpty);
    });
  });

  group('watchToday', () {
    test('lists only due, non-archived Habits, in display order', () async {
      await addHabit('Read', time: HabitTime.evening, days: {wednesday});
      await addHabit('Gym', days: {thursday});
      await addHabit('Stretch', time: HabitTime.anytime);
      await addHabit('Water');
      await addHabit('Sun');
      await repo.archive(await addHabit('Old'));

      expect(await todayTitles(), ['Water', 'Sun', 'Read', 'Stretch']);
    });

    test('emits again after add, edit, tick, untick and archive', () async {
      final emitted = <List<String>>[];
      final sub = repo.watchToday().listen(
        (list) =>
            emitted.add([for (final t in list) '${t.habit.title}:${t.ticked}']),
      );
      addTearDown(sub.cancel);

      // Each step waits for the stream to re-run its query.
      await pumpEventQueue();
      final id = await addHabit('Walk');
      await pumpEventQueue();
      await repo.edit(id, title: 'Run');
      await pumpEventQueue();
      await repo.tick(id);
      await pumpEventQueue();
      await repo.untick(id);
      await pumpEventQueue();
      await repo.archive(id);
      await pumpEventQueue();

      expect(emitted, [
        <String>[],
        ['Walk:false'],
        ['Run:false'],
        ['Run:true'],
        ['Run:false'],
        <String>[],
      ]);
    });

    test("after midnight yesterday's ticks don't show as ticked", () async {
      final id = await addHabit('Walk');
      now = DateTime(2026, 11, 18, 23, 59);
      await repo.tick(id);
      expect((await today()).single.ticked, isTrue);

      now = DateTime(2026, 11, 19, 0, 1);

      expect((await today()).single.ticked, isFalse);
    });

    test('after midnight the due list follows the new weekday', () async {
      await addHabit('Wed only', days: {wednesday});
      await addHabit('Thu only', days: {thursday});
      expect(await todayTitles(), ['Wed only']);

      now = DateTime(2026, 11, 19, 0, 1);

      expect(await todayTitles(), ['Thu only']);
    });
  });
}
