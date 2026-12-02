import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/shell/coming_soon_screen.dart';
import '../../data/exercise/exercise_catalogue.dart';
import '../../shared/copy.dart';

/// Routes for opening an Exercise from Space (#42).
///
/// An Exercise opens full screen, outside the tab shell, like `/check-in`.
/// Until its intro exists (#43), it shows a "coming soon" placeholder.
abstract final class SpaceRoutes {
  static const exercisePattern = '/exercise/:id';

  static String exercise(String id) => '/exercise/$id';

  /// Opens the Exercise with [id].
  static Future<void> openExercise(BuildContext context, String id) =>
      context.push(exercise(id));

  /// The top-level routes to register in `lib/app/router.dart`.
  static List<GoRoute> routes() => [
    GoRoute(
      path: exercisePattern,
      builder: (_, state) =>
          _ExercisePlaceholder(id: state.pathParameters['id'] ?? ''),
    ),
  ];
}

class _ExercisePlaceholder extends ConsumerWidget {
  const _ExercisePlaceholder({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercise = ref.watch(exerciseCatalogueProvider).byId(id);
    return ComingSoonScreen(
      title: exercise?.title ?? SpaceCopy.title,
      message: SpaceCopy.exerciseComingSoon,
    );
  }
}
