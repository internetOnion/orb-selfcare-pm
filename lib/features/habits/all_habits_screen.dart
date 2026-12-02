import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/tokens.dart';
import '../../data/habit/all_habits.dart';
import '../../data/habit/habit.dart';
import '../../shared/copy.dart';
import '../../shared/habit_icon_data.dart';
import 'habit_repeat.dart';
import 'habit_routes.dart';

/// All Habits (#64): a "New Habit" button, then every active Habit with its
/// icon, repeat days and time of day under an "Active 5" heading. Paused
/// Habits get their own section once pausing exists (#66).
///
/// Opened from the Habits tab header and "See all Habits" on Home. A full
/// screen outside the tab shell, like Habit setup. Tapping a row opens Edit
/// until the Habit detail page exists.
class AllHabitsScreen extends ConsumerWidget {
  const AllHabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final all = ref.watch(allHabitsProvider).value;

    return Scaffold(
      appBar: AppBar(centerTitle: true, title: const Text(HabitsCopy.allTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            OrbSpacing.screen,
            OrbSpacing.sm,
            OrbSpacing.screen,
            OrbSpacing.xl,
          ),
          children: [
            OutlinedButton.icon(
              key: const ValueKey('all-habits-new-button'),
              onPressed: () => HabitRoutes.openAdd(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(OrbSizes.touchTarget),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text(HabitsCopy.newHabit),
            ),
            // Wait for storage, so the empty message never flashes.
            if (all != null) ...[
              const SizedBox(height: OrbSpacing.xl),
              _SectionHeading(
                key: const ValueKey('all-habits-active-heading'),
                title: HabitsCopy.activeSection,
                count: all.count,
              ),
              if (all.active.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: OrbSpacing.xs),
                  child: Text(
                    HabitsCopy.allEmpty,
                    key: const ValueKey('all-habits-empty'),
                    style: text.bodyLarge?.copyWith(color: OrbColors.ink),
                  ),
                )
              else
                _HabitListCard(habits: all.active, paused: false),
              if (all.paused.isNotEmpty) ...[
                const SizedBox(height: OrbSpacing.xl),
                _SectionHeading(
                  key: const ValueKey('all-habits-paused-heading'),
                  title: HabitsCopy.pausedSection,
                  count: all.paused.length,
                ),
                _HabitListCard(habits: all.paused, paused: true),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// "Active  5": a section name with a quiet count.
class _SectionHeading extends StatelessWidget {
  const _SectionHeading({super.key, required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(
        left: OrbSpacing.xs,
        bottom: OrbSpacing.sm,
      ),
      child: Semantics(
        container: true,
        header: true,
        label: HabitsCopy.allSectionSemantics(title, count),
        excludeSemantics: true,
        child: Wrap(
          spacing: OrbSpacing.sm,
          children: [
            Text(
              title,
              style: text.titleSmall?.copyWith(color: OrbColors.textSecondary),
            ),
            Text(
              '$count',
              style: text.titleSmall?.copyWith(color: OrbColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// One card holding a list of Habit rows, like the groups on the Habits tab.
class _HabitListCard extends StatelessWidget {
  const _HabitListCard({required this.habits, required this.paused});

  final List<Habit> habits;
  final bool paused;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: OrbColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OrbRadii.lg),
        side: const BorderSide(color: OrbColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < habits.length; i++) ...[
            if (i > 0) const Divider(indent: OrbSpacing.lg),
            _AllHabitRow(habit: habits[i], paused: paused),
          ],
        ],
      ),
    );
  }
}

/// A Habit's icon, name, and repeat days and time of day. The whole row is
/// one 48dp+ target that opens Edit.
class _AllHabitRow extends StatelessWidget {
  const _AllHabitRow({required this.habit, required this.paused});

  final Habit habit;
  final bool paused;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final detailStyle = text.bodyMedium?.copyWith(
      color: OrbColors.textSecondary,
    );
    void open() => HabitRoutes.openEdit(context, habit);

    return Semantics(
      button: true,
      label: HabitsCopy.allRowSemantics(
        habit.title,
        formatRepeatDays(habit.repeatDays, spoken: true),
        habit.time,
        paused: paused,
      ),
      excludeSemantics: true,
      // excludeSemantics drops the InkWell's own tap action, so pass it here.
      onTap: open,
      onTapHint: HabitsCopy.allRowTapHint,
      child: InkWell(
        key: ValueKey('all-habits-row-${habit.id}'),
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: OrbSizes.touchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OrbSpacing.lg,
              vertical: OrbSpacing.md,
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
                  child: Icon(
                    habitIconData(habit.icon),
                    size: OrbSizes.rowIcon,
                    color: paused ? OrbColors.textSecondary : OrbColors.primary,
                  ),
                ),
                const SizedBox(width: OrbSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.title,
                        style: text.bodyLarge?.copyWith(
                          color: paused
                              ? OrbColors.textSecondary
                              : OrbColors.ink,
                        ),
                      ),
                      const SizedBox(height: OrbSpacing.xs),
                      // A Wrap, so the time of day moves under the repeat
                      // days at large font sizes.
                      Wrap(
                        spacing: OrbSpacing.md,
                        runSpacing: OrbSpacing.xs,
                        children: [
                          _Detail(
                            icon: Icons.repeat_rounded,
                            text: formatRepeatDays(habit.repeatDays),
                            style: detailStyle,
                          ),
                          _Detail(
                            icon: Icons.schedule_rounded,
                            text: HabitsCopy.timeName[habit.time]!,
                            style: detailStyle,
                          ),
                        ],
                      ),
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
    );
  }
}

/// A small decorative icon and a short text, e.g. the repeat days.
class _Detail extends StatelessWidget {
  const _Detail({required this.icon, required this.text, required this.style});

  final IconData icon;
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: style?.fontSize,
          color: OrbColors.textMuted,
          applyTextScaling: true,
        ),
        const SizedBox(width: OrbSpacing.xs),
        Flexible(child: Text(text, style: style)),
      ],
    );
  }
}
