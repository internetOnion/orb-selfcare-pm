import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'journey_screen.dart';

/// The route for the Journey page (#39).
///
/// It opens full screen, outside the tab shell, like a Need's page; it is
/// not a tab. Back returns to Home.
abstract final class JourneyRoutes {
  static const path = '/journey';

  /// Opens the Journey page.
  static Future<void> open(BuildContext context) => context.push(path);

  /// The top-level routes to register in `lib/app/router.dart`.
  static List<GoRoute> routes() => [
    GoRoute(path: path, builder: (_, _) => const JourneyScreen()),
  ];
}
