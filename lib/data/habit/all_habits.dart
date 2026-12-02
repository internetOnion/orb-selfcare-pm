import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'habit_repository.dart';

/// Every Habit the User has set up, for the All Habits screen (#64).
@immutable
class AllHabits {
  const AllHabits({required this.active, this.paused = const []});

  /// Active Habits, by time of day, then their order within it.
  final List<Habit> active;

  /// Paused Habits, shown in their own section. Always empty until pausing
  /// exists (#66).
  final List<Habit> paused;

  /// How many active Habits there are, for the screen's count.
  int get count => active.length;
}

/// Every non-archived Habit, due today or not. Updates live on every add,
/// edit and delete.
///
/// Pausing (#66) fills [AllHabits.paused] here; the screen already shows
/// that section whenever it has Habits.
final allHabitsProvider = Provider<AsyncValue<AllHabits>>((ref) {
  return ref
      .watch(activeHabitsProvider)
      .whenData((active) => AllHabits(active: active));
});
