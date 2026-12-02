import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/habit/habit.dart';
import 'add_habit_screen.dart';
import 'all_habits_screen.dart';
import 'habit_setup_screen.dart';
import 'habit_suggestions.dart';

/// Top-level routes for adding and editing Habits (PMG6-79, PMG6-80, PMG6-83)
/// and All Habits (#64).
///
/// They sit outside the tab shell so the bottom bar stays hidden while adding
/// or editing a Habit and on All Habits, matching `/check-in`.
abstract final class HabitRoutes {
  static const add = '/habits/add';
  static const setup = '/habits/setup';
  static const editPattern = '/habits/:id/edit';
  static const all = '/habits/all';

  static String edit(int id) => '/habits/$id/edit';

  /// Opens the Add Habit suggestions screen.
  static Future<bool?> openAdd(BuildContext context) {
    _hideSnackBar(context);
    return context.push<bool>(add);
  }

  /// Opens All Habits (#64).
  static Future<void> openAll(BuildContext context) {
    _hideSnackBar(context);
    return context.push<void>(all);
  }

  /// Opens the pre-filled Habit setup screen to edit or delete [habit].
  static Future<bool?> openEdit(BuildContext context, Habit habit) {
    _hideSnackBar(context);
    return context.push<bool>(edit(habit.id), extra: habit);
  }

  /// The "Nice, done" snackbar belongs to the Habit list, so it must not
  /// follow the User onto Add or Edit and cover their buttons.
  static void _hideSnackBar(BuildContext context) =>
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();

  /// The top-level routes to register in `lib/app/router.dart`.
  static List<GoRoute> routes() => [
    GoRoute(path: add, builder: (_, _) => const AddHabitScreen()),
    GoRoute(path: all, builder: (_, _) => const AllHabitsScreen()),
    GoRoute(
      path: setup,
      builder: (_, state) {
        final extra = state.extra;
        return HabitSetupScreen(
          habit: extra is Habit ? extra : null,
          suggestion: extra is HabitSuggestion ? extra : null,
        );
      },
    ),
    GoRoute(
      path: editPattern,
      builder: (_, state) {
        final extra = state.extra;
        if (extra is Habit) {
          return HabitSetupScreen(habit: extra);
        }
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        return HabitSetupScreen(habitId: id, isEditRoute: true);
      },
    ),
  ];
}
