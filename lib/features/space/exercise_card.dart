import 'package:flutter/material.dart';

import '../../app/theme/tokens.dart';
import '../../data/exercise/exercise.dart';
import '../../shared/copy.dart';

/// An Exercise as a tappable card: its title, one-line description and
/// length.
///
/// - At least 48dp tall, the full card is the touch target.
/// - TalkBack reads it as one button: "Desk stretch, 2 minutes. Easy
///   stretches without leaving your seat."
/// - The text wraps rather than truncates, so it survives large font sizes.
class ExerciseCard extends StatelessWidget {
  const ExerciseCard({super.key, required this.exercise, required this.onTap});

  final Exercise exercise;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: OrbColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OrbRadii.lg),
        side: const BorderSide(color: OrbColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        label: SpaceCopy.exerciseSemantics(
          title: exercise.title,
          description: exercise.description,
          length: exercise.length,
        ),
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(
          key: ValueKey('exercise-card-${exercise.id}'),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Padding(
              padding: const EdgeInsets.all(OrbSpacing.lg),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          exercise.title,
                          style: text.titleMedium?.copyWith(
                            color: OrbColors.ink,
                          ),
                        ),
                        const SizedBox(height: OrbSpacing.xs),
                        Text(
                          exercise.description,
                          style: text.bodyMedium?.copyWith(
                            color: OrbColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: OrbSpacing.sm),
                        ExerciseLengthPill(length: exercise.length),
                      ],
                    ),
                  ),
                  const SizedBox(width: OrbSpacing.sm),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: OrbColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "2 min" with a small clock, on a mist pill. Shared by the card and the
/// Exercise intro.
class ExerciseLengthPill extends StatelessWidget {
  const ExerciseLengthPill({super.key, required this.length});

  final Duration length;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: OrbColors.ink);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: OrbSpacing.sm,
        vertical: OrbSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: OrbColors.mist,
        borderRadius: BorderRadius.circular(OrbRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.schedule_rounded,
            size: style?.fontSize,
            applyTextScaling: true,
            color: OrbColors.primary,
          ),
          const SizedBox(width: OrbSpacing.xs),
          Text(SpaceCopy.length(length), style: style),
        ],
      ),
    );
  }
}
