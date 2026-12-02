import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../check_in/check_in_repository.dart'
    show appDatabaseProvider, clockProvider, dayKey;
import '../db/app_database.dart';
import '../energy/energy_repository.dart';
import 'habit.dart';

export 'habit.dart';

/// Reads and writes Habits and today's ticks.
///
/// Screens use this (through its providers), never drift directly.
///
/// A day is either ticked or not: there is no skipped or moved state.
///
/// A tick earns Habit Energy, up to the daily cap the [EnergyRepository]
/// keeps; unticking the same day takes it back. Nothing else here ever
/// takes Energy back.
class HabitRepository {
  HabitRepository(
    this._db, {
    DateTime Function()? now,
    EnergyRepository? energy,
  }) : _now = now ?? DateTime.now,
       _energy = energy ?? EnergyRepository(_db);

  final AppDatabase _db;
  final DateTime Function() _now;
  final EnergyRepository _energy;

  /// Adds a Habit at the end of its time of day and returns its id.
  ///
  /// [title] is trimmed and must not be blank. [repeatDays] are ISO
  /// weekdays, 1 to 7, and must not be empty. [need] is optional.
  Future<int> add({
    required String title,
    required HabitTime time,
    required Set<int> repeatDays,
    Need? need,
    HabitIcon icon = HabitIcon.fallback,
  }) async {
    final cleanTitle = _checkTitle(title);
    final days = _encodeDays(repeatDays);
    return _db.transaction(() async {
      return _db
          .into(_db.habits)
          .insert(
            HabitsCompanion.insert(
              title: cleanTitle,
              timeOfDay: time.name,
              repeatDays: days,
              sortOrder: await _nextSortOrder(time),
              createdAt: _now(),
              need: Value(need?.name),
              icon: Value(icon.name),
            ),
          );
    });
  }

  /// Changes the given fields of Habit [id]. With no fields given, nothing
  /// changes.
  ///
  /// [need] sets a Need; [clearNeed] takes it away, leaving the Habit with
  /// none. Giving both is an error.
  ///
  /// Moving it to another [time] puts it last there. Ticks already made are
  /// kept, even today's when the new [repeatDays] leave out today: earned
  /// Energy is never taken back, the same as [archive].
  Future<void> edit(
    int id, {
    String? title,
    HabitTime? time,
    Set<int>? repeatDays,
    Need? need,
    bool clearNeed = false,
    HabitIcon? icon,
  }) async {
    if (need != null && clearNeed) {
      throw ArgumentError('Give need or clearNeed, not both');
    }
    // drift skips an update with no values and reports 0 rows, which
    // _update would read as a missing Habit.
    if (title == null &&
        time == null &&
        repeatDays == null &&
        need == null &&
        !clearNeed &&
        icon == null) {
      return;
    }
    final cleanTitle = title == null ? null : _checkTitle(title);
    final days = repeatDays == null ? null : _encodeDays(repeatDays);
    await _db.transaction(() async {
      // A Habit keeps its sortOrder only within its own time of day, so a
      // move needs a new one or it could tie with a Habit already there.
      var sortOrder = const Value<int>.absent();
      if (time != null) {
        final row = await (_db.select(
          _db.habits,
        )..where((h) => h.id.equals(id))).getSingleOrNull();
        if (row != null && row.timeOfDay != time.name) {
          sortOrder = Value(await _nextSortOrder(time));
        }
      }
      await _update(
        id,
        HabitsCompanion(
          title: Value.absentIfNull(cleanTitle),
          timeOfDay: time == null ? const Value.absent() : Value(time.name),
          repeatDays: Value.absentIfNull(days),
          sortOrder: sortOrder,
          need: clearNeed ? const Value(null) : Value.absentIfNull(need?.name),
          icon: Value.absentIfNull(icon?.name),
        ),
      );
    });
  }

