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

  test('schema version is 4', () {
    expect(db.schemaVersion, 4);
  });

  test('an Energy row needs a known source and a positive amount', () async {
    EnergyLedgerCompanion row({String source = 'checkIn', int amount = 10}) =>
        EnergyLedgerCompanion.insert(
          day: '2026-11-18',
          source: source,
          sourceId: 1,
          amount: amount,
          createdAt: DateTime(2026, 11, 18, 9),
        );

    for (final bad in [row(source: 'coins'), row(amount: 0), row(amount: -5)]) {
      expect(
        db.into(db.energyLedger).insert(bad),
        throwsA(isA<SqliteException>()),
      );
    }
  });

  // Upgrades from earlier versions are tested in
  // test/drift/app_database/migration_test.dart, against the saved schemas.

  HabitsCompanion habit({String timeOfDay = 'morning', String days = '1'}) =>
      HabitsCompanion.insert(
        title: 'Walk',
        timeOfDay: timeOfDay,
        repeatDays: days,
        sortOrder: 0,
        createdAt: DateTime(2026, 11, 18),
      );

  test('a habit time of day outside the four values fails', () async {
    expect(
      db.into(db.habits).insert(habit(timeOfDay: 'night')),
      throwsA(isA<SqliteException>()),
    );
  });

  test('habit repeat days must be weekdays 1 to 7', () async {
    for (final bad in ['', '0', '8', '1,', ',1', '1,,3', '1;3', 'mon']) {
      expect(
        db.into(db.habits).insert(habit(days: bad)),
        throwsA(isA<SqliteException>()),
        reason: bad,
      );
    }
    for (final good in ['1', '3', '1,3,5', '1,2,3,4,5,6,7']) {
      await db.into(db.habits).insert(habit(days: good));
    }
    expect(await db.select(db.habits).get(), hasLength(4));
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
