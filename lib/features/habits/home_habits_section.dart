import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/tokens.dart';
import '../../data/habit/habit_repository.dart';
import '../../shared/copy.dart';
import 'habit_routes.dart';
import 'habits_screen.dart';

/// Today's Habits on Home (#63), replacing the "Habits left today" card.
///
/// - A "Habits" heading with a quiet "2 of 5" count and an Add button.
/// - Below it, the same [TodayHabitsList] as the Habits tab: today's due
///   Habits grouped by time of day with the current part of the day open,
///   tick and untick with the same Undo snackbar, "All done for today", and
///   the "Start small" invite with its own Add button when there are no
///   Habits. Ticking here and on the Habits tab is the same code.
///
/// The heading's Add button is hidden while "Start small" shows, so there is
/// only one Add button at a time. Below the list, a "See all Habits" link
/// opens All Habits (#64) once the User has a Habit.
class HomeHabitsSection extends ConsumerWidget {
  const HomeHabitsSection({super.key, this.onAdd});

  /// Called by both Add buttons. Defaults to opening
  /// [HabitRoutes.openAdd].
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(todayHabitProgressProvider);
    final hasAnyHabit = ref.watch(activeHabitsProvider).value?.isNotEmpty;
    final openAdd = onAdd ?? () => HabitRoutes.openAdd(context);

    return Column(
      key: const ValueKey('home-habits'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(
          progress: progress,
          onAdd: hasAnyHabit == true ? openAdd : null,
        ),
        const SizedBox(height: OrbSpacing.sm),
        TodayHabitsList(onAdd: openAdd),
        if (hasAnyHabit == true)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              key: const ValueKey('home-habits-see-all'),
              onPressed: () => HabitRoutes.openAll(context),
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  OrbSizes.touchTarget,
                  OrbSizes.touchTarget,
                ),
              ),
              child: const Text(HabitsCopy.seeAll),
            ),
          ),
      ],
    );
  }
}

/// "Habits  2 of 5" on the left, like Home's "Today" label, and a quiet
/// outlined Add button on the right, so the Check in button stays the main
/// action on Home.
class _Heading extends StatelessWidget {
  const _Heading({required this.progress, required this.onAdd});

  final HabitProgress progress;

  /// Null hides the button.
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final showCount = progress.total > 0;
    return ConstrainedBox(
      // Keeps the heading the same height with or without the button.
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: OrbSpacing.xs),
              child: Semantics(
                container: true,
                header: true,
                label: showCount
                    ? HabitsCopy.homeHeadingSemantics(
                        progress.done,
                        progress.total,
                      )
                    : HabitsCopy.title,
                excludeSemantics: true,
                // One Text, so the count wraps under the heading at large
                // font sizes instead of overflowing.
                child: Text.rich(
                  TextSpan(
                    text: HabitsCopy.title,
                    style: text.titleSmall?.copyWith(
                      color: OrbColors.textSecondary,
                    ),
                    children: [
                      if (showCount) ...[
                        const WidgetSpan(child: SizedBox(width: OrbSpacing.md)),
                        TextSpan(
                          text: HabitsCopy.progress(
                            progress.done,
                            progress.total,
                          ),
                          style: text.bodyMedium?.copyWith(
                            color: OrbColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                  key: const ValueKey('home-habits-heading'),
                ),
              ),
            ),
          ),
          if (onAdd != null)
            IconButton.outlined(
              key: const ValueKey('home-habits-add-button'),
              onPressed: onAdd,
              tooltip: HabitsCopy.add,
              style: IconButton.styleFrom(
                side: const BorderSide(color: OrbColors.border),
                foregroundColor: OrbColors.primary,
                fixedSize: const Size.square(48),
              ),
              icon: const Icon(Icons.add_rounded, size: 24),
            ),
        ],
      ),
    );
  }
}
