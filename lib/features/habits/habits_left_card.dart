import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/tokens.dart';
import '../../data/habit/habit_repository.dart';
import '../../shared/copy.dart';

/// The "3 Habits left today" card on Home (PMG6-84).
///
/// - Shows "N Habits left today", or "All done for today" when every due
///   Habit is ticked.
/// - Tapping it calls [onTap] (Home uses it to jump to the Habits card).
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
    final label = left == 0
        ? HabitsCopy.allDoneToday
        : HabitsCopy.leftToday(left);
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(top: OrbSpacing.lg),
      child: Material(
        color: OrbColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(OrbRadii.lg),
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
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbSpacing.lg,
                  vertical: OrbSpacing.md,
                ),
                child: Row(
                  children: [
                    Icon(
                      left == 0
                          ? Icons.check_circle_outline_rounded
                          : Icons.checklist_rounded,
                      color: OrbColors.primary,
                    ),
                    const SizedBox(width: OrbSpacing.md),
                    Expanded(
                      child: Text(
                        label,
                        style: text.titleMedium?.copyWith(
                          color: OrbColors.ink,
                        ),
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
        ),
      ),
    );
  }
}