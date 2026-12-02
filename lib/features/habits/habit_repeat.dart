import '../../data/habit/habit.dart';
import '../../shared/copy.dart';

/// How a Habit repeats across the week (PMG6-83).
enum RepeatPreset { everyDay, weekdays, custom }

/// All seven ISO weekdays (Monday = 1 to Sunday = 7).
const everyDayWeekdays = <int>{
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
  DateTime.saturday,
  DateTime.sunday,
};

/// Monday through Friday.
const weekdayOnlyDays = <int>{
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
};

/// ISO weekdays in display order (Monday first).
const orderedWeekdays = <int>[
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
  DateTime.saturday,
  DateTime.sunday,
];

/// Above this many active Habits we show a gentle note, never a block (PMG6-79).
const gentleHabitLimit = 8;

/// Whether [a] and [b] represent the exact same set of weekdays.
bool sameWeekdays(Set<int> a, Set<int> b) =>
    a.length == b.length && a.containsAll(b);

/// Which [RepeatPreset] best matches [days].
RepeatPreset repeatPresetFor(Set<int> days) {
  if (sameWeekdays(days, everyDayWeekdays)) return RepeatPreset.everyDay;
  if (sameWeekdays(days, weekdayOnlyDays)) return RepeatPreset.weekdays;
  return RepeatPreset.custom;
}

/// The weekdays to use when the user selects [preset].
///
/// Picking [RepeatPreset.custom] keeps [current] (if non-empty) so the user
/// can adjust from where they are rather than starting from an empty set.
Set<int> daysForPreset(RepeatPreset preset, {Set<int>? current}) {
  return switch (preset) {
    RepeatPreset.everyDay => {...everyDayWeekdays},
    RepeatPreset.weekdays => {...weekdayOnlyDays},
    RepeatPreset.custom =>
      current != null && current.isNotEmpty ? {...current} : {...everyDayWeekdays},
  };
}

/// Toggles [weekday] inside [current], enforcing at least one selected day.
///
/// Returns `null` if toggling would leave the set empty (so the caller can
/// show a gentle reminder without clearing the last day).
Set<int>? toggleWeekday(Set<int> current, int weekday) {
  if (weekday < DateTime.monday || weekday > DateTime.sunday) {
    throw ArgumentError.value(weekday, 'weekday', 'must be 1 to 7');
  }
  if (current.contains(weekday)) {
    if (current.length <= 1) return null;
    return {...current}..remove(weekday);
  }
  return {...current, weekday};
}

/// Returns the trimmed title, or `null` if blank (PMG6-79).
String? validHabitTitle(String raw) {
  final trimmed = raw.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Whether to show the gentle note about keeping the active Habit list small.
///
/// When adding a new Habit, having 8 active Habits means adding this one will
/// put the user over 8. When editing an existing Habit, the count does not
/// grow, so the note shows only when already over 8.
bool isOverGentleHabitLimit(int activeCount, {required bool isEditing}) =>
    isEditing ? activeCount > gentleHabitLimit : activeCount >= gentleHabitLimit;

/// Whether the setup form differs from its initial values (PMG6-80).
bool hasUnsavedHabitChanges({
  required String initialTitle,
  required HabitTime initialTime,
  required Set<int> initialRepeatDays,
  required String currentTitle,
  required HabitTime currentTime,
  required Set<int> currentRepeatDays,
  Need? initialNeed,
  Need? currentNeed,
  HabitIcon initialIcon = HabitIcon.fallback,
  HabitIcon currentIcon = HabitIcon.fallback,
}) {
  return currentTitle.trim() != initialTitle.trim() ||
      currentTime != initialTime ||
      !sameWeekdays(currentRepeatDays, initialRepeatDays) ||
      currentNeed != initialNeed ||
      currentIcon != initialIcon;
}

/// Short human-readable summary of [days], e.g. "Every day", "Weekdays", or
/// "Mon, Wed, Fri".
///
/// With [spoken], chosen days use their full names ("Monday, Wednesday,
/// Friday") for TalkBack labels (#64).
String formatRepeatDays(Set<int> days, {bool spoken = false}) {
  final dayNames = spoken
      ? HabitSetupCopy.weekdayFull
      : HabitSetupCopy.weekdayShort;
  return switch (repeatPresetFor(days)) {
    RepeatPreset.everyDay => HabitSetupCopy.repeatEveryDay,
    RepeatPreset.weekdays => HabitSetupCopy.repeatWeekdays,
    RepeatPreset.custom => [
      for (final day in orderedWeekdays)
        if (days.contains(day)) dayNames[day]!,
    ].join(', '),
  };
}
