import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/tokens.dart';
import '../../data/check_in/check_in_repository.dart' show clockProvider;
import '../../data/habit/habit_repository.dart';
import '../../shared/copy.dart';
import 'habit_routes.dart';
import 'habit_row_actions.dart';

/// Which part of the day [moment] falls in, using local time.
///
/// - Morning: 00:00–11:59
/// - Afternoon: 12:00–16:59
/// - Evening: 17:00–23:59
///
/// [HabitTime.anytime] is never the current part of the day, so it starts
/// collapsed and opens on tap.
HabitTime currentHabitTime(DateTime moment) {
  final hour = moment.toLocal().hour;
  if (hour < 12) return HabitTime.morning;
  if (hour < 17) return HabitTime.afternoon;
  return HabitTime.evening;
}

/// The "Today's Habits" card on Home (PMG6-78, PMG6-81), based on the Figma
/// Home design (`1073:7743`).
///
/// - Shows only Habits due today, grouped into Morning, Afternoon, Evening
///   and Anytime. The current part of the day starts open; others start
///   collapsed and open on tap.
/// - Displays a quiet "2 of 5" count next to the heading, plus an Add button.
/// - Tapping or swiping right on an unticked Habit ticks it, moves it into a
///   collapsed Done group, and shows a 4-second "Nice, done" snackbar with
///   Undo. There is no swipe left (no Skip or Move).
/// - Tapping a Habit in Done unticks it for today only.
/// - Every row has at least a 48dp touch target and a TalkBack label.
class TodaysHabitsCard extends ConsumerStatefulWidget {
  const TodaysHabitsCard({
    super.key,
    this.onAdd,
    this.onHabitTap,
    this.onHabitLongPress,
  });

  /// Called when the user taps the Add button in the card header.
  /// Defaults to opening [HabitRoutes.openAdd].
  final VoidCallback? onAdd;

  /// Optional callback invoked after a Habit row is ticked or unticked.
  final ValueChanged<TodayHabit>? onHabitTap;

  /// Optional override for long-pressing a Habit row.
  /// Defaults to opening [showHabitRowMenu] with Edit and Delete actions.
  final ValueChanged<TodayHabit>? onHabitLongPress;

  @override
  ConsumerState<TodaysHabitsCard> createState() => _TodaysHabitsCardState();
}