  /// One past the highest sortOrder in [time], archived Habits included.
  Future<int> _nextSortOrder(HabitTime time) async {
    final last = _db.habits.sortOrder.max();
    final maxOrder =
        await (_db.selectOnly(_db.habits)
              ..addColumns([last])
              ..where(_db.habits.timeOfDay.equals(time.name)))
            .map((r) => r.read(last))
            .getSingle();
    return (maxOrder ?? -1) + 1;
  }

  /// Deletes Habit [id] for the user. Its row and ticks stay in the
  /// database, so history and earned Energy are kept.
  Future<void> archive(int id) =>
      _update(id, const HabitsCompanion(archived: Value(true)));

  /// Every Habit that isn't archived, by time of day, then [Habit.sortOrder].
  Future<List<Habit>> listActive() async {
    final rows = await (_db.select(
      _db.habits,
    )..where((h) => h.archived.not())).get();
    return _sorted(rows.map(_toHabit));
  }

  /// Watches every Habit that isn't archived, by time of day, then
  /// [Habit.sortOrder]. Updates on every add, edit and archive.
  Stream<List<Habit>> watchActive() {
    return (_db.select(_db.habits)..where((h) => h.archived.not()))
        .watch()
        .map((rows) => _sorted(rows.map(_toHabit)));
  }

  /// The active (non-archived) Habit with [id], or null if missing or
  /// archived.
  Future<Habit?> getById(int id) async {
    final row = await (_db.select(
      _db.habits,
    )..where((h) => h.id.equals(id) & h.archived.not())).getSingleOrNull();
    return row == null ? null : _toHabit(row);
  }

  /// Ticks Habit [id] for today and returns today's key (yyyy-MM-dd), for
  /// an Undo to pass to [untick]. Ticking twice keeps the first tick.
  ///
  /// A new tick also adds Habit Energy, in the same transaction, while
  /// today's Habit ticks are under the daily cap. A tick past the cap is
  /// saved but earns nothing until an earlier paid tick is taken back.
  ///
  /// Throws a [StateError] if the Habit is archived, missing or not due
  /// today.
  Future<String> tick(int id) {
    final now = _now();
    // One transaction, so the Habit can't be archived or edited between
    // the check and the write.
    return _db.transaction(() async {
      final row = await (_db.select(
        _db.habits,
      )..where((h) => h.id.equals(id))).getSingleOrNull();
      if (row == null || row.archived) {
        throw StateError('Habit $id is missing or archived');
      }
      if (!_toHabit(row).isDueOn(now)) {
        throw StateError('Habit $id is not due today');
      }
      final day = dayKey(now);
      final ticked = await (_db.select(
        _db.habitLog,
      )..where((l) => l.habitId.equals(id) & l.day.equals(day))).get();
      if (ticked.isNotEmpty) return day;
      await _db
          .into(_db.habitLog)
          .insert(
            HabitLogCompanion.insert(habitId: id, day: day, tickedAt: now),
          );
      await _energy.add(EnergySource.habit, id, at: now);
      return day;
    });
  }

  /// Removes Habit [id]'s tick on [day] (yyyy-MM-dd, today if null), if it
  /// has one, and the Energy that tick earned, in the same transaction.
  /// That Energy goes to the day's earliest unpaid tick, if any.
  ///
  /// An Undo passes the day [tick] returned, so it still acts on its own
  /// tick after midnight.
  Future<void> untick(int id, {String? day}) {
    final tickDay = day ?? dayKey(_now());
    return _db.transaction(() async {
      await (_db.delete(
        _db.habitLog,
      )..where((l) => l.habitId.equals(id) & l.day.equals(tickDay))).go();
      final rest = await (_db.select(
        _db.habitLog,
      )..where((l) => l.day.equals(tickDay))).get();
      await _energy.removeHabitTick(
        id,
        day: tickDay,
        ticksOfDay: [
          for (final r in rest) (habitId: r.habitId, tickedAt: r.tickedAt),
        ],
      );
    });
  }

