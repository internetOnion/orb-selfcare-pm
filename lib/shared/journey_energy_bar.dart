import 'package:flutter/material.dart';

import '../app/theme/tokens.dart';
import '../data/journey/journey_state.dart';
import 'copy.dart';

/// The Energy bar to the next Stop, with "10 of 40 to travel on" and
/// "Next: Royal Palace" under it (#35). Used by the Home Journey card and
/// an Exercise's finish screen (#44).
///
/// TalkBack reads it as one line, "10 of 40 Energy to Royal Palace". It
/// does not animate. At the last Stop there is no next Stop, so it shows
/// nothing.
class JourneyEnergyBar extends StatelessWidget {
  const JourneyEnergyBar({super.key, required this.state});

  final JourneyState state;

  @override
  Widget build(BuildContext context) {
    final next = state.next;
    if (next == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final toward = state.energyTowardNext;
    final needed = state.energyNeeded;

    return Semantics(
      label: JourneyCopy.barSemantics(toward, needed, next.name),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(OrbRadii.pill),
            child: LinearProgressIndicator(
              value: needed == 0 ? 1 : toward / needed,
              minHeight: OrbSpacing.sm,
              color: OrbColors.primary,
              backgroundColor: OrbColors.mist,
            ),
          ),
          const SizedBox(height: OrbSpacing.sm),
          // Side by side, or stacked when large text needs the room.
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: OrbSpacing.md,
              runSpacing: OrbSpacing.xs,
              children: [
                Text(
                  JourneyCopy.toTravelOn(toward, needed),
                  style: text.bodyMedium?.copyWith(
                    color: OrbColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  JourneyCopy.nextStop(next.name),
                  style: text.bodyMedium?.copyWith(
                    color: OrbColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