class _TodaysHabitsCardState extends ConsumerState<TodaysHabitsCard> {
  late Set<HabitTime> _expandedTimes;
  bool _doneExpanded = false;

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider)();
    _expandedTimes = {currentHabitTime(now)};
  }

  void _toggleTime(HabitTime time) {
    setState(() {
      if (!_expandedTimes.remove(time)) {
        _expandedTimes.add(time);
      }
    });
  }

  void _toggleDone() {
    setState(() => _doneExpanded = !_doneExpanded);
  }

  Future<void> _seedExampleHabit() async {
    final now = ref.read(clockProvider)();
    await ref.read(habitRepositoryProvider).add(
      title: 'Drink water',
      time: currentHabitTime(now),
      repeatDays: const {1, 2, 3, 4, 5, 6, 7},
    );
  }

  Future<void> _tickHabit(TodayHabit item) async {
    final repo = ref.read(habitRepositoryProvider);
    await repo.tick(item.habit.id);
    widget.onHabitTap?.call(item);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: const Text(HabitsCopy.tickedSnackbar),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: HabitsCopy.undo,
          onPressed: () {
            repo.untick(item.habit.id);
          },
        ),
      ),
    );
  }

  Future<void> _untickHabit(TodayHabit item) async {
    await ref.read(habitRepositoryProvider).untick(item.habit.id);
    widget.onHabitTap?.call(item);
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
  }

  Future<void> _handleLongPress(TodayHabit item) async {
    final override = widget.onHabitLongPress;
    if (override != null) {
      override(item);
      return;
    }
    await showHabitRowMenu(
      context,
      habit: item.habit,
      onEdit: () {
        if (!mounted) return;
        HabitRoutes.openEdit(context, item.habit);
      },
      onDelete: () => _deleteHabit(item.habit),
    );
  }

  Future<void> _deleteHabit(Habit habit) async {
    final confirmed = await confirmDeleteHabit(context, habit);
    if (!confirmed || !mounted) return;
    try {
      await ref.read(habitRepositoryProvider).archive(habit.id);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'habits',
          context: ErrorDescription('while deleting Habit ${habit.id}'),
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text(HabitSetupCopy.saveFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final habits = ref.watch(todayHabitsProvider).value ?? const <TodayHabit>[];
    final hasAnyHabit =
        (ref.watch(activeHabitsProvider).value ?? const <Habit>[]).isNotEmpty;
    final untickedByTime = <HabitTime, List<TodayHabit>>{
      for (final time in HabitTime.values) time: [],
    };
    final doneHabits = <TodayHabit>[];

    for (final item in habits) {
      if (item.ticked) {
        doneHabits.add(item);
      } else {
        untickedByTime[item.habit.time]!.add(item);
      }
    }

    return Material(
      key: const ValueKey('home-habits-card'),
      color: OrbColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OrbRadii.lg),
        side: const BorderSide(color: OrbColors.border, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          OrbSpacing.lg,
          OrbSpacing.md,
          OrbSpacing.lg,
          OrbSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardHeader(
              doneCount: doneHabits.length,
              totalCount: habits.length,
              onAdd: widget.onAdd ?? () => HabitRoutes.openAdd(context),
            ),
            if (habits.isEmpty) ...[
              const SizedBox(height: OrbSpacing.xs),
              _EmptyHabitsBody(
                hasAnyHabit: hasAnyHabit,
                onAdd: widget.onAdd ?? () => HabitRoutes.openAdd(context),
                onSeedExample: kDebugMode ? _seedExampleHabit : null,
              ),
            ] else ...[
              if (doneHabits.length == habits.length)
                const _KindLine(
                  key: ValueKey('habits-all-done'),
                  text: HabitsCopy.allDoneToday,
                ),
              for (final time in HabitTime.values)
                if (untickedByTime[time]!.isNotEmpty)
                  _HabitGroupSection(
                    key: ValueKey('habits-group-${time.name}'),
                    headerKey: ValueKey('habits-group-header-${time.name}'),
                    title: HabitsCopy.timeName[time]!,
                    items: untickedByTime[time]!,
                    expanded: _expandedTimes.contains(time),
                    onToggle: () => _toggleTime(time),
                    onHabitTap: _tickHabit,
                    onHabitSwipeRight: _tickHabit,
                    onHabitLongPress: _handleLongPress,
                  ),
              if (doneHabits.isNotEmpty)
                _HabitGroupSection(
                  key: const ValueKey('habits-group-done'),
                  headerKey: const ValueKey('habits-group-header-done'),
                  title: HabitsCopy.doneGroup,
                  items: doneHabits,
                  expanded: _doneExpanded,
                  onToggle: _toggleDone,
                  onHabitTap: _untickHabit,
                  onHabitLongPress: _handleLongPress,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Today's Habits", quiet "2 of 5" count, and the "+ Add" button.
class _CardHeader extends StatelessWidget {
  const _CardHeader({
    required this.doneCount,
    required this.totalCount,
    required this.onAdd,
  });

  final int doneCount;
  final int totalCount;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              HabitsCopy.title,
              style: text.titleLarge?.copyWith(color: OrbColors.ink),
            ),
          ),
        ),
        const SizedBox(width: OrbSpacing.sm),
        Text(
          HabitsCopy.progress(doneCount, totalCount),
          key: const ValueKey('habits-count'),
          style: text.titleSmall?.copyWith(color: OrbColors.textSecondary),
        ),
        const SizedBox(width: OrbSpacing.sm),
        Semantics(
          button: true,
          label: HabitsCopy.addTooltip,
          excludeSemantics: true,
          child: InkWell(
            key: const ValueKey('habits-add-button'),
            onTap: onAdd,
            borderRadius: BorderRadius.circular(OrbRadii.pill),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Padding(
                padding: const EdgeInsets.only(left: OrbSpacing.xs),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: OrbColors.soft,
                          width: 1.25,
                        ),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        size: 18,
                        color: OrbColors.ink,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      HabitsCopy.add,
                      style: text.titleSmall?.copyWith(color: OrbColors.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A collapsible section inside the Today's Habits card: header + Habit rows.
class _HabitGroupSection extends StatelessWidget {
  const _HabitGroupSection({
    super.key,
    required this.headerKey,
    required this.title,
    required this.items,
    required this.expanded,
    required this.onToggle,
    required this.onHabitTap,
    required this.onHabitLongPress,
    this.onHabitSwipeRight,
  });

  final Key headerKey;
  final String title;
  final List<TodayHabit> items;
  final bool expanded;
  final VoidCallback onToggle;
  final Future<void> Function(TodayHabit) onHabitTap;
  final Future<void> Function(TodayHabit) onHabitLongPress;
  final Future<void> Function(TodayHabit)? onHabitSwipeRight;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          expanded: expanded,
          child: InkWell(
            key: headerKey,
            onTap: onToggle,
            borderRadius: BorderRadius.circular(OrbRadii.sm),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Text(
                    title,
                    style: text.titleSmall?.copyWith(
                      color: OrbColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${items.length}',
                    style: text.titleSmall?.copyWith(
                      color: OrbColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.chevron_right_rounded,
                    size: 20,
                    color: OrbColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (expanded)
          for (final item in items)
            _HabitRow(
              item: item,
              onTap: onHabitTap,
              onLongPress: onHabitLongPress,
              onSwipeRight: onHabitSwipeRight,
            ),
      ],
    );
  }
}

/// A single Habit row matching Figma's Habit / Item (`1198:13039`):
/// 44dp circular icon tile on the left, Habit title, and a 48dp rounded-square
/// checkbox on the right.
///
/// Every row has at least a 48dp touch target and a TalkBack label. Unticked
/// rows also support swiping right to tick; there is no swipe left.
class _HabitRow extends StatelessWidget {
  const _HabitRow({
    required this.item,
    required this.onTap,
    required this.onLongPress,
    this.onSwipeRight,
  });

  final TodayHabit item;
  final Future<void> Function(TodayHabit) onTap;
  final Future<void> Function(TodayHabit) onLongPress;
  final Future<void> Function(TodayHabit)? onSwipeRight;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ticked = item.ticked;
    final row = Semantics(
      button: true,
      label: HabitsCopy.rowSemantics(item.habit.title, ticked: ticked),
      onLongPress: () => onLongPress(item),
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('habit-row-${item.habit.id}'),
        onTap: () => onTap(item),
        onLongPress: () => onLongPress(item),
        borderRadius: BorderRadius.circular(OrbRadii.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                _HabitTile(time: item.habit.time, ticked: ticked),
                const SizedBox(width: OrbSpacing.md),
                Expanded(
                  child: Text(
                    item.habit.title,
                    style: text.bodyLarge?.copyWith(
                      color: ticked ? OrbColors.textSecondary : OrbColors.ink,
                      decoration: ticked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                _HabitCheckbox(ticked: ticked),
              ],
            ),
          ),
        ),
      ),
    );

    if (ticked || onSwipeRight == null) return row;

    return Dismissible(
      key: ValueKey('habit-dismiss-${item.habit.id}'),
      direction: DismissDirection.startToEnd,
      dismissThresholds: const {DismissDirection.startToEnd: 0.3},
      background: Container(
        decoration: BoxDecoration(
          color: OrbColors.mist,
          borderRadius: BorderRadius.circular(OrbRadii.md),
        ),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: OrbSpacing.lg),
        child: const Icon(Icons.check_rounded, color: OrbColors.primary),
      ),
      confirmDismiss: (_) async {
        await onSwipeRight!(item);
        return false;
      },
      child: row,
    );
  }
}

/// The 44×44 circular icon tile on the left of each Habit row.
class _HabitTile extends StatelessWidget {
  const _HabitTile({required this.time, required this.ticked});

  final HabitTime time;
  final bool ticked;

  @override
  Widget build(BuildContext context) {
    final (Color fill, IconData icon) = switch (time) {
      HabitTime.morning => (Mood.excited.color, Icons.wb_sunny_outlined),
      HabitTime.afternoon => (Mood.peaceful.color, Icons.light_mode_outlined),
      HabitTime.evening => (Mood.sleepy.color, Icons.nights_stay_outlined),
      HabitTime.anytime => (OrbColors.mist, Icons.spa_outlined),
    };
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: ticked ? OrbColors.mist : fill,
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: 22,
        color: ticked ? OrbColors.textSecondary : OrbColors.ink,
      ),
    );
  }
}

/// The 48×48 touch-target wrapper around the 26×26 rounded-square checkbox,
/// matching Figma's HabitCheckbox (`1198:12986`).
class _HabitCheckbox extends StatelessWidget {
  const _HabitCheckbox({required this.ticked});

  final bool ticked;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Center(
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: ticked ? OrbColors.primary : OrbColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: ticked
                ? null
                : Border.all(color: OrbColors.ink, width: 1.25),
          ),
          child: ticked
              ? const Icon(
                  Icons.check_rounded,
                  size: 18,
                  color: OrbColors.surface,
                )
              : null,
        ),
      ),
    );
  }
}

