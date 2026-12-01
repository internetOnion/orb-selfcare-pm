import 'package:flutter/material.dart';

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
  final IconData icon;
  final Set<int> defaultRepeatDays;
}

/// Eight gentle, low-friction suggested Habits so a user can start small
/// without thinking too hard (PMG6-79).
const suggestedHabits = <HabitSuggestion>[
  HabitSuggestion(
    id: 'water',
    title: HabitSetupCopy.suggestionWater,
    defaultTime: HabitTime.morning,
    icon: Icons.water_drop_outlined,
  ),
  HabitSuggestion(
    id: 'outside',
    title: HabitSetupCopy.suggestionOutside,
    defaultTime: HabitTime.afternoon,
    icon: Icons.wb_sunny_outlined,
  ),
  HabitSuggestion(
    id: 'phone-away',
    title: HabitSetupCopy.suggestionPhoneAway,
    defaultTime: HabitTime.evening,
    icon: Icons.bedtime_outlined,
  ),
  HabitSuggestion(
    id: 'stretch',
    title: HabitSetupCopy.suggestionStretch,
    defaultTime: HabitTime.morning,
    icon: Icons.self_improvement_outlined,
  ),
  HabitSuggestion(
    id: 'meal',
    title: HabitSetupCopy.suggestionMeal,
    defaultTime: HabitTime.afternoon,
    icon: Icons.restaurant_outlined,
  ),
  HabitSuggestion(
    id: 'breaths',
    title: HabitSetupCopy.suggestionBreaths,
    defaultTime: HabitTime.anytime,
    icon: Icons.air_rounded,
  ),
  HabitSuggestion(
    id: 'good-thing',
    title: HabitSetupCopy.suggestionGoodThing,
    defaultTime: HabitTime.evening,
    icon: Icons.edit_note_rounded,
  ),
  HabitSuggestion(
    id: 'message',
    title: HabitSetupCopy.suggestionMessage,
    defaultTime: HabitTime.anytime,
    icon: Icons.chat_bubble_outline_rounded,
  ),
];
