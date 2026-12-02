import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orb_pm/shared/pig_pose.dart';

import '../../app/theme/tokens.dart';
import '../../data/check_in/check_in_repository.dart' show clockProvider;
import '../../data/habit/habit_repository.dart';
import '../../shared/copy.dart';
import '../../shared/pig_face.dart';
import 'habit_routes.dart';
import 'habit_row_actions.dart';

/// Which part of the day [moment] falls in, using local time.
///
/// - Morning: 00:00–11:59
/// - Afternoon: 12:00–16:59
/// - Evening: 17:00–23:59
HabitTime currentHabitTime(DateTime moment) {
  final hour = moment.toLocal().hour;
  if (hour < 12) return HabitTime.morning;
  if (hour < 17) return HabitTime.afternoon;
  return HabitTime.evening;
}

Color _timeColor(HabitTime time) => switch (time) {
  HabitTime.morning => Mood.excited.color,
  HabitTime.afternoon => Mood.peaceful.color,
  HabitTime.evening => Mood.sleepy.color,
  HabitTime.anytime => OrbColors.mist,
};

IconData _timeIcon(HabitTime time) => switch (time) {
  HabitTime.morning => Icons.wb_sunny_outlined,
  HabitTime.afternoon => Icons.light_mode_outlined,
  HabitTime.evening => Icons.nights_stay_outlined,
  HabitTime.anytime => Icons.spa_outlined,
};

/// The "Today's Habits" card on Home, cute version.
///
/// Same public API as the original, so it is a drop-in replacement.
///
/// - Header: progress ring around Pig D's face (curious, joyful or
///   cheering depending on progress), title, "2 of 5" count, round Add button.
/// - A chip row switches between Morning, Afternoon, Evening and Anytime.
///   The current part of the day is selected first. Each chip shows how many
///   Habits are still unticked.
/// - Habits are soft cards tinted with their time-of-day colour. Tap or swipe
///   right to tick. Ticked Habits move into a collapsed Done group.
/// - Tapping a Habit in Done unticks it for today only.
class TodaysHabitsCard extends ConsumerStatefulWidget {
  const TodaysHabitsCard({
    super.key,
    this.onAdd,
    this.onHabitTap,
    this.onHabitLongPress,
  });

  final VoidCallback? onAdd;
  final ValueChanged<TodayHabit>? onHabitTap;
  final ValueChanged<TodayHabit>? onHabitLongPress;

  @override
  ConsumerState<TodaysHabitsCard> createState() => _TodaysHabitsCardState();
}

class _TodaysHabitsCardState extends ConsumerState<TodaysHabitsCard> {
  late HabitTime _selected;
  bool _doneExpanded = false;

