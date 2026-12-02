import 'package:flutter/foundation.dart';

/// One time the User started an Exercise (#44).
///
/// It records only which Exercise, when, whether it was finished and the
/// two Mood Ratings. Nothing the User writes in an Exercise is ever stored.
@immutable
class ExerciseRun {
  const ExerciseRun({
    required this.id,
    required this.exerciseId,
    required this.startedAt,
    required this.finished,
    this.moodBefore,
    this.moodAfter,
  });

  final int id;

  /// The catalogue's `Exercise.id`.
  final String exerciseId;
  final DateTime startedAt;

  /// True once its steps ended. A run closed early stays false and earns
  /// no Energy.
  final bool finished;

  /// The Mood Rating before, 1 (Rough) to 5 (Great), or null if skipped.
  final int? moodBefore;

  /// The Mood Rating after, 1 (Rough) to 5 (Great), or null if skipped.
  final int? moodAfter;

  @override
  bool operator ==(Object other) =>
      other is ExerciseRun &&
      other.id == id &&
      other.exerciseId == exerciseId &&
      other.startedAt == startedAt &&
      other.finished == finished &&
      other.moodBefore == moodBefore &&
      other.moodAfter == moodAfter;

  @override
  int get hashCode =>
      Object.hash(id, exerciseId, startedAt, finished, moodBefore, moodAfter);

  @override
  String toString() =>
      'ExerciseRun($id, $exerciseId, finished: $finished, '
      'moodBefore: $moodBefore, moodAfter: $moodAfter)';
}
