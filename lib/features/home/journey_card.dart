import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/tokens.dart';
import '../../data/journey/journey_provider.dart';
import '../../shared/copy.dart';

/// The Journey card on Home, below the Companion and above the Today card
/// (#35): "Visiting Wat Phnom" and the Energy bar to the next Stop, "10 of
/// 40 to travel on".
///
/// The state is always in words, never shown by colour alone, and TalkBack
/// reads the bar as "10 of 40 Energy to Royal Palace". The bar does not
/// animate, so there is nothing for reduce motion to turn off.
///
/// A full bar (Ready) looks the same for now; #36 adds Travel and the
/// Trip, and #39 makes the card open the Journey page.
class JourneyCard extends ConsumerWidget {
  const JourneyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(journeyProvider).value;
    if (state == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;

    // Every state so far is at a Stop. At the last Stop there is no next
    // Stop, so no bar, until #38 builds the end of the route.
    final title = JourneyCopy.visiting(state.current.name);
    final next = state.next;
    final toward = state.energyTowardNext;
    final needed = state.energyNeeded;

    return Padding(
      padding: const EdgeInsets.only(top: OrbSpacing.lg),
      child: Container(
        key: const ValueKey('home-journey-card'),
        padding: const EdgeInsets.all(OrbSpacing.lg),
        decoration: BoxDecoration(
          color: OrbColors.surface,
          borderRadius: BorderRadius.circular(OrbRadii.lg),
          border: Border.all(color: OrbColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: OrbSizes.iconBadge,
                  height: OrbSizes.iconBadge,
                  decoration: const BoxDecoration(
                    color: OrbColors.mist,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.place_outlined,
                    color: OrbColors.primary,
                  ),
                ),
                const SizedBox(width: OrbSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        key: const ValueKey('home-journey-title'),
                        style: text.titleMedium?.copyWith(color: OrbColors.ink),
                      ),
                      Text(
                        state.current.province,
                        style: text.bodySmall?.copyWith(
                          color: OrbColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (next != null) ...[
              const SizedBox(height: OrbSpacing.md),
              Semantics(
                key: const ValueKey('home-journey-bar'),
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
              ),
            ],
          ],
        ),
      ),
    );
  }
}
