import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/tokens.dart';
import '../../data/journey/journey_provider.dart';
import '../../data/journey/journey_route.dart';
import '../../shared/copy.dart';
import '../../shared/pig_pose.dart';

/// The Journey page (#39): every Stop in route order on a vertical line,
/// and a card at the bottom saying what's next.
///
/// - A list, not a drawn map. Reached Stops show a small photo, the
///   current one says "You are here", later Stops show only their name.
/// - TalkBack reads the Stops one by one, in order, as items of a list:
///   "Wat Phnom, visited", "Royal Palace, next, 15 Energy to go". Each
///   Stop's place on the route is in words, never colour alone.
/// - There is no Travel button: a Trip starts only on Home (ADR 0001).
/// - Nothing animates, so there is nothing for reduce motion to turn off.
///
/// The Trip (#36) adds its state to the bottom card's `switch` and draws
/// the Companion on the line between the two Stops.
class JourneyScreen extends ConsumerWidget {
  const JourneyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final journey = ref.watch(journeyProvider);
    final state = journey.value;
    final route = ref.watch(journeyRouteProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text(JourneyCopy.pageTitle)),
      body: SafeArea(
        child: journey.hasError
            ? const _LoadError()
            : state == null || route == null
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
                key: const ValueKey('journey-route'),
                // Only the Stops count as the list's items for TalkBack.
                semanticChildCount: route.length,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      OrbSpacing.screen,
                      OrbSpacing.sm,
                      OrbSpacing.screen,
                      OrbSpacing.lg,
                    ),
                    sliver: SliverList.builder(
                      itemCount: route.length,
                      itemBuilder: (_, i) => _StopRow(
                        routeStop: route[i],
                        isFirst: i == 0,
                        isLast: i == route.length - 1,
                        lineBeforeReached: i > 0 && route[i].reached,
                        lineAfterReached:
                            i < route.length - 1 && route[i + 1].reached,
                      ),
                    ),
                  ),
                  // The card sits at the bottom of the screen, and scrolls
                  // with the Stops when large text leaves no room.
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          OrbSpacing.screen,
                          0,
                          OrbSpacing.screen,
                          OrbSpacing.lg,
                        ),
                        child: _NextCard(state: state),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// One Stop: its marker on the line, its photo once reached, its name and,
/// for the current Stop, "You are here".
class _StopRow extends StatelessWidget {
  const _StopRow({
    required this.routeStop,
    required this.isFirst,
    required this.isLast,
    required this.lineBeforeReached,
    required this.lineAfterReached,
  });

  final RouteStop routeStop;
  final bool isFirst;
  final bool isLast;

  /// Whether the line into this Stop, from the one before, is travelled.
  final bool lineBeforeReached;

  /// Whether the line out of this Stop, to the one after, is travelled.
  final bool lineAfterReached;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final stop = routeStop.stop;
    final status = routeStop.status;

