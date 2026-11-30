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

/// The Habits tab: today's due Habits grouped by time of day (PMG6-78).
///
/// Unticked Habits due today are grouped into Morning, Afternoon, Evening
/// and Anytime. The current part of the day starts open while the others
/// start collapsed and open on tap. Ticked Habits move into a collapsed
/// Done group.
class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key, this.onAdd, this.onHabitTap});

  /// Called when the user taps the Add button in the header.
  final VoidCallback? onAdd;

  /// Called when the user taps a Habit row.
  final ValueChanged<TodayHabit>? onHabitTap;

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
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

  @override
  Widget build(BuildContext context) {
    final habitsAsync = ref.watch(todayHabitsProvider);
    final habits = habitsAsync.value ?? const <TodayHabit>[];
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
              doneCount: doneHabits.length,
              totalCount: habits.length,
              onAdd: widget.onAdd ?? () {},
            ),
            const SizedBox(height: OrbSpacing.lg),
            if (habits.isEmpty)
              const _EmptyHabitsCard()
            else ...[
              for (final time in HabitTime.values)
                if (untickedByTime[time]!.isNotEmpty) ...[
                  _HabitGroupCard(
                    key: ValueKey('habits-group-${time.name}'),
                    headerKey: ValueKey('habits-group-header-${time.name}'),
                    title: HabitsCopy.timeName[time]!,
                    items: untickedByTime[time]!,
                    expanded: _expandedTimes.contains(time),
                    onToggle: () => _toggleTime(time),
                    onHabitTap: widget.onHabitTap,
                  ),
                  const SizedBox(height: OrbSpacing.md),
                ],
              if (doneHabits.isNotEmpty)
                _HabitGroupCard(
                  key: const ValueKey('habits-group-done'),
                  headerKey: const ValueKey('habits-group-header-done'),
                  title: HabitsCopy.doneGroup,
                  items: doneHabits,
                  expanded: _doneExpanded,
                  onToggle: _toggleDone,
                  onHabitTap: widget.onHabitTap,
                ),
            ],
            if (kDebugMode && habits.isEmpty) ...[
              const SizedBox(height: OrbSpacing.xxl),
              TextButton(
                onPressed: _seedExampleHabit,
                child: const Text('Add example habit (debug)'),
              ),
            ],
          ],
        ),
      ),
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
    this.onHabitTap,
  });

  final Key headerKey;
  final String title;
  final List<TodayHabit> items;
  final bool expanded;
  final VoidCallback onToggle;
  final ValueChanged<TodayHabit>? onHabitTap;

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
              _HabitRow(item: items[i], onTap: onHabitTap),
            ],
          ],
        ],
      ),
    );
  }
}

/// A single Habit row with a 48dp minimum touch target and TalkBack label.
class _HabitRow extends StatelessWidget {
  const _HabitRow({required this.item, this.onTap});

  final TodayHabit item;
  final ValueChanged<TodayHabit>? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ticked = item.ticked;
    return Semantics(
      button: true,
      label: HabitsCopy.rowSemantics(item.habit.title, ticked: ticked),
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('habit-row-${item.habit.id}'),
        onTap: () => onTap?.call(item),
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

class _EmptyHabitsCard extends StatelessWidget {
  const _EmptyHabitsCard();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(OrbSpacing.lg),
      decoration: BoxDecoration(
        color: OrbColors.surface,
        borderRadius: BorderRadius.circular(OrbRadii.lg),
        border: Border.all(color: OrbColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(HabitsCopy.emptyTitle, style: text.titleMedium),
          const SizedBox(height: OrbSpacing.xs),
          Text(
            HabitsCopy.emptyBody,
            style: text.bodyMedium?.copyWith(color: OrbColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
