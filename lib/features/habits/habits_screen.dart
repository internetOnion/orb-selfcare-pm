import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/tokens.dart';
import '../../data/check_in/check_in_repository.dart' show clockProvider;
import '../../data/habit/habit_repository.dart';
import '../../shared/copy.dart';
import '../../shared/habit_icon_data.dart';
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

/// When the part of the day after [moment]'s starts: 12:00, 17:00 or the
/// next midnight.
DateTime _nextHabitTimeStart(DateTime moment) {
  final local = moment.toLocal();
  final day = DateTime(local.year, local.month, local.day);
  for (final hour in const [12, 17]) {
    final start = day.add(Duration(hours: hour));
    if (local.isBefore(start)) return start;
  }
  return DateTime(local.year, local.month, local.day + 1);
}

/// The current part of the day, from [clockProvider] (#63).
///
/// Moves on by itself at 12:00, 17:00 and midnight, and checks again when
/// the app comes back to the foreground. Listeners only hear about it when
/// the part of the day actually changes, so the Habits list can open the new
/// part of the day without undoing groups the user opened.
final currentHabitTimeProvider = Provider<HabitTime>((ref) {
  final now = ref.watch(clockProvider)();
  final timer = Timer(
    _nextHabitTimeStart(now).difference(now),
    ref.invalidateSelf,
  );
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(() {
    timer.cancel();
    lifecycle.dispose();
  });
  return currentHabitTime(now);
});

