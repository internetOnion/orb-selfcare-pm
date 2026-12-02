import 'package:flutter/foundation.dart';

import '../exercise/need.dart';
import 'habit_icon.dart';

export '../exercise/need.dart';
export 'habit_icon.dart';

/// When in the day a Habit belongs. Today's list is shown in this order.
///
/// Not `TimeOfDay`, which Flutter already uses for a clock time.
enum HabitTime { morning, afternoon, evening, anytime }

/// A small daily self-care action, as the app sees it.
@immutable
class Habit {
  const Habit({
    required this.id,
    required this.title,
    required this.time,
    required this.repeatDays,
    required this.sortOrder,
    required this.createdAt,
    this.need,
    this.icon = HabitIcon.fallback,
  });

  final int id;
  final String title;
  final HabitTime time;

  /// The ISO weekdays it is due on: `DateTime.monday` (1) to
  /// `DateTime.sunday` (7).
  final Set<int> repeatDays;

  /// The order within [time].
  final int sortOrder;
  final DateTime createdAt;

  /// The Need it helps with, or null if the User chose none (and for every
  /// Habit made before Needs existed).
  final Need? need;

  /// Its icon: [HabitIcon.fallback] for a Habit made before icons existed.
  final HabitIcon icon;

  /// Whether the Habit is due on [moment]'s local weekday.
  bool isDueOn(DateTime moment) =>
      repeatDays.contains(moment.toLocal().weekday);

  @override
  String toString() =>
      'Habit(id: $id, title: $title, time: ${time.name}, '
      'repeatDays: $repeatDays, need: ${need?.name}, icon: ${icon.name})';
}

/// A Habit due today, and whether it has been ticked today.
@immutable
class TodayHabit {
  const TodayHabit(this.habit, {required this.ticked});

  final Habit habit;
  final bool ticked;

  @override
  String toString() => 'TodayHabit(${habit.title}, ticked: $ticked)';
}
