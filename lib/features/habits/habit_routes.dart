import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/habit/habit.dart';
import '../../data/habit/habit_suggestion.dart';
import 'add_habit_screen.dart';
import 'habit_setup_screen.dart';

/// Top-level routes for adding and editing Habits (PMG6-79, PMG6-80, PMG6-83,
/// #61).
///
/// They sit outside the tab shell so the bottom bar stays hidden while adding
/// or editing a Habit, matching `/check-in`.
abstract final class HabitRoutes {
  static const add = '/habits/add';
  static const addForNeedPattern = '/habits/add/:need';
  static const setup = '/habits/setup';
  static const editPattern = '/habits/:id/edit';

  /// The suggested Habits for [need] (#61).
  static String addForNeed(Need need) => '/habits/add/${need.name}';

  static String edit(int id) => '/habits/$id/edit';

  /// Opens "What would you like to care for?", the first step of adding a
  /// Habit (#61).
  static Future<bool?> openAdd(BuildContext context) {
    _hideSnackBar(context);
    return context.push<bool>(add);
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

  static final _needsByName = Need.values.asNameMap();

  /// The top-level routes to register in `lib/app/router.dart`.
  static List<GoRoute> routes() => [
    GoRoute(path: add, builder: (_, _) => const AddHabitScreen()),
    GoRoute(
      path: addForNeedPattern,
      builder: (_, state) {
        final need = _needsByName[state.pathParameters['need']];
        // An unknown Need falls back to the Need picker.
        if (need == null) return const AddHabitScreen();
        return HabitSuggestionsScreen(need: need);
      },
    ),
    GoRoute(
      path: setup,
      builder: (_, state) {
        final extra = state.extra;
        return HabitSetupScreen(
          habit: extra is Habit ? extra : null,
          suggestion: extra is HabitSuggestion ? extra : null,
          initialNeed: extra is Need ? extra : null,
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
