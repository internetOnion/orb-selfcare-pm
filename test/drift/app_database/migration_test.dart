// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart' hide isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:orb_pm/data/db/app_database.dart';
import 'package:orb_pm/data/energy/energy_repository.dart';
import 'package:orb_pm/data/exercise/exercise_run_repository.dart';
import 'package:orb_pm/data/habit/habit_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  // A v1 install's check-ins, tags and links must survive the upgrade to v2
  // unchanged (PMG6-138).
  test('migration from v1 to v2 does not corrupt data', () async {
    const created = 1795000000; // Unix seconds, as drift stores dates.
    final oldCheckInsData = <v1.CheckInsData>[
      const v1.CheckInsData(
        id: 1,
        day: '2026-11-18',
        level: 4,
        emotion: 'happy',
        note: 'Good walk',
        createdAt: created,
        updatedAt: created,
      ),
      const v1.CheckInsData(
        id: 2,
        day: '2026-11-19',
        level: 1,
        createdAt: created + 86400,
        updatedAt: created + 90000,
      ),
    ];
    final expectedNewCheckInsData = <v2.CheckInsData>[
      const v2.CheckInsData(
        id: 1,
        day: '2026-11-18',
        level: 4,
        emotion: 'happy',
        note: 'Good walk',
        createdAt: created,
        updatedAt: created,
      ),
      const v2.CheckInsData(
        id: 2,
        day: '2026-11-19',
        level: 1,
        createdAt: created + 86400,
        updatedAt: created + 90000,
      ),
    ];

    final oldTagsData = <v1.TagsData>[
      const v1.TagsData(id: 'work', label: 'Work', sortOrder: 0, isPrimary: 1),
      const v1.TagsData(
        id: 'travel',
        label: 'Travel',
        sortOrder: 16,
        isPrimary: 0,
      ),
    ];
    final expectedNewTagsData = <v2.TagsData>[
      const v2.TagsData(id: 'work', label: 'Work', sortOrder: 0, isPrimary: 1),
      const v2.TagsData(
        id: 'travel',
        label: 'Travel',
        sortOrder: 16,
        isPrimary: 0,
      ),
    ];

    final oldCheckInTagsData = <v1.CheckInTagsData>[
      const v1.CheckInTagsData(checkInId: 1, tagId: 'work'),
      const v1.CheckInTagsData(checkInId: 1, tagId: 'travel'),
    ];
    final expectedNewCheckInTagsData = <v2.CheckInTagsData>[
      const v2.CheckInTagsData(checkInId: 1, tagId: 'work'),
      const v2.CheckInTagsData(checkInId: 1, tagId: 'travel'),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.checkIns, oldCheckInsData);
        batch.insertAll(oldDb.tags, oldTagsData);
        batch.insertAll(oldDb.checkInTags, oldCheckInTagsData);
      },
      validateItems: (newDb) async {
        expect(
          expectedNewCheckInsData,
          await newDb.select(newDb.checkIns).get(),
        );
        expect(expectedNewTagsData, await newDb.select(newDb.tags).get());
        expect(
          expectedNewCheckInTagsData,
          await newDb.select(newDb.checkInTags).get(),
        );
      },
    );
  });

  // A v2 install's check-ins, Habits and ticks must survive the upgrade to
  // v3 unchanged, and its Energy starts at 0 (#33).
  test('migration from v2 to v3 does not corrupt data', () async {
    const created = 1795000000; // Unix seconds, as drift stores dates.

    await verifier.testWithDataIntegrity(
      oldVersion: 2,
      newVersion: 3,
      createOld: v2.DatabaseAtV2.new,
      createNew: v3.DatabaseAtV3.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.checkIns, [
          const v2.CheckInsData(
            id: 1,
            day: '2026-11-18',
            level: 4,
            emotion: 'happy',
            note: 'Good walk',
            createdAt: created,
            updatedAt: created,
          ),
        ]);
        batch.insertAll(oldDb.tags, [
          const v2.TagsData(
            id: 'work',
            label: 'Work',
            sortOrder: 0,
            isPrimary: 1,
          ),
        ]);
        batch.insertAll(oldDb.checkInTags, [
          const v2.CheckInTagsData(checkInId: 1, tagId: 'work'),
        ]);
        batch.insertAll(oldDb.habits, [
          const v2.HabitsData(
            id: 1,
            title: 'Drink water',
            timeOfDay: 'morning',
            repeatDays: '1,3,5',
            archived: 0,
            sortOrder: 0,
            createdAt: created,
          ),
          const v2.HabitsData(
            id: 2,
            title: 'Stretch',
            timeOfDay: 'evening',
            repeatDays: '1,2,3,4,5,6,7',
            archived: 1,
            sortOrder: 0,
            createdAt: created,
          ),
        ]);
        batch.insertAll(oldDb.habitLog, [
          const v2.HabitLogData(
            habitId: 1,
            day: '2026-11-18',
            tickedAt: created,
          ),
          const v2.HabitLogData(
            habitId: 2,
            day: '2026-11-18',
            tickedAt: created + 60,
          ),
        ]);
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.checkIns).get(), [
          const v3.CheckInsData(
            id: 1,
            day: '2026-11-18',
            level: 4,
            emotion: 'happy',
            note: 'Good walk',
            createdAt: created,
            updatedAt: created,
          ),
        ]);
        expect(await newDb.select(newDb.checkInTags).get(), [
          const v3.CheckInTagsData(checkInId: 1, tagId: 'work'),
        ]);
        expect(await newDb.select(newDb.habits).get(), [
          const v3.HabitsData(
            id: 1,
            title: 'Drink water',
            timeOfDay: 'morning',
            repeatDays: '1,3,5',
            archived: 0,
            sortOrder: 0,
            createdAt: created,
          ),
          const v3.HabitsData(
            id: 2,
            title: 'Stretch',
            timeOfDay: 'evening',
            repeatDays: '1,2,3,4,5,6,7',
            archived: 1,
            sortOrder: 0,
            createdAt: created,
          ),
        ]);
        expect(await newDb.select(newDb.habitLog).get(), [
          const v3.HabitLogData(
            habitId: 1,
            day: '2026-11-18',
            tickedAt: created,
          ),
          const v3.HabitLogData(
            habitId: 2,
            day: '2026-11-18',
            tickedAt: created + 60,
          ),
        ]);
        expect(await newDb.select(newDb.energyLedger).get(), isEmpty);
      },
    );
  });

  // A v1 install skips a version: its check-ins must still reach v3.
  test('migration from v1 to v3 keeps check-ins', () async {
    const created = 1795000000;

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 3,
      createOld: v1.DatabaseAtV1.new,
      createNew: v3.DatabaseAtV3.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.checkIns, [
          const v1.CheckInsData(
            id: 1,
            day: '2026-11-18',
            level: 2,
            createdAt: created,
            updatedAt: created,
          ),
        ]);
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.checkIns).get(), [
          const v3.CheckInsData(
            id: 1,
            day: '2026-11-18',
            level: 2,
            createdAt: created,
            updatedAt: created,
          ),
        ]);
        expect(await newDb.select(newDb.habits).get(), isEmpty);
        expect(await newDb.select(newDb.energyLedger).get(), isEmpty);
      },
    );
  });

  // A v3 install's Check-ins, Habits, ticks and Energy must survive the
  // upgrade to v4, and its Habits get no Need and no stored icon (#60).
  test('migration from v3 to v4 does not corrupt data', () async {
    const created = 1795000000; // Unix seconds, as drift stores dates.

    await verifier.testWithDataIntegrity(
      oldVersion: 3,
      newVersion: 4,
      createOld: v3.DatabaseAtV3.new,
      createNew: v4.DatabaseAtV4.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.checkIns, [
          const v3.CheckInsData(
            id: 1,
            day: '2026-11-18',
            level: 4,
            emotion: 'happy',
            note: 'Good walk',
            createdAt: created,
            updatedAt: created,
          ),
        ]);
        batch.insertAll(oldDb.tags, [
          const v3.TagsData(
            id: 'work',
            label: 'Work',
            sortOrder: 0,
            isPrimary: 1,
          ),
        ]);
        batch.insertAll(oldDb.checkInTags, [
          const v3.CheckInTagsData(checkInId: 1, tagId: 'work'),
        ]);
        batch.insertAll(oldDb.habits, [
          const v3.HabitsData(
            id: 1,
            title: 'Drink water',
            timeOfDay: 'morning',
            repeatDays: '1,3,5',
            archived: 0,
            sortOrder: 0,
            createdAt: created,
          ),
          const v3.HabitsData(
            id: 2,
            title: 'Stretch',
            timeOfDay: 'evening',
            repeatDays: '1,2,3,4,5,6,7',
            archived: 1,
            sortOrder: 0,
            createdAt: created,
          ),
        ]);
        batch.insertAll(oldDb.habitLog, [
          const v3.HabitLogData(
            habitId: 1,
            day: '2026-11-18',
            tickedAt: created,
          ),
        ]);
        batch.insertAll(oldDb.energyLedger, [
          const v3.EnergyLedgerData(
            id: 1,
            day: '2026-11-18',
            source: 'checkIn',
            sourceId: 1,
            amount: 10,
            createdAt: created,
          ),
          const v3.EnergyLedgerData(
            id: 2,
            day: '2026-11-18',
            source: 'habit',
            sourceId: 1,
            amount: 5,
            createdAt: created + 60,
          ),
        ]);
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.checkIns).get(), [
          const v4.CheckInsData(
            id: 1,
            day: '2026-11-18',
            level: 4,
            emotion: 'happy',
            note: 'Good walk',
            createdAt: created,
            updatedAt: created,
          ),
        ]);
        expect(await newDb.select(newDb.checkInTags).get(), [
          const v4.CheckInTagsData(checkInId: 1, tagId: 'work'),
        ]);
        expect(await newDb.select(newDb.habits).get(), [
          const v4.HabitsData(
            id: 1,
            title: 'Drink water',
            timeOfDay: 'morning',
            repeatDays: '1,3,5',
            archived: 0,
            sortOrder: 0,
            createdAt: created,
          ),
          const v4.HabitsData(
            id: 2,
            title: 'Stretch',
            timeOfDay: 'evening',
            repeatDays: '1,2,3,4,5,6,7',
            archived: 1,
            sortOrder: 0,
            createdAt: created,
          ),
        ]);
        expect(await newDb.select(newDb.habitLog).get(), [
          const v4.HabitLogData(
            habitId: 1,
            day: '2026-11-18',
            tickedAt: created,
          ),
        ]);
        expect(await newDb.select(newDb.energyLedger).get(), [
          const v4.EnergyLedgerData(
            id: 1,
            day: '2026-11-18',
            source: 'checkIn',
            sourceId: 1,
            amount: 10,
            createdAt: created,
          ),
          const v4.EnergyLedgerData(
            id: 2,
            day: '2026-11-18',
            source: 'habit',
            sourceId: 1,
            amount: 5,
            createdAt: created + 60,
          ),
        ]);
      },
    );
  });

  // A Habit made before #60 still loads in the app, with no Need and the
  // default icon.
  test('a Habit made at v3 loads with no Need and the default icon', () async {
    final schema = await verifier.schemaAt(3);
    final oldDb = v3.DatabaseAtV3(schema.newConnection());
    await oldDb
        .into(oldDb.habits)
        .insert(
          const v3.HabitsData(
            id: 1,
            title: 'Drink water',
            timeOfDay: 'morning',
            repeatDays: '1,2,3,4,5,6,7',
            archived: 0,
            sortOrder: 0,
            createdAt: 1795000000,
          ),
        );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 4);

    final habit = (await HabitRepository(db).listActive()).single;
    expect(habit.title, 'Drink water');
    expect(habit.need, isNull);
    expect(habit.icon, HabitIcon.fallback);
  });

  // A v4 install's Check-ins, Habits, ticks and Energy must survive the
  // upgrade to v5 unchanged, and it starts with no Exercise runs (#44).
  test('migration from v4 to v5 does not corrupt data', () async {
    const created = 1795000000; // Unix seconds, as drift stores dates.

    await verifier.testWithDataIntegrity(
      oldVersion: 4,
      newVersion: 5,
      createOld: v4.DatabaseAtV4.new,
      createNew: v5.DatabaseAtV5.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.checkIns, [
          const v4.CheckInsData(
            id: 1,
            day: '2026-11-18',
            level: 4,
            emotion: 'happy',
            note: 'Good walk',
            createdAt: created,
            updatedAt: created,
          ),
        ]);
        batch.insertAll(oldDb.tags, [
          const v4.TagsData(
            id: 'work',
            label: 'Work',
            sortOrder: 0,
            isPrimary: 1,
          ),
        ]);
        batch.insertAll(oldDb.checkInTags, [
          const v4.CheckInTagsData(checkInId: 1, tagId: 'work'),
        ]);
        batch.insertAll(oldDb.habits, [
          const v4.HabitsData(
            id: 1,
            title: 'Drink water',
            timeOfDay: 'morning',
            repeatDays: '1,3,5',
            archived: 0,
            sortOrder: 0,
            createdAt: created,
            need: 'calmDown',
            icon: 'water',
          ),
          const v4.HabitsData(
            id: 2,
            title: 'Stretch',
            timeOfDay: 'evening',
            repeatDays: '1,2,3,4,5,6,7',
            archived: 1,
            sortOrder: 0,
            createdAt: created,
          ),
        ]);
        batch.insertAll(oldDb.habitLog, [
          const v4.HabitLogData(
            habitId: 1,
            day: '2026-11-18',
            tickedAt: created,
          ),
        ]);
        batch.insertAll(oldDb.energyLedger, [
          const v4.EnergyLedgerData(
            id: 1,
            day: '2026-11-18',
            source: 'checkIn',
            sourceId: 1,
            amount: 10,
            createdAt: created,
          ),
          const v4.EnergyLedgerData(
            id: 2,
            day: '2026-11-18',
            source: 'habit',
            sourceId: 1,
            amount: 5,
            createdAt: created + 60,
          ),
        ]);
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.checkIns).get(), [
          const v5.CheckInsData(
            id: 1,
            day: '2026-11-18',
            level: 4,
            emotion: 'happy',
            note: 'Good walk',
            createdAt: created,
            updatedAt: created,
          ),
        ]);
        expect(await newDb.select(newDb.checkInTags).get(), [
          const v5.CheckInTagsData(checkInId: 1, tagId: 'work'),
        ]);
        expect(await newDb.select(newDb.habits).get(), [
          const v5.HabitsData(
            id: 1,
            title: 'Drink water',
            timeOfDay: 'morning',
            repeatDays: '1,3,5',
            archived: 0,
            sortOrder: 0,
            createdAt: created,
            need: 'calmDown',
            icon: 'water',
          ),
          const v5.HabitsData(
            id: 2,
            title: 'Stretch',
            timeOfDay: 'evening',
            repeatDays: '1,2,3,4,5,6,7',
            archived: 1,
            sortOrder: 0,
            createdAt: created,
          ),
        ]);
        expect(await newDb.select(newDb.habitLog).get(), [
          const v5.HabitLogData(
            habitId: 1,
            day: '2026-11-18',
            tickedAt: created,
          ),
        ]);
        expect(await newDb.select(newDb.energyLedger).get(), [
          const v5.EnergyLedgerData(
            id: 1,
            day: '2026-11-18',
            source: 'checkIn',
            sourceId: 1,
            amount: 10,
            createdAt: created,
          ),
          const v5.EnergyLedgerData(
            id: 2,
            day: '2026-11-18',
            source: 'habit',
            sourceId: 1,
            amount: 5,
            createdAt: created + 60,
          ),
        ]);
        expect(await newDb.select(newDb.exerciseRuns).get(), isEmpty);
      },
    );
  });

  // A v1 install skips every version since: its Check-ins, tags and links
  // must survive the whole chain to v5 (#44).
  test('migration from v1 to v5 keeps Check-ins and tags', () async {
    const created = 1795000000; // Unix seconds, as drift stores dates.

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 5,
      createOld: v1.DatabaseAtV1.new,
      createNew: v5.DatabaseAtV5.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.checkIns, [
          const v1.CheckInsData(
            id: 1,
            day: '2026-11-18',
            level: 4,
            emotion: 'happy',
            note: 'Good walk',
            createdAt: created,
            updatedAt: created,
          ),
          const v1.CheckInsData(
            id: 2,
            day: '2026-11-19',
            level: 1,
            createdAt: created + 86400,
            updatedAt: created + 90000,
          ),
        ]);
        batch.insertAll(oldDb.tags, [
          const v1.TagsData(
            id: 'work',
            label: 'Work',
            sortOrder: 0,
            isPrimary: 1,
          ),
          const v1.TagsData(
            id: 'travel',
            label: 'Travel',
            sortOrder: 16,
            isPrimary: 0,
          ),
        ]);
        batch.insertAll(oldDb.checkInTags, [
          const v1.CheckInTagsData(checkInId: 1, tagId: 'work'),
          const v1.CheckInTagsData(checkInId: 1, tagId: 'travel'),
        ]);
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.checkIns).get(), [
          const v5.CheckInsData(
            id: 1,
            day: '2026-11-18',
            level: 4,
            emotion: 'happy',
            note: 'Good walk',
            createdAt: created,
            updatedAt: created,
          ),
          const v5.CheckInsData(
            id: 2,
            day: '2026-11-19',
            level: 1,
            createdAt: created + 86400,
            updatedAt: created + 90000,
          ),
        ]);
        expect(await newDb.select(newDb.tags).get(), [
          const v5.TagsData(
            id: 'work',
            label: 'Work',
            sortOrder: 0,
            isPrimary: 1,
          ),
          const v5.TagsData(
            id: 'travel',
            label: 'Travel',
            sortOrder: 16,
            isPrimary: 0,
          ),
        ]);
        expect(await newDb.select(newDb.checkInTags).get(), [
          const v5.CheckInTagsData(checkInId: 1, tagId: 'work'),
          const v5.CheckInTagsData(checkInId: 1, tagId: 'travel'),
        ]);
        expect(await newDb.select(newDb.habits).get(), isEmpty);
        expect(await newDb.select(newDb.energyLedger).get(), isEmpty);
        expect(await newDb.select(newDb.exerciseRuns).get(), isEmpty);
      },
    );
  });

  // After the upgrade, a finished run earns on top of the old Energy.
  test('a v4 install can save Exercise runs after the upgrade', () async {
    final schema = await verifier.schemaAt(4);
    final oldDb = v4.DatabaseAtV4(schema.newConnection());
    await oldDb
        .into(oldDb.energyLedger)
        .insert(
          const v4.EnergyLedgerData(
            id: 1,
            day: '2026-11-18',
            source: 'checkIn',
            sourceId: 1,
            amount: 10,
            createdAt: 1795000000,
          ),
        );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 5);

    final runs = ExerciseRunRepository(db, now: () => DateTime(2026, 12, 2, 9));
    await runs.finish(await runs.start('one-minute-breathing'));

    expect(await EnergyRepository(db).watchTotal().first, 20);
    expect((await runs.watchAll().first).single.finished, isTrue);
  });
}
