import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/tokens.dart';
import '../../data/habit/habit_repository.dart';
import '../../shared/copy.dart';
import '../../shared/pig_face.dart';

/// The "3 Habits left today" card on Home (PMG6-84).
///
/// - Shows "N Habits left today", or "All done for today" when every due
///   Habit is ticked.
/// - Pig D's face reacts to progress: curious when nothing is ticked,
///   joyful when some are, cheering (with sparkles) when all are. This is
///   Home only: the Habits tab itself has no pig moment (PMG6-82).
/// - Tapping it calls [onTap] (Home uses it to open the Habits tab).
/// - Hidden when the user has no Habits yet, or none are due today.
class HabitsLeftCard extends ConsumerWidget {
  const HabitsLeftCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasAnyHabit =
        (ref.watch(activeHabitsProvider).value ?? const <Habit>[]).isNotEmpty;
    final due = ref.watch(todayHabitsProvider).value ?? const <TodayHabit>[];
    if (!hasAnyHabit || due.isEmpty) return const SizedBox.shrink();

    final left = due.where((h) => !h.ticked).length;
    final pose = pigPoseForProgress(done: due.length - left, total: due.length);
    final label = left == 0
        ? HabitsCopy.allDoneToday
        : HabitsCopy.leftToday(left);
    final text = Theme.of(context).textTheme;
    final tint = Color.alphaBlend(
      pigFaceTint(pose).withAlpha(70),
      OrbColors.surface,
    );

    return Padding(
      padding: const EdgeInsets.only(top: OrbSpacing.lg),
      child: Material(
        color: tint,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(OrbRadii.lg + 8),
          side: const BorderSide(color: OrbColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: InkWell(
            key: const ValueKey('home-habits-left-card'),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbSpacing.md,
                  vertical: OrbSpacing.sm,
                ),
                child: Row(
                  children: [
                    PigFace(pose: pose, size: 44),
                    const SizedBox(width: OrbSpacing.md),
                    Expanded(
                      child: Text(
                        label,
                        style: text.titleMedium?.copyWith(color: OrbColors.ink),
                      ),
                    ),
                    if (left == 0) ...[
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 22,
                        color: OrbColors.primary,
                      ),
                      const SizedBox(width: OrbSpacing.sm),
                    ],
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: OrbColors.surface,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: OrbColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