/// The Habits tab (PMG6-78, PMG6-81), replacing Quest.
///
/// - A "Habits" heading with a quiet "2 of 5" count and an Add button.
/// - Today's due Habits grouped Morning, Afternoon, Evening and Anytime, with
///   ticked ones in a collapsed Done group: see [TodayHabitsList].
class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key, this.onAdd});

  /// Called when the user taps the Add button in the header. Defaults to
  /// opening [HabitRoutes.openAdd] (PMG6-79).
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
    final progress = ref.watch(todayHabitProgressProvider);
    final openAdd = onAdd ?? () => HabitRoutes.openAdd(context);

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
              doneCount: progress.done,
              totalCount: progress.total,
              onAdd: openAdd,
              onSeeAll: () => HabitRoutes.openAll(context),
            ),
            const SizedBox(height: OrbSpacing.lg),
            TodayHabitsList(onAdd: openAdd),
            if (kDebugMode && progress.total == 0) ...[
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

/// Today's due Habits on the Habits tab (PMG6-78, PMG6-81) and on Home (#63).
///
/// - Grouped Morning, Afternoon, Evening and Anytime. The current part of the
///   day starts open; the others start collapsed and open on tap.
/// - Tapping or swiping right on an unticked Habit ticks it, moves it into a
///   collapsed Done group, and shows a 4-second "Nice, done" snackbar with
///   Undo. There is no swipe left (no Skip or Move).
/// - Tapping a Habit in Done unticks it for today only.
/// - Each row has a visible menu button for Edit and Delete (PMG6-80);
///   long-press opens the same menu as a shortcut.
/// - Kind messages (PMG6-82): with no Habits at all, a "Start small" line and
///   an Add button; with Habits but none due today, "Nothing due today"; when
///   every due Habit is ticked, "All done for today" above the Done group.
///   No pig moment.
class TodayHabitsList extends ConsumerStatefulWidget {
  const TodayHabitsList({super.key, required this.onAdd});

  /// Opens Add a Habit, for the Add button in the no-Habits message.
  final VoidCallback onAdd;

  @override
  ConsumerState<TodayHabitsList> createState() => _TodayHabitsListState();
}

class _TodayHabitsListState extends ConsumerState<TodayHabitsList>
    with AutomaticKeepAliveClientMixin {
  late Set<HabitTime> _expandedTimes;
  bool _doneExpanded = false;

  // Home and the Habits tab hold this list in a ListView, which would
  // otherwise drop it, and the groups the user opened, once it scrolls far
  // out of view.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _expandedTimes = {ref.read(currentHabitTimeProvider)};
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
    final day = await repo.tick(item.habit.id);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: const Text(HabitsCopy.tickedSnackbar),
        duration: const Duration(seconds: 4),
        // An action makes a snackbar persist by default. Time out unless
        // TalkBack or accessible navigation is on, so it stays long enough.
        persist: MediaQuery.accessibleNavigationOf(context),
        action: SnackBarAction(
          label: HabitsCopy.undo,
          onPressed: () {
            // The tick's own day, so an Undo after midnight still works.
            repo.untick(item.habit.id, day: day);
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

  Future<void> _openRowMenu(TodayHabit item) async {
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
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(const SnackBar(content: Text(HabitSetupCopy.saveFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // Home stays alive for hours, so open the new part of the day when it
    // starts. Groups opened by hand stay open until then.
    ref.listen<HabitTime>(currentHabitTimeProvider, (previous, next) {
      if (previous != next) setState(() => _expandedTimes = {next});
    });
    final habits = ref.watch(todayHabitsProvider).value ?? const <TodayHabit>[];
    if (habits.isEmpty) {
      final active = ref.watch(activeHabitsProvider);
      // Wait for storage before choosing a message, so "Start small" never
      // flashes for someone who has Habits.
      if (!active.hasValue) return const SizedBox.shrink();
      if (active.value!.isNotEmpty) {
        return const _KindLine(
          key: ValueKey('habits-nothing-due'),
          text: HabitsCopy.nothingDue,
        );
      }
      return _StartSmall(onAdd: widget.onAdd);
    }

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

    return Column(
      key: const ValueKey('habits-list'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final time in HabitTime.values)
          if (untickedByTime[time]!.isNotEmpty) ...[
            _HabitGroupCard(
              key: ValueKey('habits-group-${time.name}'),
              headerKey: ValueKey('habits-group-header-${time.name}'),
              title: HabitsCopy.timeName[time]!,
              items: untickedByTime[time]!,
              expanded: _expandedTimes.contains(time),
              onToggle: () => _toggleTime(time),
              onHabitTap: _tickHabit,
              onHabitSwipeRight: _tickHabit,
              onHabitOpenMenu: _openRowMenu,
            ),
            const SizedBox(height: OrbSpacing.sm),
          ],
        if (doneHabits.length == habits.length)
          const _KindLine(
            key: ValueKey('habits-all-done'),
            text: HabitsCopy.allDoneToday,
          ),
        if (doneHabits.isNotEmpty)
          _HabitGroupCard(
            key: const ValueKey('habits-group-done'),
            headerKey: const ValueKey('habits-group-header-done'),
            title: HabitsCopy.doneGroup,
            items: doneHabits,
            expanded: _doneExpanded,
            onToggle: _toggleDone,
            onHabitTap: _untickHabit,
            onHabitOpenMenu: _openRowMenu,
          ),
      ],
    );
  }
}

/// A short, quiet, kind line in the list (PMG6-82).
class _KindLine extends StatelessWidget {
  const _KindLine({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: OrbSpacing.sm),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(color: OrbColors.ink),
      ),
    );
  }
}

/// What the list shows when the user has no Habits yet (PMG6-82).
class _StartSmall extends StatelessWidget {
  const _StartSmall({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      key: const ValueKey('habits-start-small'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          HabitsCopy.startSmall,
          style: text.bodyLarge?.copyWith(color: OrbColors.ink),
        ),
        const SizedBox(height: OrbSpacing.md),
        FilledButton.icon(
          key: const ValueKey('habits-empty-add-button'),
          onPressed: onAdd,
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          icon: const Icon(Icons.add_rounded),
          label: const Text(HabitsCopy.add),
        ),
      ],
    );
  }
}

/// "Habits" heading with a quiet "2 of 5" count next to it, plus All Habits
/// (#64) and Add buttons.
class _Header extends StatelessWidget {
  const _Header({
    required this.doneCount,
    required this.totalCount,
    required this.onAdd,
    required this.onSeeAll,
  });

  final int doneCount;
  final int totalCount;
  final VoidCallback onAdd;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          // One Text.rich with the count as a baseline-aligned placeholder,
          // so "2 of 5" sits on the heading's baseline and moves under it
          // when the two header buttons and large font sizes leave too
          // little room.
          child: Semantics(
            header: true,
            child: Text.rich(
              TextSpan(
                text: HabitsCopy.title,
                style: text.headlineMedium?.copyWith(color: OrbColors.ink),
                children: [
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: OrbSpacing.md,
                      ),
                      child: Text(
                        HabitsCopy.progress(doneCount, totalCount),
                        key: const ValueKey('habits-count'),
                        style: text.bodyMedium?.copyWith(
                          color: OrbColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton.outlined(
          key: const ValueKey('habits-see-all-button'),
          onPressed: onSeeAll,
          tooltip: HabitsCopy.seeAll,
          style: IconButton.styleFrom(
            side: const BorderSide(color: OrbColors.border),
            foregroundColor: OrbColors.primary,
            fixedSize: const Size.square(OrbSizes.touchTarget),
          ),
          icon: const Icon(Icons.format_list_bulleted_rounded),
        ),
        const SizedBox(width: OrbSpacing.sm),
        IconButton.filled(
          key: const ValueKey('habits-add-button'),
          onPressed: onAdd,
          tooltip: HabitsCopy.add,
          style: IconButton.styleFrom(
            backgroundColor: OrbColors.primary,
            foregroundColor: OrbColors.surface,
            fixedSize: const Size.square(OrbSizes.touchTarget),
          ),
          icon: const Icon(Icons.add_rounded),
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
    required this.onHabitOpenMenu,
    this.onHabitSwipeRight,
  });

  final Key headerKey;
  final String title;
  final List<TodayHabit> items;
  final bool expanded;
  final VoidCallback onToggle;
  final Future<void> Function(TodayHabit) onHabitTap;
  final Future<void> Function(TodayHabit)? onHabitSwipeRight;
  final Future<void> Function(TodayHabit) onHabitOpenMenu;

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
            container: true,
            button: true,
            expanded: expanded,
            // Flutter's Android bridge drops the expanded flag, so the state
            // is also in the label.
            label: HabitsCopy.groupSemantics(
              title,
              items.length,
              expanded: expanded,
            ),
            excludeSemantics: true,
            onTap: onToggle,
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
                onOpenMenu: onHabitOpenMenu,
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
    required this.onOpenMenu,
    this.onSwipeRight,
  });

  final TodayHabit item;
  final Future<void> Function(TodayHabit) onTap;
  final Future<void> Function(TodayHabit) onOpenMenu;
  final Future<void> Function(TodayHabit)? onSwipeRight;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ticked = item.ticked;
    final row = Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: HabitsCopy.rowSemantics(item.habit.title, ticked: ticked),
            excludeSemantics: true,
            onTap: () => onTap(item),
            onLongPress: () => onOpenMenu(item),
            child: InkWell(
              key: ValueKey('habit-row-${item.habit.id}'),
              onTap: () => onTap(item),
              // A shortcut for people who expect it; the visible menu button
              // is the main way in.
              onLongPress: () => onOpenMenu(item),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: OrbSpacing.lg,
                    top: OrbSpacing.md,
                    bottom: OrbSpacing.md,
                  ),
                  child: Row(
                    children: [
                      _TickIndicator(ticked: ticked),
                      const SizedBox(width: OrbSpacing.md),
                      // Decorative: the row's TalkBack label already names
                      // the Habit.
                      Icon(
                        habitIconData(item.habit.icon),
                        size: OrbSizes.rowIcon,
                        color: ticked
                            ? OrbColors.textSecondary
                            : OrbColors.primary,
                      ),
                      const SizedBox(width: OrbSpacing.sm),
                      Expanded(
                        child: Text(
                          item.habit.title,
                          style: text.bodyLarge?.copyWith(
                            color: ticked
                                ? OrbColors.textSecondary
                                : OrbColors.ink,
                            decoration: ticked
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        IconButton(
          key: ValueKey('habit-menu-button-${item.habit.id}'),
          tooltip: HabitsCopy.rowMenu(item.habit.title),
          icon: const Icon(Icons.more_horiz_rounded),
          color: OrbColors.textMuted,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: () => onOpenMenu(item),
        ),
      ],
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
