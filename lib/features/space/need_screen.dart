import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/tokens.dart';
import '../../data/exercise/exercise_catalogue.dart';
import '../../data/exercise/need.dart';
import '../../shared/copy.dart';
import 'exercise_card.dart';
import '../../shared/need_icon.dart';
import 'space_routes.dart';

/// A Need's page (#43): its name, a short description of what its
/// Exercises are for, and its Exercise cards. Opened from the Need's
/// heading on Space.
class NeedScreen extends ConsumerWidget {
  const NeedScreen({super.key, required this.need});

  final Need need;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercises = ref.watch(exerciseCatalogueProvider).forNeed(need);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            OrbSpacing.screen,
            OrbSpacing.sm,
            OrbSpacing.screen,
            OrbSpacing.xl,
          ),
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(OrbSpacing.md),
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
                  child: Semantics(
                    header: true,
                    child: Text(
                      NeedCopy.name(need),
                      style: text.headlineMedium?.copyWith(
                        color: OrbColors.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: OrbSpacing.md),
            Text(
              NeedCopy.description(need),
              style: text.bodyLarge?.copyWith(color: OrbColors.textSecondary),
            ),
            for (final exercise in exercises) ...[
              const SizedBox(height: OrbSpacing.md),
              ExerciseCard(
                exercise: exercise,
                onTap: () => SpaceRoutes.openExercise(context, exercise.id),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
