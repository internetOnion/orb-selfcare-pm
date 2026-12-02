import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/shell/orb_tab.dart';
import '../../data/exercise/exercise_catalogue.dart';
import 'exercise_frame_screen.dart';

/// The route of the Exercise frame (#44), full screen outside the tab
/// shell. It is pushed on top of the Exercise's intro.
///
/// An unknown Exercise, or one whose steps aren't built yet, goes back to
/// the Space tab.
abstract final class ExerciseRoutes {
  static const runPattern = '/exercise/:id/run';

  static String run(String id) => '/exercise/$id/run';

  /// Opens the frame for the Exercise with [id]. Completes with true once
  /// the User has left the Exercise (closed it or tapped Done), so the
  /// intro below can step aside and return to where it was opened from.
  static Future<bool> start(BuildContext context, String id) async =>
      await context.push<bool>(run(id)) ?? false;

  /// Leaves the frame: back to the intro, which then closes too.
  static void leave(BuildContext context) {
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go(OrbTab.space.path);
    }
  }

  /// The top-level routes to register in `lib/app/router.dart`.
  static List<GoRoute> routes() => [
    GoRoute(
      path: runPattern,
      redirect: (context, state) {
        final exercise = ProviderScope.containerOf(
          context,
          listen: false,
        ).read(exerciseCatalogueProvider).byId(_idFrom(state));
        return exercise == null || !exercise.steps.isBuilt
            ? OrbTab.space.path
            : null;
      },
      builder: (_, state) => ExerciseFrameScreen(exerciseId: _idFrom(state)),
    ),
  ];

  static String _idFrom(GoRouterState state) =>
      state.pathParameters['id'] ?? '';
}
