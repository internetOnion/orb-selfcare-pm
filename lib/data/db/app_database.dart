import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'app_database.steps.dart';

part 'app_database.g.dart';

/// One row per day. The day key is the local date, so a second check-in on
/// the same day updates this row instead of adding one.
@DataClassName('CheckInRow')
class CheckIns extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// The local date as yyyy-MM-dd. Unique: one check-in per day.
  TextColumn get day => text().withLength(min: 10, max: 10).unique()();

  /// The mood level, 1 (Rough) to 5 (Great).
  // drift reads `level` here as the column, not a recursive call.
  // ignore: recursive_getters
  IntColumn get level => integer().check(level.isBetweenValues(1, 5))();

  /// The optional emotion, a `Mood` name such as "happy".
  TextColumn get emotion => text().nullable()();

  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// The "What's it about?" tags: Apple's State of Mind associations.
class Tags extends Table {
  /// Apple's association id, e.g. "selfCare" for
  /// `HKStateOfMind.Association.selfCare`.
  TextColumn get id => text()();
  TextColumn get label => text()();

  /// The order the chips are shown in. The primary tags come first.
  IntColumn get sortOrder => integer()();

  /// Shown before "More tags" is opened.
  BoolColumn get isPrimary => boolean()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Which tags a check-in has. Deleting either side removes the link.
class CheckInTags extends Table {
  IntColumn get checkInId =>
      integer().references(CheckIns, #id, onDelete: KeyAction.cascade)();
  TextColumn get tagId =>
      text().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column<Object>> get primaryKey => {checkInId, tagId};
}

/// A small daily action the user ticks off, PMG6-77.
///
/// Archiving hides a Habit but keeps its history, so a deleted Habit never
/// takes back what was earned with it.
@DataClassName('HabitRow')
class Habits extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1)();

  /// A `HabitTime` name: morning, afternoon, evening or anytime.
  TextColumn get timeOfDay => text().check(
    // drift reads `timeOfDay` here as the column, not a recursive call.
    // ignore: recursive_getters
    timeOfDay.isIn(const ['morning', 'afternoon', 'evening', 'anytime']),
  )();

  /// The ISO weekdays it is due on, Monday = 1 to Sunday = 7, as a sorted
  /// comma-separated list such as "1,3,5".
  ///
  /// Checked in the database too: one bad row would make every
  /// `watchToday` read fail.
  TextColumn get repeatDays => text().check(
    const CustomExpression<bool>(
      "repeat_days GLOB '[1-7]*' AND repeat_days NOT GLOB '*[^1-7,]*' "
      "AND repeat_days NOT GLOB '*,' AND repeat_days NOT GLOB '*,,*'",
    ),
  )();

  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  /// The order within a time of day. New Habits go last.
  IntColumn get sortOrder => integer()();
  DateTimeColumn get createdAt => dateTime()();

  /// A `Need` name, or null for no Need (#60). Habits made before schema 4
  /// have none.
  TextColumn get need => text().nullable().check(
    // drift reads `need` here as the column, not a recursive call.
    // ignore: recursive_getters
    need.isIn(const [
      'calmDown',
      'sleepBetter',
      'move',
      'bePresent',
      'connect',
      'grow',
    ]),
  )();

  /// A `HabitIcon` name, or null for a Habit made before schema 4 (#60).
  ///
  /// Not checked here, so the icon set can grow without a migration: an
  /// unknown id reads as `HabitIcon.fallback`.
  TextColumn get icon => text().nullable()();
}

/// One row per Habit per day it was ticked. Unticking deletes the row.
@DataClassName('HabitLogRow')
class HabitLog extends Table {
  IntColumn get habitId =>
      integer().references(Habits, #id, onDelete: KeyAction.cascade)();

  /// The local date as yyyy-MM-dd, the same key as `CheckIns.day`.
  TextColumn get day => text().withLength(min: 10, max: 10)();
  DateTimeColumn get tickedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {habitId, day};
}

/// One row per Energy-earning action (#33). The Energy total is always
/// the sum of [amount], never stored on its own.
///
/// An action earns at most once a day: [day], [source] and [sourceId]
/// together are unique, so saving twice can't earn twice.
@DataClassName('EnergyLedgerRow')
class EnergyLedger extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// The local date as yyyy-MM-dd, the same key as `CheckIns.day`.
  TextColumn get day => text().withLength(min: 10, max: 10)();

  /// An `EnergySource` name: checkIn, habit or exercise.
  TextColumn get source => text().check(
    // drift reads `source` here as the column, not a recursive call.
    // ignore: recursive_getters
    source.isIn(const ['checkIn', 'habit', 'exercise']),
  )();

  /// The id of what earned it: the Check-in, Habit or Exercise run.
  IntColumn get sourceId => integer()();

