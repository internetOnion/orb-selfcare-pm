import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/db/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  CheckInsCompanion checkIn(String day, {int level = 3}) {
    final now = DateTime(2026, 11, 18, 9);
    return CheckInsCompanion.insert(
      day: day,
      level: level,
      createdAt: now,
      updatedAt: now,
    );
  }

  test('schema version is 2', () {
    expect(db.schemaVersion, 2);
  });

  test('upgrading from 1 adds habit tables and keeps check-ins', () async {
    final dir = await Directory.systemTemp.createTemp('orb_migration');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/orb.sqlite');

    // Build a version 1 file: today's schema minus the habit tables.
    final v1 = AppDatabase.forTesting(NativeDatabase(file));
    await v1.into(v1.checkIns).insert(checkIn('2026-11-18', level: 4));
    await v1.customStatement('DROP TABLE habit_log');
    await v1.customStatement('DROP TABLE habits');
    await v1.customStatement('PRAGMA user_version = 1');
    await v1.close();

    final v2 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v2.close);

    final checkIns = await v2.select(v2.checkIns).get();
    expect(checkIns.single.day, '2026-11-18');
    expect(checkIns.single.level, 4);
    expect(await v2.select(v2.tags).get(), hasLength(18));
    final habitId = await v2
        .into(v2.habits)
        .insert(
          HabitsCompanion.insert(
            title: 'Walk',
            timeOfDay: 'morning',
            repeatDays: '1,2,3,4,5,6,7',
            sortOrder: 0,
            createdAt: DateTime(2026, 11, 18),
          ),
        );
    await v2
        .into(v2.habitLog)
        .insert(
          HabitLogCompanion.insert(
            habitId: habitId,
            day: '2026-11-18',
            tickedAt: DateTime(2026, 11, 18, 9),
          ),
        );
    expect(await v2.select(v2.habitLog).get(), hasLength(1));
  });

  test('a habit time of day outside the four values fails', () async {
    expect(
      db
          .into(db.habits)
          .insert(
            HabitsCompanion.insert(
              title: 'Walk',
              timeOfDay: 'night',
              repeatDays: '1',
              sortOrder: 0,
              createdAt: DateTime(2026, 11, 18),
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test("seeds Apple's 18 State of Mind tags", () async {
    final tags = await db.select(db.tags).get();

    expect(tags.map((t) => t.label).toSet(), {
      'Community',
      'Current Events',
      'Dating',
      'Education',
      'Family',
      'Fitness',
      'Friends',
      'Health',
      'Hobbies',
      'Identity',
      'Money',
      'Partner',
      'Self Care',
      'Spirituality',
      'Tasks',
      'Travel',
      'Weather',
      'Work',
    });
  });

  test('exactly 8 tags are primary, first and in order', () async {
    final tags = await (db.select(
      db.tags,
    )..orderBy([(t) => OrderingTerm(expression: t.sortOrder)])).get();

    expect(tags.where((t) => t.isPrimary).map((t) => t.label), [
      'Work',
      'Education',
      'Family',
      'Friends',
      'Health',
      'Self Care',
      'Money',
      'Partner',
    ]);
    expect(tags.take(8).every((t) => t.isPrimary), isTrue);
    expect(tags.map((t) => t.sortOrder), List.generate(18, (i) => i));
  });

  test('a second check-in for the same day fails', () async {
    await db.into(db.checkIns).insert(checkIn('2026-11-18'));

    expect(
      db.into(db.checkIns).insert(checkIn('2026-11-18', level: 5)),
      throwsA(isA<SqliteException>()),
    );
    await db.into(db.checkIns).insert(checkIn('2026-11-19'));
    expect(await db.select(db.checkIns).get(), hasLength(2));
  });

  test('a level outside 1 to 5 fails', () async {
    expect(
      db.into(db.checkIns).insert(checkIn('2026-11-18', level: 6)),
      throwsA(isA<SqliteException>()),
    );
  });

  test('deleting a check-in removes its tag links', () async {
    final id = await db.into(db.checkIns).insert(checkIn('2026-11-18'));
    await db
        .into(db.checkInTags)
        .insert(CheckInTagsCompanion.insert(checkInId: id, tagId: 'work'));

    await (db.delete(db.checkIns)..where((c) => c.id.equals(id))).go();

    expect(await db.select(db.checkInTags).get(), isEmpty);
    expect(await db.select(db.tags).get(), hasLength(18));
  });
}
