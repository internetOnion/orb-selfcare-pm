import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/tokens.dart';
import '../../data/journey/journey_provider.dart';
import '../../data/profile/profile.dart';
import '../../data/profile/profile_repository.dart';
import '../../shared/copy.dart';
import '../../shared/journey_energy_bar.dart';
import '../../shared/pig_pose.dart';

/// An Exercise's finish screen (#44): the Companion, "+10 Energy" and the
/// Energy bar to the next Stop. It never shows how the User's mood
/// changed. Done returns to where the Exercise was started.
///
/// #47 adds "`<Companion>` is ready to travel to `<Stop>`" when the bar is
/// full.
class ExerciseFinishView extends ConsumerWidget {
  const ExerciseFinishView({
    super.key,
    required this.energyEarned,
    required this.onDone,
  });

  /// The Energy the run added. Nothing about Energy is shown when it is 0.
  final int energyEarned;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final pigName = (ref.watch(profileProvider).value ?? Profile.empty).pigName;
    final journey = ref.watch(journeyProvider).value;
    const pose = PigPose.joyful;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              OrbSpacing.screen,
              OrbSpacing.xxl,
              OrbSpacing.screen,
              OrbSpacing.xl,
            ),
            children: [
              Center(
                child: SvgPicture.asset(
                  pose.asset,
                  width: OrbSizes.finishCompanion,
                  height: OrbSizes.finishCompanion,
                  semanticsLabel: HomeCopy.pigSemantics(pigName, pose),
                ),
              ),
              const SizedBox(height: OrbSpacing.xl),
              Semantics(
                header: true,
                child: Text(
                  ExerciseFrameCopy.finishTitle,
                  textAlign: TextAlign.center,
                  style: text.headlineMedium?.copyWith(color: OrbColors.ink),
                ),
              ),
              const SizedBox(height: OrbSpacing.sm),
              Text(
                ExerciseFrameCopy.finishMessage,
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(color: OrbColors.textSecondary),
              ),
              if (energyEarned > 0) ...[
                const SizedBox(height: OrbSpacing.xl),
                Semantics(
                  label: ExerciseFrameCopy.energyEarnedSemantics(energyEarned),
                  excludeSemantics: true,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.bolt_rounded,
                        color: OrbColors.champagne,
                      ),
                      const SizedBox(width: OrbSpacing.xs),
                      Flexible(
                        child: Text(
                          ExerciseFrameCopy.energyEarned(energyEarned),
                          key: const ValueKey('exercise-energy-earned'),
                          style: text.titleLarge?.copyWith(
                            color: OrbColors.champagneInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (journey != null && journey.next != null) ...[
                const SizedBox(height: OrbSpacing.xl),
                Container(
                  padding: const EdgeInsets.all(OrbSpacing.lg),
                  decoration: BoxDecoration(
                    color: OrbColors.surface,
                    borderRadius: BorderRadius.circular(OrbRadii.lg),
                    border: Border.all(color: OrbColors.border),
                  ),
                  child: JourneyEnergyBar(
                    key: const ValueKey('exercise-journey-bar'),
                    state: journey,
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            OrbSpacing.screen,
            OrbSpacing.sm,
            OrbSpacing.screen,
            OrbSpacing.lg,
          ),
          child: FilledButton(
            key: const ValueKey('exercise-done'),
            onPressed: onDone,
            child: const Text(ExerciseFrameCopy.done),
          ),
        ),
      ],
    );
  }
}