/// A short, quiet, kind line inside the card.
class _KindLine extends StatelessWidget {
  const _KindLine({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: OrbSpacing.xs, bottom: OrbSpacing.sm),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(color: OrbColors.ink),
      ),
    );
  }
}

/// What the card says when nothing is due today:
/// - no Habits at all: a kind line and an Add button
/// - Habits exist, none due today: "Nothing due today"
class _EmptyHabitsBody extends StatelessWidget {
  const _EmptyHabitsBody({
    required this.hasAnyHabit,
    required this.onAdd,
    this.onSeedExample,
  });

  final bool hasAnyHabit;
  final VoidCallback onAdd;
  final VoidCallback? onSeedExample;

  @override
  Widget build(BuildContext context) {
    if (hasAnyHabit) {
      return const _KindLine(
        key: ValueKey('habits-nothing-due'),
        text: HabitsCopy.nothingDue,
      );
    }
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: OrbSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            HabitsCopy.startSmall,
            key: const ValueKey('habits-start-small'),
            style: text.bodyMedium?.copyWith(color: OrbColors.ink),
          ),
          const SizedBox(height: OrbSpacing.sm),
          FilledButton.icon(
            key: const ValueKey('habits-empty-add-button'),
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text(HabitsCopy.add),
          ),
          if (onSeedExample != null)
            TextButton(
              onPressed: onSeedExample,
              child: const Text('Add example habit (debug)'),
            ),
        ],
      ),
    );
  }
}