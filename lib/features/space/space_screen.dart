import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/tokens.dart';
import '../../data/check_in/check_in_repository.dart';
import '../../data/exercise/exercise.dart';
import '../../data/exercise/exercise_catalogue.dart';
import '../../data/exercise/need.dart';
import '../../shared/copy.dart';
import '../../shared/need_icon.dart';
import '../check_in/check_in_routes.dart';
import 'exercise_card.dart';
import 'space_routes.dart';

/// The Space tab (#42): a Check-in shortcut, then the six Needs, each with
/// its two Exercise cards.
///
/// The Check-in shortcut opens `/check-in`, which pre-fills today's entry if
/// there is one; its label turns into "Edit check-in" after today's
/// Check-in, as on Home. Tapping a Need's heading opens the Need's page;
/// tapping an Exercise card opens that Exercise's intro.
class SpaceScreen extends ConsumerWidget {
  const SpaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogue = ref.watch(exerciseCatalogueProvider);
    final checkedIn = ref.watch(todayCheckInProvider).value != null;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            OrbSpacing.screen,
            OrbSpacing.md,
            OrbSpacing.screen,
            OrbSpacing.xl,
          ),
          children: [
            _Header(
              checkedIn: checkedIn,
              onCheckIn: () => context.push(CheckInRoutes.path),
            ),
            const SizedBox(height: OrbSpacing.xs),
            Text(
              SpaceCopy.intro,
              style: text.bodyLarge?.copyWith(color: OrbColors.textSecondary),
            ),
            for (final need in Need.values) ...[
              const SizedBox(height: OrbSpacing.xl),
              _NeedSection(
                need: need,
                exercises: catalogue.forNeed(need),
                onOpenNeed: () => SpaceRoutes.openNeed(context, need),
                onOpen: (exercise) =>
                    SpaceRoutes.openExercise(context, exercise.id),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Space" and the Check-in shortcut. They wrap onto two lines when the
/// font is large.
class _Header extends StatelessWidget {
  const _Header({required this.checkedIn, required this.onCheckIn});

  final bool checkedIn;
  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: OrbSpacing.md,
      runSpacing: OrbSpacing.sm,
      children: [
        Semantics(
          header: true,
          child: Text(
            SpaceCopy.title,
            style: text.headlineMedium?.copyWith(color: OrbColors.ink),
          ),
        ),
        OutlinedButton.icon(
          key: const ValueKey('space-check-in'),
          onPressed: onCheckIn,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: OrbSpacing.lg),
          ),
          icon: SvgPicture.asset(
            CheckInRoutes.icon,
            excludeFromSemantics: true,
          ),
          label: Text(checkedIn ? SpaceCopy.editCheckIn : SpaceCopy.checkIn),
        ),
      ],
    );
  }
}

/// One Need: its icon and name as a heading, then its Exercise cards.
///
/// The heading is a button of at least 48dp that opens the Need's page
/// (#43). TalkBack reads it as "Calm down, heading, button, double tap to
/// learn more".
class _NeedSection extends StatelessWidget {
  const _NeedSection({
    required this.need,
    required this.exercises,
    required this.onOpenNeed,
    required this.onOpen,
  });

  final Need need;
  final List<Exercise> exercises;
  final VoidCallback onOpenNeed;
  final ValueChanged<Exercise> onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          button: true,
          onTapHint: SpaceCopy.openNeedHint,
          child: InkWell(
            key: ValueKey('need-heading-${need.name}'),
            onTap: onOpenNeed,
            borderRadius: BorderRadius.circular(OrbRadii.md),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: kMinInteractiveDimension,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(OrbSpacing.sm),
                    decoration: const BoxDecoration(
                      color: OrbColors.mist,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      needIcon(need),
                      color: OrbColors.primary,
                      applyTextScaling: true,
                    ),
                  ),
                  const SizedBox(width: OrbSpacing.md),
                  Expanded(
                    child: Text(
                      NeedCopy.name(need),
                      style: text.titleLarge?.copyWith(color: OrbColors.ink),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: OrbColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        for (final exercise in exercises) ...[
          const SizedBox(height: OrbSpacing.sm),
          ExerciseCard(exercise: exercise, onTap: () => onOpen(exercise)),
        ],
      ],
    );
  }
}