  @override
  void initState() {
    super.initState();
    _selected = currentHabitTime(ref.read(clockProvider)());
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

    final onAdd = widget.onAdd ?? () => HabitRoutes.openAdd(context);
    final selectedItems = untickedByTime[_selected]!;

    return Material(
      key: const ValueKey('home-habits-card'),
      color: OrbColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OrbRadii.lg + 8),
        side: const BorderSide(color: OrbColors.border, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(OrbSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(
              doneCount: doneHabits.length,
              totalCount: habits.length,
              onAdd: onAdd,
            ),
            if (habits.isEmpty) ...[
              const SizedBox(height: OrbSpacing.sm),
              _EmptyHabitsBody(
                hasAnyHabit: hasAnyHabit,
                onAdd: onAdd,
                onSeedExample: kDebugMode ? _seedExampleHabit : null,
              ),
            ] else ...[
              const SizedBox(height: OrbSpacing.md),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final time in HabitTime.values)
                      Padding(
                        padding: const EdgeInsets.only(right: OrbSpacing.sm),
                        child: _TimeChip(
                          key: ValueKey('habits-group-header-${time.name}'),
                          time: time,
                          count: untickedByTime[time]!.length,
                          selected: time == _selected,
                          onTap: () => setState(() => _selected = time),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: OrbSpacing.sm),
              if (doneHabits.length == habits.length)
                const _KindLine(
                  key: ValueKey('habits-all-done'),
                  text: HabitsCopy.allDoneToday,
                ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: Column(
                  key: ValueKey('habits-group-${_selected.name}'),
                  children: [
                    if (selectedItems.isEmpty && doneHabits.length != habits.length)
                      const _KindLine(
                        key: ValueKey('habits-nothing-here'),
                        text: HabitsCopy.nothingDue,
                      ),
                    for (final item in selectedItems)
                      _HabitCard(
                        item: item,
                        onTap: _tickHabit,
                        onLongPress: _handleLongPress,
                        onSwipeRight: _tickHabit,
                      ),
                  ],
                ),
              ),
              if (doneHabits.isNotEmpty) ...[
                _DoneToggle(
                  key: const ValueKey('habits-group-header-done'),
                  count: doneHabits.length,
                  expanded: _doneExpanded,
                  onToggle: () =>
                      setState(() => _doneExpanded = !_doneExpanded),
                ),
                if (_doneExpanded)
                  for (final item in doneHabits)
                    _HabitCard(
                      item: item,
                      onTap: _untickHabit,
                      onLongPress: _handleLongPress,
                    ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// Progress ring, title, quiet count and a round Add button.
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
    final progress = totalCount == 0 ? 0.0 : doneCount / totalCount;
    final pose = pigPoseForProgress(done: doneCount, total: totalCount);
    return Row(
      children: [
        _ProgressRing(progress: progress, pose: pose),
        const SizedBox(width: OrbSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  HabitsCopy.title,
                  style: text.titleLarge?.copyWith(color: OrbColors.ink),
                ),
              ),
              const SizedBox(height: 2),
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
        Semantics(
          button: true,
          label: HabitsCopy.addTooltip,
          excludeSemantics: true,
          child: InkWell(
            key: const ValueKey('habits-add-button'),
            onTap: onAdd,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Mood.excited.color,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: OrbColors.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A ring that animates to the new progress whenever a Habit is ticked.
class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.progress, required this.pose});

  final double progress;
  final PigPose pose;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: progress),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => SizedBox(
          width: 64,
          height: 64,
          child: CustomPaint(
            painter: _RingPainter(
              progress: value,
              track: OrbColors.mist,
              color: OrbColors.primary,
            ),
            child: Center(child: PigFace(pose: pose, size: 40)),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.track,
    required this.color,
  });

  final double progress;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, paint..color = track);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        paint..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.track != track || old.color != color;
}

/// A pill that picks which part of the day to show.
class _TimeChip extends StatelessWidget {
  const _TimeChip({
    super.key,
    required this.time,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final HabitTime time;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final label = HabitsCopy.timeName[time]!;
    final fill = selected ? _timeColor(time) : OrbColors.mist;
    final fg = selected ? OrbColors.ink : OrbColors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: count > 0 ? '$label, $count' : label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(OrbRadii.pill),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(
                horizontal: OrbSpacing.md,
                vertical: OrbSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(OrbRadii.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_timeIcon(time), size: 18, color: fg),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: text.titleSmall?.copyWith(color: fg),
                  ),
                  if (count > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: OrbColors.surface,
                        borderRadius: BorderRadius.circular(OrbRadii.pill),
                      ),
                      child: Text(
                        '$count',
                        style: text.labelSmall?.copyWith(color: OrbColors.ink),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A soft, tinted card for one Habit. Unticked cards also swipe right to tick.
class _HabitCard extends StatelessWidget {
  const _HabitCard({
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
    final tint = _timeColor(item.habit.time);
    final cardColor = ticked
        ? OrbColors.mist
        : Color.alphaBlend(tint.withAlpha(90), OrbColors.surface);
    final radius = BorderRadius.circular(OrbRadii.lg + 6);

    final card = Semantics(
      button: true,
      label: HabitsCopy.rowSemantics(item.habit.title, ticked: ticked),
      onLongPress: () => onLongPress(item),
      excludeSemantics: true,
      child: Material(
        color: cardColor,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('habit-row-${item.habit.id}'),
          onTap: () => onTap(item),
          onLongPress: () => onLongPress(item),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                OrbSpacing.sm,
                OrbSpacing.sm,
                OrbSpacing.xs,
                OrbSpacing.sm,
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: ticked ? OrbColors.surface : tint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _timeIcon(item.habit.time),
                      size: 22,
                      color: ticked ? OrbColors.textSecondary : OrbColors.ink,
                    ),
                  ),
                  const SizedBox(width: OrbSpacing.md),
                  Expanded(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: (text.bodyLarge ?? const TextStyle()).copyWith(
                        color:
                            ticked ? OrbColors.textSecondary : OrbColors.ink,
                        decoration: ticked ? TextDecoration.lineThrough : null,
                      ),
                      child: Text(item.habit.title),
                    ),
                  ),
                  _CheckCircle(ticked: ticked),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final padded = Padding(
      padding: const EdgeInsets.only(bottom: OrbSpacing.sm),
      child: card,
    );

    if (ticked || onSwipeRight == null) return padded;

    return Dismissible(
      key: ValueKey('habit-dismiss-${item.habit.id}'),
      direction: DismissDirection.startToEnd,
      dismissThresholds: const {DismissDirection.startToEnd: 0.3},
      background: Padding(
        padding: const EdgeInsets.only(bottom: OrbSpacing.sm),
        child: Container(
          decoration: BoxDecoration(
            color: OrbColors.primary,
            borderRadius: radius,
          ),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: OrbSpacing.lg),
          child: const Icon(Icons.check_rounded, color: OrbColors.surface),
        ),
      ),
      confirmDismiss: (_) async {
        await onSwipeRight!(item);
        return false;
      },
      child: padded,
    );
  }
}

/// A round checkbox that pops when it fills.
class _CheckCircle extends StatelessWidget {
  const _CheckCircle({required this.ticked});

  final bool ticked;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ticked ? OrbColors.primary : Colors.transparent,
            border: Border.all(
              color: ticked ? OrbColors.primary : OrbColors.ink,
              width: 1.5,
            ),
          ),
          child: AnimatedScale(
            duration: const Duration(milliseconds: 220),
            curve: Curves.elasticOut,
            scale: ticked ? 1 : 0,
            child: const Icon(
              Icons.favorite_rounded,
              size: 16,
              color: OrbColors.surface,
            ),
          ),
        ),
      ),
    );
  }
}

/// "Done 2" row that expands the ticked Habits.
class _DoneToggle extends StatelessWidget {
  const _DoneToggle({
    super.key,
    required this.count,
    required this.expanded,
    required this.onToggle,
  });

  final int count;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      expanded: expanded,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(OrbRadii.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Text(
                HabitsCopy.doneGroup,
                style: text.titleSmall?.copyWith(
                  color: OrbColors.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$count',
                style: text.titleSmall?.copyWith(
                  color: OrbColors.textSecondary,
                ),
              ),
              const Spacer(),
              AnimatedRotation(
                turns: expanded ? 0.25 : 0,
                duration: const Duration(milliseconds: 200),
                child: const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: OrbColors.textSecondary,
                ),
              ),
            ],
          ),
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

/// What the card says when nothing is due today.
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
    return Column(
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
    );
  }
}