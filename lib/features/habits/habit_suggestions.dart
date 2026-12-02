import 'package:flutter/foundation.dart';

import '../../data/habit/habit.dart';
import '../../shared/copy.dart';
import 'habit_repeat.dart';

/// A starter Habit idea shown on the Add Habit screen (PMG6-79).
@immutable
class HabitSuggestion {
  const HabitSuggestion({
    required this.id,
    required this.title,
    required this.defaultTime,
    required this.icon,
    this.defaultRepeatDays = everyDayWeekdays,
  });

  final String id;
  final String title;
  final HabitTime defaultTime;

  /// Pre-selected in the icon picker (#60).
  final HabitIcon icon;
  final Set<int> defaultRepeatDays;
}

/// Eight gentle, low-friction suggested Habits so a user can start small
/// without thinking too hard (PMG6-79).
const suggestedHabits = <HabitSuggestion>[
  HabitSuggestion(
    id: 'water',
    title: HabitSetupCopy.suggestionWater,
    defaultTime: HabitTime.morning,
    icon: HabitIcon.water,
  ),
  HabitSuggestion(
    id: 'outside',
    title: HabitSetupCopy.suggestionOutside,
    defaultTime: HabitTime.afternoon,
    icon: HabitIcon.sun,
  ),
  HabitSuggestion(
    id: 'phone-away',
    title: HabitSetupCopy.suggestionPhoneAway,
    defaultTime: HabitTime.evening,
    icon: HabitIcon.phoneAway,
  ),
  HabitSuggestion(
    id: 'stretch',
    title: HabitSetupCopy.suggestionStretch,
    defaultTime: HabitTime.morning,
    icon: HabitIcon.stretch,
  ),
  HabitSuggestion(
    id: 'meal',
    title: HabitSetupCopy.suggestionMeal,
    defaultTime: HabitTime.afternoon,
    icon: HabitIcon.meal,
  ),
  HabitSuggestion(
    id: 'breaths',
    title: HabitSetupCopy.suggestionBreaths,
    defaultTime: HabitTime.anytime,
    icon: HabitIcon.breath,
  ),
  HabitSuggestion(
    id: 'good-thing',
    title: HabitSetupCopy.suggestionGoodThing,
    defaultTime: HabitTime.evening,
    icon: HabitIcon.notes,
  ),
  HabitSuggestion(
    id: 'message',
    title: HabitSetupCopy.suggestionMessage,
    defaultTime: HabitTime.anytime,
    icon: HabitIcon.message,
  ),
];
