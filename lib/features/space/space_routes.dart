import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/shell/orb_tab.dart';
import '../../data/exercise/exercise_catalogue.dart';
import '../../data/exercise/need.dart';
import 'exercise_intro_screen.dart';
import 'need_screen.dart';

/// Routes for a Need's page and an Exercise's intro (#42, #43).
///
/// Both open full screen, outside the tab shell, like `/check-in`. An
/// unknown Need or Exercise goes back to the Space tab.
abstract final class SpaceRoutes {
  static const needPattern = '/need/:need';
  static const exercisePattern = '/exercise/:id';

  /// The page of [need], keyed on its stable [Need.name].
  static String need(Need need) => '/need/${need.name}';

  static String exercise(String id) => '/exercise/$id';

  /// Opens the page of [need].
  static Future<void> openNeed(BuildContext context, Need need) =>
      context.push(SpaceRoutes.need(need));

  /// Opens the intro of the Exercise with [id].
  static Future<void> openExercise(BuildContext context, String id) =>
      context.push(exercise(id));

  /// The top-level routes to register in `lib/app/router.dart`.
  static List<GoRoute> routes() => [
    GoRoute(
      path: needPattern,
      redirect: (_, state) =>
          _needFrom(state) == null ? OrbTab.space.path : null,
      builder: (_, state) => NeedScreen(need: _needFrom(state)!),
    ),
    GoRoute(
      path: exercisePattern,
      redirect: (context, state) {
        final catalogue = ProviderScope.containerOf(
          context,
          listen: false,
        ).read(exerciseCatalogueProvider);
        return catalogue.byId(_idFrom(state)) == null
            ? OrbTab.space.path
            : null;
      },
      builder: (_, state) => ExerciseIntroScreen(exerciseId: _idFrom(state)),
    ),
  ];

  static Need? _needFrom(GoRouterState state) =>
      Need.values.asNameMap()[state.pathParameters['need']];

  static String _idFrom(GoRouterState state) =>
      state.pathParameters['id'] ?? '';
}
