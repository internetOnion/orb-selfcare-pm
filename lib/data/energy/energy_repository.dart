import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../check_in/check_in_repository.dart' show appDatabaseProvider, dayKey;
import '../db/app_database.dart';
import 'journey_config.dart';

export 'journey_config.dart';

/// What earned a row of Energy. The names are stored in the database.
enum EnergySource { checkIn, habit, exercise }

/// The Energy ledger: one row per Energy-earning action, and the total.
///
/// The total is always the sum of the rows, so taking back an action is
/// removing its row. Energy is never spent here and nothing can buy it
/// (ADR 0001).
///
/// Other repositories call [add] and [remove] inside their own transaction,
/// so an action and its Energy are saved together or not at all.
class EnergyRepository {
  EnergyRepository(this._db, {this.config = journeyConfig});

  /// The Energy each source earns.
  final JourneyConfig config;

  final AppDatabase _db;

  /// Adds the Energy [source] earns for [sourceId] on the day of [at], and
  /// returns how much it added.
  ///
  /// [sourceId] is the id of the action that earned it: the Check-in's id,
  /// the Habit's id, or for [EnergySource.exercise] the Exercise *run* id
  /// (not the Exercise id), so two runs on one day both earn.
  ///
  /// The amount comes from the config. An action earns once a day: adding
  /// the same [source] and [sourceId] again that day adds nothing and
  /// returns 0. A source the config sets to 0 adds nothing and returns 0.
  ///
  /// Habit ticks have a daily cap: once [JourneyConfig.habitTicksCountedPerDay]
  /// Habit rows hold Energy that day, another tick adds nothing and returns
  /// 0. Take a tick back with [removeHabitTick], which keeps the cap full.
  /// Finished Exercises have a daily cap only when
  /// [JourneyConfig.exercisesCountedPerDay] is set; it is null (no cap) for
  /// now.
  Future<int> add(
    EnergySource source,
    int sourceId, {
    required DateTime at,
  }) async {
    final amount = switch (source) {
      EnergySource.checkIn => config.checkInEnergy,
      EnergySource.habit => config.habitTickEnergy,
      EnergySource.exercise => config.exerciseEnergy,
    };
    // The ledger only holds positive amounts, so a 0 must not reach it.
    if (amount <= 0) return 0;
    final day = dayKey(at);
    return _db.transaction(() async {
      final earned = await _row(source, sourceId, day).getSingleOrNull();
      if (earned != null) return 0;
      final cap = switch (source) {
        EnergySource.checkIn => null,
        EnergySource.habit => config.habitTicksCountedPerDay,
        EnergySource.exercise => config.exercisesCountedPerDay,
      };
      if (cap != null && await _countFor(source, day) >= cap) return 0;
      await _db
          .into(_db.energyLedger)
          .insert(
            EnergyLedgerCompanion.insert(
              day: day,
              source: source.name,
              sourceId: sourceId,
              amount: amount,
              createdAt: at,
            ),
          );
      return amount;
    });
  }

  /// Takes back the Energy [source] earned for [sourceId] on [day]
  /// (yyyy-MM-dd), if it earned any.
  Future<void> remove(
    EnergySource source,
    int sourceId, {
    required String day,
  }) => (_db.delete(
    _db.energyLedger,
  )..where((e) => _matches(e, source, sourceId, day))).go();

  /// Takes back the Energy Habit [habitId]'s tick earned on [day]
  /// (yyyy-MM-dd), and gives its place under the daily cap to the earliest
  /// unpaid tick of that day, in one transaction.
  ///
  /// [ticksOfDay] are the Habit ticks still saved for [day], without the
  /// one taken back. So a day's Habit Energy is always
  /// min(ticks, [JourneyConfig.habitTicksCountedPerDay]) times
  /// [JourneyConfig.habitTickEnergy], paid to its earliest ticks. A tick
  /// that earned nothing frees no place, so taking it back changes nothing.
  Future<void> removeHabitTick(
    int habitId, {
    required String day,
    required Iterable<({int habitId, DateTime tickedAt})> ticksOfDay,
  }) => _db.transaction(() async {
    final removed = await (_db.delete(
      _db.energyLedger,
    )..where((e) => _matches(e, EnergySource.habit, habitId, day))).go();
    if (removed == 0) return;
    final byTime = ticksOfDay.toList()
      ..sort((a, b) => a.tickedAt.compareTo(b.tickedAt));
    for (final t in byTime) {
      // A paid tick adds 0; the first unpaid one fills the freed place.
      if (await add(EnergySource.habit, t.habitId, at: t.tickedAt) > 0) {
        return;
      }
    }
  });

  /// The Energy total, and every change to it.
  Stream<int> watchTotal() {
    final sum = _db.energyLedger.amount.sum();
    return (_db.selectOnly(
      _db.energyLedger,
    )..addColumns([sum])).map((row) => row.read(sum) ?? 0).watchSingle();
  }

  /// How many rows [source] has earned on [day].
  Future<int> _countFor(EnergySource source, String day) {
    final count = _db.energyLedger.id.count();
    return (_db.selectOnly(_db.energyLedger)
          ..addColumns([count])
          ..where(
            _db.energyLedger.day.equals(day) &
                _db.energyLedger.source.equals(source.name),
          ))
        .map((row) => row.read(count) ?? 0)
        .getSingle();
  }

  SimpleSelectStatement<$EnergyLedgerTable, EnergyLedgerRow> _row(
    EnergySource source,
    int sourceId,
    String day,
  ) =>
      _db.select(_db.energyLedger)
        ..where((e) => _matches(e, source, sourceId, day));

  static Expression<bool> _matches(
    $EnergyLedgerTable e,
    EnergySource source,
    int sourceId,
    String day,
  ) =>
      e.day.equals(day) &
      e.source.equals(source.name) &
      e.sourceId.equals(sourceId);
}

final energyRepositoryProvider = Provider<EnergyRepository>(
  (ref) => EnergyRepository(
    ref.watch(appDatabaseProvider),
    config: ref.watch(journeyConfigProvider),
  ),
);

/// The live Energy total: everything ever earned.
final energyTotalProvider = StreamProvider<int>(
  (ref) => ref.watch(energyRepositoryProvider).watchTotal(),
);
