import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/tokens.dart';
import '../../data/check_in/check_in_repository.dart' show clockProvider;
import '../../data/habit/habit_repository.dart';
import '../../shared/copy.dart';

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

/// The Habits tab (replaces Quest): shows the "Habits" heading, live "X of Y"
/// count, and Add button. Today's grouped Habits list and tick/untick controls
/// live on Home in [HomeHabitsSection].
class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key, this.onAdd});

  /// Called when the user taps the Add button in the header.
  final VoidCallback? onAdd;

  Future<void> _seedExampleHabits(WidgetRef ref) async {
    const everyDay = {1, 2, 3, 4, 5, 6, 7};
    final repo = ref.read(habitRepositoryProvider);
    await repo.add(
      title: 'Drink water',
      time: HabitTime.morning,
      repeatDays: everyDay,
    );
    await repo.add(
      title: 'Take a short walk',
      time: HabitTime.afternoon,
      repeatDays: everyDay,
    );
    await repo.add(
      title: 'Read before bed',
      time: HabitTime.evening,
      repeatDays: everyDay,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(todayHabitsProvider).value ?? const <TodayHabit>[];
    final doneCount = habits.where((h) => h.ticked).length;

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
              doneCount: doneCount,
              totalCount: habits.length,
              onAdd: onAdd ?? () {},
            ),
            if (kDebugMode && habits.isEmpty) ...[
              const SizedBox(height: OrbSpacing.xxl),
              TextButton(
                onPressed: () => _seedExampleHabits(ref),
                child: const Text('Add 3 example habits (debug)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Interactive Today's Habits section shown on Home when Habits exist
/// (PMG6-81): lets the user tick (tap or swipe right with Undo snackbar) and
/// untick (tap in Done, today only) directly on Home.
class HomeHabitsSection extends ConsumerStatefulWidget {
  const HomeHabitsSection({super.key, this.onOpenHabits});

  /// Called when tapping the section header to open the Habits tab.
  final VoidCallback? onOpenHabits;

  @override
  ConsumerState<HomeHabitsSection> createState() => _HomeHabitsSectionState();
}

class _HomeHabitsSectionState extends ConsumerState<HomeHabitsSection> {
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

  Future<void> _tickHabit(TodayHabit item) async {
    final repo = ref.read(habitRepositoryProvider);
    await repo.tick(item.habit.id);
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
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
  }

  @override
  Widget build(BuildContext context) {
    final habits = ref.watch(todayHabitsProvider).value ?? const <TodayHabit>[];
    if (habits.isEmpty) return const SizedBox.shrink();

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

    final text = Theme.of(context).textTheme;
    return Column(
      key: const ValueKey('home-habits-card'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: widget.onOpenHabits,
          borderRadius: BorderRadius.circular(OrbRadii.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OrbSpacing.xs,
              vertical: OrbSpacing.xs,
            ),
            child: Row(
              children: [
                Text(
                  HomeCopy.habitsLabel,
                  style: text.titleSmall?.copyWith(
                    color: OrbColors.textSecondary,
                  ),
                ),
                const SizedBox(width: OrbSpacing.sm),
                Text(
                  HomeCopy.habitsProgress(doneHabits.length, habits.length),
                  key: const ValueKey('home-habits-count'),
                  style: text.bodySmall?.copyWith(
                    color: OrbColors.textSecondary,
                  ),
                ),
                const Spacer(),
                if (widget.onOpenHabits != null)
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: OrbColors.textMuted,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: OrbSpacing.sm),
        for (final time in HabitTime.values)
          if (untickedByTime[time]!.isNotEmpty) ...[
            _HabitGroupCard(
              key: ValueKey('home-habits-group-${time.name}'),
              headerKey: ValueKey('home-habits-group-header-${time.name}'),
              title: HabitsCopy.timeName[time]!,
              items: untickedByTime[time]!,
              expanded: _expandedTimes.contains(time),
              onToggle: () => _toggleTime(time),
              onHabitTap: _tickHabit,
              onHabitSwipeRight: _tickHabit,
            ),
            const SizedBox(height: OrbSpacing.sm),
          ],
        if (doneHabits.isNotEmpty)
          _HabitGroupCard(
            key: const ValueKey('home-habits-group-done'),
            headerKey: const ValueKey('home-habits-group-header-done'),
            title: HabitsCopy.doneGroup,
            items: doneHabits,
            expanded: _doneExpanded,
            onToggle: _toggleDone,
            onHabitTap: _untickHabit,
          ),
      ],
    );
  }
}

/// "Habits" heading with a quiet "2 of 5" count next to it, plus an Add button.
class _Header extends StatelessWidget {
  const _Header({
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
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Semantics(
                header: true,
                child: Text(
                  HabitsCopy.title,
                  style: text.headlineMedium?.copyWith(color: OrbColors.ink),
                ),
              ),
              const SizedBox(width: OrbSpacing.md),
              Text(
                HabitsCopy.progress(doneCount, totalCount),
                key: const ValueKey('habits-count'),
                style: text.bodyMedium?.copyWith(
                  color: OrbColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        IconButton.filled(
          key: const ValueKey('habits-add-button'),
          onPressed: onAdd,
          tooltip: HabitsCopy.add,
          style: IconButton.styleFrom(
            backgroundColor: OrbColors.primary,
            foregroundColor: OrbColors.surface,
            fixedSize: const Size.square(48),
          ),
          icon: const Icon(Icons.add_rounded, size: 24),
        ),
      ],
    );
  }
}

/// A collapsible card for a time-of-day group or the Done group.
class _HabitGroupCard extends StatelessWidget {
  const _HabitGroupCard({
    super.key,
    required this.headerKey,
    required this.title,
    required this.items,
    required this.expanded,
    required this.onToggle,
    required this.onHabitTap,
    this.onHabitSwipeRight,
  });

  final Key headerKey;
  final String title;
  final List<TodayHabit> items;
  final bool expanded;
  final VoidCallback onToggle;
  final Future<void> Function(TodayHabit) onHabitTap;
  final Future<void> Function(TodayHabit)? onHabitSwipeRight;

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
      child: Column(
        children: [
          Semantics(
            button: true,
            expanded: expanded,
            child: InkWell(
              key: headerKey,
              onTap: onToggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: OrbSpacing.lg,
                    vertical: OrbSpacing.md,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: text.titleMedium?.copyWith(
                            color: OrbColors.ink,
                          ),
                        ),
                      ),
                      Text(
                        '${items.length}',
                        style: text.bodyMedium?.copyWith(
                          color: OrbColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: OrbSpacing.xs),
                      Icon(
                        expanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: OrbColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(),
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const Divider(indent: OrbSpacing.lg),
              _HabitRow(
                item: items[i],
                onTap: onHabitTap,
                onSwipeRight: onHabitSwipeRight,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// A single Habit row with a 48dp minimum touch target and TalkBack label.
///
/// Unticked rows also support swiping right to tick (PMG6-81). There is no
/// swipe left because Orb has no Skip or Move.
class _HabitRow extends StatelessWidget {
  const _HabitRow({
    required this.item,
    required this.onTap,
    this.onSwipeRight,
  });

  final TodayHabit item;
  final Future<void> Function(TodayHabit) onTap;
  final Future<void> Function(TodayHabit)? onSwipeRight;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ticked = item.ticked;
    final row = Semantics(
      button: true,
      label: HabitsCopy.rowSemantics(item.habit.title, ticked: ticked),
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('habit-row-${item.habit.id}'),
        onTap: () => onTap(item),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OrbSpacing.lg,
              vertical: OrbSpacing.md,
            ),
            child: Row(
              children: [
                _TickIndicator(ticked: ticked),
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
        color: OrbColors.mist,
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

class _TickIndicator extends StatelessWidget {
  const _TickIndicator({required this.ticked});

  final bool ticked;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: ticked ? OrbColors.primary : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: ticked ? OrbColors.primary : OrbColors.soft,
          width: 2,
        ),
      ),
      child: ticked
          ? const Icon(Icons.check_rounded, size: 16, color: OrbColors.surface)
          : null,
    );
  }
}