    return Semantics(
      key: ValueKey('journey-stop-${stop.id}'),
      label: JourneyCopy.stopSemantics(
        stop.name,
        status,
        energyToGo: routeStop.energyToGo,
      ),
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: OrbSizes.routeRail,
              child: Column(
                children: [
                  Expanded(
                    child: _Line(
                      visible: !isFirst,
                      travelled: lineBeforeReached,
                    ),
                  ),
                  _Marker(status: status),
                  Expanded(
                    child: _Line(visible: !isLast, travelled: lineAfterReached),
                  ),
                ],
              ),
            ),
            const SizedBox(width: OrbSpacing.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: OrbSpacing.md),
                child: Row(
                  children: [
                    if (routeStop.reached) ...[
                      _StopPhoto(stop: stop),
                      const SizedBox(width: OrbSpacing.md),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            stop.name,
                            style: text.titleMedium?.copyWith(
                              color: status == RouteStopStatus.ahead
                                  ? OrbColors.textSecondary
                                  : OrbColors.ink,
                            ),
                          ),
                          if (status == RouteStopStatus.visited) ...[
                            const SizedBox(height: OrbSpacing.xs),
                            Text(
                              JourneyCopy.visited,
                              style: text.bodySmall?.copyWith(
                                color: OrbColors.textSecondary,
                              ),
                            ),
                          ],
                          if (status == RouteStopStatus.current) ...[
                            const SizedBox(height: OrbSpacing.xs),
                            const _YouAreHere(),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A piece of the route line: solid sapphire where the Companion has
/// travelled, a hairline where it hasn't yet.
class _Line extends StatelessWidget {
  const _Line({required this.visible, required this.travelled});

  final bool visible;
  final bool travelled;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return Center(
      child: Container(
        width: OrbSizes.routeLine,
        color: travelled ? OrbColors.primary : OrbColors.border,
      ),
    );
  }
}

/// The marker on the line. Each status has its own shape as well as its
/// own colour: a check once visited, a pin where the Companion is, a flag
/// in a ring for the next Stop and a small solid dot for the rest.
class _Marker extends StatelessWidget {
  const _Marker({required this.status});

  final RouteStopStatus status;

  @override
  Widget build(BuildContext context) {
    if (status == RouteStopStatus.ahead) {
      return SizedBox.square(
        dimension: OrbSizes.routeMarker,
        child: Center(
          child: Container(
            width: OrbSizes.routeDot,
            height: OrbSizes.routeDot,
            decoration: const BoxDecoration(
              color: OrbColors.textMuted,
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    }
    final (fill, icon, iconColor) = switch (status) {
      RouteStopStatus.visited => (
        OrbColors.primary,
        Icons.check_rounded,
        OrbColors.surface,
      ),
      RouteStopStatus.current => (
        OrbColors.primary,
        Icons.place_rounded,
        OrbColors.surface,
      ),
      RouteStopStatus.next || RouteStopStatus.ahead => (
        OrbColors.surface,
        Icons.flag_outlined,
        OrbColors.primary,
      ),
    };
    return Container(
      width: OrbSizes.routeMarker,
      height: OrbSizes.routeMarker,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(color: OrbColors.primary, width: OrbSizes.routeLine),
      ),
      child: Icon(icon, size: OrbSizes.routeMarkerIcon, color: iconColor),
    );
  }
}

/// A reached Stop's small photo. Until the real photos land (#41) it is a
/// plain tile with a landscape icon.
class _StopPhoto extends StatelessWidget {
  const _StopPhoto({required this.stop});

  final Stop stop;

  @override
  Widget build(BuildContext context) {
    final asset = stop.photoAsset;
    return ClipRRect(
      borderRadius: BorderRadius.circular(OrbRadii.md),
      child: SizedBox.square(
        dimension: OrbSizes.stopPhoto,
        child: asset == null
            ? const ColoredBox(
                color: OrbColors.mist,
                child: Icon(Icons.landscape_outlined, color: OrbColors.primary),
              )
            : Image.asset(asset, fit: BoxFit.cover),
      ),
    );
  }
}

/// "You are here", with the Companion beside it.
class _YouAreHere extends StatelessWidget {
  const _YouAreHere();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: OrbColors.ink);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        OrbSpacing.xs,
        OrbSpacing.xs,
        OrbSpacing.md,
        OrbSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: OrbColors.mist,
        borderRadius: BorderRadius.circular(OrbRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            PigPose.calm.asset,
            width: OrbSizes.routeCompanion,
            height: OrbSizes.routeCompanion,
          ),
          const SizedBox(width: OrbSpacing.xs),
          Flexible(child: Text(JourneyCopy.youAreHere, style: style)),
        ],
      ),
    );
  }
}

/// The card at the bottom: where the Companion goes next and how much
/// Energy it still needs. It only tells; a Trip starts on Home (ADR 0001).
class _NextCard extends StatelessWidget {
  const _NextCard({required this.state});

  final JourneyState state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Sealed: the Trip (#36) must add its line here, "On the way to
    // <Stop>, arrives around <time>".
    final line = switch (state) {
      JourneyVisiting(:final next) => JourneyCopy.nextWithEnergy(
        next.name,
        state.energyToGo,
      ),
      JourneyReady(:final next) => JourneyCopy.nextReady(next.name),
      JourneyRouteEnd(:final current) => JourneyCopy.lastStop(current.name),
    };

    return Container(
      key: const ValueKey('journey-next-card'),
      width: double.infinity,
      padding: const EdgeInsets.all(OrbSpacing.lg),
      decoration: BoxDecoration(
        color: OrbColors.surface,
        borderRadius: BorderRadius.circular(OrbRadii.lg),
        border: Border.all(color: OrbColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: OrbSizes.iconBadge,
            height: OrbSizes.iconBadge,
            decoration: const BoxDecoration(
              color: OrbColors.mist,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.flag_outlined, color: OrbColors.primary),
          ),
          const SizedBox(width: OrbSpacing.md),
          Expanded(
            child: Text(
              line,
              style: text.titleMedium?.copyWith(color: OrbColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// A gentle line in place of the route if the Journey can't be read.
class _LoadError extends StatelessWidget {
  const _LoadError();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(OrbSpacing.screen),
        child: Text(
          JourneyCopy.loadError,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: OrbColors.textSecondary),
        ),
      ),
    );
  }
}