  // drift reads `amount` here as the column, not a recursive call.
  // ignore: recursive_getters
  IntColumn get amount => integer().check(amount.isBiggerThanValue(0))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {day, source, sourceId},
  ];
}

/// One row per Exercise run (#44): started when the User taps Start, and
/// marked finished when its steps end. A run closed early stays unfinished
/// and earns no Energy.
///
/// It never holds anything the User wrote in the Exercise.
@DataClassName('ExerciseRunRow')
class ExerciseRuns extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// The catalogue's stable `Exercise.id`, such as "one-minute-breathing".
  TextColumn get exerciseId => text().withLength(min: 1)();
  DateTimeColumn get startedAt => dateTime()();
  BoolColumn get finished => boolean().withDefault(const Constant(false))();

  /// The Mood Rating before, 1 (Rough) to 5 (Great), or null if skipped.
  IntColumn get moodBefore => integer().nullable().check(
    // drift reads `moodBefore` here as the column, not a recursive call.
    // ignore: recursive_getters
    moodBefore.isBetweenValues(1, 5),
  )();

  /// The Mood Rating after, 1 (Rough) to 5 (Great), or null if skipped.
  IntColumn get moodAfter => integer().nullable().check(
    // drift reads `moodAfter` here as the column, not a recursive call.
    // ignore: recursive_getters
    moodAfter.isBetweenValues(1, 5),
  )();
}

/// A tag seeded on first launch.
typedef SeedTag = ({String id, String label});

/// The 8 tags shown first, in this order.
const primaryTags = <SeedTag>[
  (id: 'work', label: 'Work'),
  (id: 'education', label: 'Education'),
  (id: 'family', label: 'Family'),
  (id: 'friends', label: 'Friends'),
  (id: 'health', label: 'Health'),
  (id: 'selfCare', label: 'Self Care'),
  (id: 'money', label: 'Money'),
  (id: 'partner', label: 'Partner'),
];

/// The other 10, shown under "More tags", alphabetically.
const moreTags = <SeedTag>[
  (id: 'community', label: 'Community'),
  (id: 'currentEvents', label: 'Current Events'),
  (id: 'dating', label: 'Dating'),
  (id: 'fitness', label: 'Fitness'),
  (id: 'hobbies', label: 'Hobbies'),
  (id: 'identity', label: 'Identity'),
  (id: 'spirituality', label: 'Spirituality'),
  (id: 'tasks', label: 'Tasks'),
  (id: 'travel', label: 'Travel'),
  (id: 'weather', label: 'Weather'),
];

/// The app's local SQLite database. Check-in history lives here so later
/// features (habits, the journey, the mood calendar) can query it.
///
/// UI code never uses this directly: it goes through `CheckInRepository`.
@DriftDatabase(
  tables: [
    CheckIns,
    Tags,
    CheckInTags,
    Habits,
    HabitLog,
    EnergyLedger,
    ExerciseRuns,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Opens `orb.sqlite` in the app's documents folder, or [executor] when
  /// given (drift's generated migration tests pass one).
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'orb',
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.js'),
              ),
            ),
      );

  /// For tests, e.g. `AppDatabase.forTesting(NativeDatabase.memory())`.
  AppDatabase.forTesting(super.executor);

  /// 1: check-ins and tags (PMG6-49). 2: habits and habit_log (PMG6-77).
  /// 3: energy_ledger (#33). 4: a Need and an icon on habits (#60).
  /// 5: exercise_runs (#44).
  ///
  /// After a bump, run `dart run drift_dev make-migrations` to save the
  /// schema in `drift_schemas/` and regenerate the migration tests.
  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _seedTags();
    },
    // Each step uses the schema as it was at that version, from
    // app_database.steps.dart, not today's tables.
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        await m.createTable(schema.habits);
        await m.createTable(schema.habitLog);
      },
      // Energy starts at 0: earlier Check-ins and Habit ticks earn nothing
      // after the fact.
      from2To3: (m, schema) async {
        await m.createTable(schema.energyLedger);
      },
      // Existing Habits keep no Need and no stored icon; they show
      // HabitIcon.fallback.
      from3To4: (m, schema) async {
        await m.addColumn(schema.habits, schema.habits.need);
        await m.addColumn(schema.habits, schema.habits.icon);
      },
      // No Exercise has run before this version, so the table starts empty.
      from4To5: (m, schema) async {
        await m.createTable(schema.exerciseRuns);
      },
    ),
    beforeOpen: (details) async {
      // SQLite leaves foreign keys off unless asked, and the cascade
      // deletes on check_in_tags need them.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _seedTags() async {
    var order = 0;
    await batch((b) {
      for (final (tags, primary) in [(primaryTags, true), (moreTags, false)]) {
        for (final tag in tags) {
          b.insert(
            this.tags,
            TagsCompanion.insert(
              id: tag.id,
              label: tag.label,
              sortOrder: order++,
              isPrimary: primary,
            ),
          );
        }
      }
    });
  }
}
