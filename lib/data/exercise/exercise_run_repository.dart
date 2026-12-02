import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../check_in/check_in_repository.dart'
    show appDatabaseProvider, clockProvider;
import '../db/app_database.dart';
import '../energy/energy_repository.dart';
import 'exercise_run.dart';

export 'exercise_run.dart';

/// Saves Exercise runs (#44).
///
/// A run is saved, unfinished, the moment the User taps Start. Finishing
/// it marks it finished and adds Exercise Energy in the same transaction.
/// Closing early needs no call: the run is already saved as unfinished and
/// earns nothing.
///
/// A run never holds anything the User wrote in the Exercise.
class ExerciseRunRepository {
  ExerciseRunRepository(
    this._db, {
    DateTime Function()? now,
    EnergyRepository? energy,
  }) : _now = now ?? DateTime.now,
       _energy = energy ?? EnergyRepository(_db);

  final AppDatabase _db;
  final DateTime Function() _now;
  final EnergyRepository _energy;

  /// Saves a new, unfinished run of [exerciseId], started now, and returns
  /// its id.
  ///
  /// [moodBefore] is the Mood Rating before, 1 to 5, or null if skipped.
  Future<int> start(String exerciseId, {int? moodBefore}) {
    _checkMood(moodBefore, 'moodBefore');
    return _db
        .into(_db.exerciseRuns)
        .insert(
          ExerciseRunsCompanion.insert(
            exerciseId: exerciseId,
            startedAt: _now(),
            moodBefore: Value(moodBefore),
          ),
        );
  }

  /// Marks run [runId] finished and adds Exercise Energy for it, in one
  /// transaction, and returns the Energy it added.
  ///
  /// The Energy's source id is the run id, so two runs of one Exercise on
  /// one day both earn. Finishing a run twice earns once.
  ///
  /// [moodAfter] is the Mood Rating after, 1 to 5, or null if skipped.
  Future<int> finish(int runId, {int? moodAfter}) {
    _checkMood(moodAfter, 'moodAfter');
    final now = _now();
    return _db.transaction(() async {
      final updated =
          await (_db.update(
            _db.exerciseRuns,
          )..where((r) => r.id.equals(runId) & r.finished.equals(false))).write(
            ExerciseRunsCompanion(
              finished: const Value(true),
              moodAfter: Value(moodAfter),
            ),
          );
      if (updated == 0) return 0;
      return _energy.add(EnergySource.exercise, runId, at: now);
    });
  }

  /// Every run, newest first, and every change to them.
  Stream<List<ExerciseRun>> watchAll() =>
      (_db.select(_db.exerciseRuns)..orderBy([
            (r) => OrderingTerm.desc(r.startedAt),
            (r) => OrderingTerm.desc(r.id),
          ]))
          .map(
            (row) => ExerciseRun(
              id: row.id,
              exerciseId: row.exerciseId,
              startedAt: row.startedAt,
              finished: row.finished,
              moodBefore: row.moodBefore,
              moodAfter: row.moodAfter,
            ),
          )
          .watch();

  static void _checkMood(int? mood, String name) {
    if (mood != null) RangeError.checkValueInInterval(mood, 1, 5, name);
  }
}

final exerciseRunRepositoryProvider = Provider<ExerciseRunRepository>(
  (ref) => ExerciseRunRepository(
    ref.watch(appDatabaseProvider),
    now: ref.watch(clockProvider),
    energy: ref.watch(energyRepositoryProvider),
  ),
);

/// Every Exercise run, newest first. Updates live.
final exerciseRunsProvider = StreamProvider<List<ExerciseRun>>(
  (ref) => ref.watch(exerciseRunRepositoryProvider).watchAll(),
);