  /// Today's due Habits, each with its ticked flag, by time of day, then
  /// [Habit.sortOrder]. Updates on every add, edit, archive, tick and untick.
  ///
  /// The stream stays on the day it started on; `todayHabitsProvider`
  /// restarts it at midnight.
  Stream<List<TodayHabit>> watchToday() {
    final now = _now();
    final today = dayKey(now);
    final query = _db.select(_db.habits).join([
      leftOuterJoin(
        _db.habitLog,
        _db.habitLog.habitId.equalsExp(_db.habits.id) &
            _db.habitLog.day.equals(today),
      ),
    ])..where(_db.habits.archived.not());

    return query.watch().map((rows) {
      final ticked = {
        for (final r in rows)
          if (r.readTableOrNull(_db.habitLog) != null)
            r.readTable(_db.habits).id,
      };
      final due = _sorted(rows.map((r) => _toHabit(r.readTable(_db.habits))))
          .where((h) => h.isDueOn(now));
      return [
        for (final h in due) TodayHabit(h, ticked: ticked.contains(h.id)),
      ];
    });
  }

  Future<void> _update(int id, HabitsCompanion changes) async {
    final count = await (_db.update(
      _db.habits,
    )..where((h) => h.id.equals(id))).write(changes);
    if (count == 0) throw StateError('No Habit with id $id');
  }

  static String _checkTitle(String title) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(title, 'title', 'must not be blank');
    }
    return trimmed;
  }

  static String _encodeDays(Set<int> days) {
    if (days.isEmpty || days.any((d) => d < 1 || d > 7)) {
      throw ArgumentError.value(
        days,
        'repeatDays',
        'must be 1 to 7, not empty',
      );
    }
    return (days.toList()..sort()).join(',');
  }

  static Habit _toHabit(HabitRow row) => Habit(
    id: row.id,
    title: row.title,
    time: HabitTime.values.byName(row.timeOfDay),
    repeatDays: {for (final d in row.repeatDays.split(',')) int.parse(d)},
    sortOrder: row.sortOrder,
    createdAt: row.createdAt,
    need: row.need == null ? null : Need.values.byName(row.need!),
    icon: HabitIcon.fromId(row.icon),
  );

  static List<Habit> _sorted(Iterable<Habit> habits) =>
      habits.toList()..sort((a, b) {
        final byTime = a.time.index.compareTo(b.time.index);
        return byTime != 0 ? byTime : a.sortOrder.compareTo(b.sortOrder);
      });
}

final habitRepositoryProvider = Provider<HabitRepository>(
  (ref) => HabitRepository(
    ref.watch(appDatabaseProvider),
    now: ref.watch(clockProvider),
    energy: ref.watch(energyRepositoryProvider),
  ),
);

/// All active (non-archived) Habits across all repeat days. Updates live.
final activeHabitsProvider = StreamProvider<List<Habit>>(
  (ref) => ref.watch(habitRepositoryProvider).watchActive(),
);

/// Today's due Habits with their ticked flags. Updates live.
///
/// Rebuilds itself for the new day at the next local midnight and when the
/// app comes back to the foreground, like `todayCheckInProvider`.
final todayHabitsProvider = StreamProvider<List<TodayHabit>>((ref) {
  final now = ref.watch(clockProvider)();
  final midnight = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(midnight.difference(now), ref.invalidateSelf);
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(() {
    timer.cancel();
    lifecycle.dispose();
  });
  return ref.watch(habitRepositoryProvider).watchToday();
});

/// How many of today's due Habits are ticked, out of how many are due.
typedef HabitProgress = ({int done, int total});

extension HabitProgressX on HabitProgress {
  /// Whether at least one Habit is due today and every one is ticked.
  bool get allDone => total > 0 && done == total;
}

/// Today's "2 of 5", for Home and the Habits tab. Follows
/// [todayHabitsProvider], so it updates on every tick, untick and edit, and
/// moves to the new day with it. Reads 0 of 0 while loading.
final todayHabitProgressProvider = Provider<HabitProgress>((ref) {
  final habits = ref.watch(todayHabitsProvider).value ?? const <TodayHabit>[];
  return (done: habits.where((h) => h.ticked).length, total: habits.length);
});
