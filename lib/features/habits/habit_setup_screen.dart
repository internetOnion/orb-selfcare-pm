import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/tokens.dart';
import '../../data/habit/habit_repository.dart';
import '../../data/habit/habit_suggestion.dart';
import '../../shared/copy.dart';
import '../../shared/habit_icon_data.dart';
import '../../shared/need_icon.dart';
import 'habit_repeat.dart';
import 'habit_row_actions.dart';

/// One-screen Habit setup used for both adding (PMG6-79) and editing/deleting
/// (PMG6-80), including weekday repeat selection (PMG6-83).
class HabitSetupScreen extends ConsumerStatefulWidget {
  const HabitSetupScreen({
    super.key,
    this.habit,
    this.habitId,
    this.isEditRoute = false,
    this.suggestion,
    this.initialNeed,
  });

  /// Provided when editing an already-loaded Habit.
  final Habit? habit;

  /// Provided when navigating to `/habits/:id/edit` without [habit] in extra.
  final int? habitId;

  /// True when opened via an edit route, so an unparseable or missing id
  /// shows the not-found state instead of falling back to add mode.
  final bool isEditRoute;

  /// Provided when adding from a suggested Habit (#61): pre-fills its name,
  /// Need, icon, repeat days and time of day.
  final HabitSuggestion? suggestion;

  /// Pre-selects this Need when adding a Habit of the User's own from a
  /// Need's suggestions (#61).
  final Need? initialNeed;

  @override
  ConsumerState<HabitSetupScreen> createState() => _HabitSetupScreenState();
}

class _HabitSetupScreenState extends ConsumerState<HabitSetupScreen> {
  final _title = TextEditingController();

  Habit? _editingHabit;
  bool _loading = false;
  bool _notFound = false;
  bool _loadFailed = false;
  bool _saving = false;

  late String _initialTitle;
  late HabitTime _initialTime;
  late Set<int> _initialRepeatDays;
  Need? _initialNeed;
  HabitIcon _initialIcon = HabitIcon.fallback;

  late HabitTime _time;
  Need? _need;
  HabitIcon _icon = HabitIcon.fallback;
  late Set<int> _repeatDays;
  late RepeatPreset _preset;

  String? _titleError;
  bool _showMinDayNote = false;

  bool get _isEditing =>
      widget.isEditRoute || _editingHabit != null || widget.habitId != null;

  bool get _hasUnsavedChanges {
    if (_loading || _notFound || _loadFailed || _saving) return false;
    return hasUnsavedHabitChanges(
      initialTitle: _initialTitle,
      initialTime: _initialTime,
      initialRepeatDays: _initialRepeatDays,
      currentTitle: _title.text,
      currentTime: _time,
      currentRepeatDays: _repeatDays,
      initialNeed: _initialNeed,
      currentNeed: _need,
      initialIcon: _initialIcon,
      currentIcon: _icon,
    );
  }

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    final suggestion = widget.suggestion;
    if (habit != null) {
      _applyHabit(habit);
    } else if (widget.habitId != null) {
      _initialTitle = '';
      _initialTime = HabitTime.anytime;
      _initialRepeatDays = {...everyDayWeekdays};
      _time = _initialTime;
      _repeatDays = {..._initialRepeatDays};
      _preset = RepeatPreset.everyDay;
      _loading = true;
      _loadHabit(widget.habitId!);
    } else if (widget.isEditRoute) {
      _initialTitle = '';
      _initialTime = HabitTime.anytime;
      _initialRepeatDays = {...everyDayWeekdays};
      _time = _initialTime;
      _repeatDays = {..._initialRepeatDays};
      _preset = RepeatPreset.everyDay;
      _notFound = true;
    } else if (suggestion != null) {
      _initialTitle = suggestion.title;
      _initialTime = suggestion.time;
      _initialRepeatDays = {...suggestion.repeatDays};
      _title.text = suggestion.title;
      _time = suggestion.time;
      _repeatDays = {...suggestion.repeatDays};
      _preset = repeatPresetFor(_repeatDays);
      _initialNeed = suggestion.need;
      _need = suggestion.need;
      _initialIcon = suggestion.icon;
      _icon = suggestion.icon;
    } else {
      _initialTitle = '';
      _initialTime = HabitTime.anytime;
      _initialRepeatDays = {...everyDayWeekdays};
      _time = HabitTime.anytime;
      _repeatDays = {...everyDayWeekdays};
      _preset = RepeatPreset.everyDay;
      _initialNeed = widget.initialNeed;
      _need = widget.initialNeed;
    }
  }

  void _applyHabit(Habit habit) {
    _editingHabit = habit;
    _initialTitle = habit.title;
    _initialTime = habit.time;
    _initialRepeatDays = {...habit.repeatDays};
    _title.text = habit.title;
    _time = habit.time;
    _repeatDays = {...habit.repeatDays};
    _preset = repeatPresetFor(habit.repeatDays);
    _initialNeed = habit.need;
    _need = habit.need;
    _initialIcon = habit.icon;
    _icon = habit.icon;
  }

  Future<void> _loadHabit(int id) async {
    try {
      final loaded = await ref.read(habitRepositoryProvider).getById(id);
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (loaded == null) {
          _notFound = true;
        } else {
          _applyHabit(loaded);
        }
      });
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'habits',
          context: ErrorDescription('while loading Habit $id'),
        ),
      );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _retryLoad() async {
    final id = widget.habitId;
    if (id == null || _loading) return;
    setState(() {
      _loadFailed = false;
      _notFound = false;
      _loading = true;
    });
    await _loadHabit(id);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _onTitleChanged(String value) {
    setState(() {
      if (_titleError != null && validHabitTitle(value) != null) {
        _titleError = null;
      }
    });
  }

  void _selectPreset(RepeatPreset preset) {
    setState(() {
      _preset = preset;
      _repeatDays = daysForPreset(preset, current: _repeatDays);
      _showMinDayNote = false;
    });
  }

  void _toggleDay(int weekday) {
    final next = toggleWeekday(_repeatDays, weekday);
    setState(() {
      if (next == null) {
        _showMinDayNote = true;
      } else {
        _repeatDays = next;
        _showMinDayNote = false;
      }
    });
  }

  Future<void> _submit() async {
    if (_saving) return;
    final cleanTitle = validHabitTitle(_title.text);
    if (cleanTitle == null) {
      setState(() => _titleError = HabitSetupCopy.nameEmptyError);
      return;
    }
    setState(() => _saving = true);
    try {
      final repo = ref.read(habitRepositoryProvider);
      final editing = _editingHabit;
      if (editing != null) {
        await repo.edit(
          editing.id,
          title: cleanTitle,
          time: _time,
          repeatDays: _repeatDays,
          need: _need,
          clearNeed: _need == null,
          icon: _icon,
        );
      } else {
        await repo.add(
          title: cleanTitle,
          time: _time,
          repeatDays: _repeatDays,
          need: _need,
          icon: _icon,
        );
      }
      if (!mounted) return;
      _close(saved: true);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'habits',
          context: ErrorDescription('while saving a Habit'),
        ),
      );
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(HabitSetupCopy.saveFailed)));
    }
  }

  Future<void> _delete() async {
    final editing = _editingHabit;
    if (editing == null || _saving) return;
    final confirmed = await confirmDeleteHabit(context, editing);
    if (!confirmed || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(habitRepositoryProvider).archive(editing.id);
      if (!mounted) return;
      _close(saved: true);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'habits',
          context: ErrorDescription('while deleting Habit ${editing.id}'),
        ),
      );
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(HabitSetupCopy.saveFailed)));
    }
  }

  Future<void> _handleBack() async {
    if (_saving) return;
    if (!_hasUnsavedChanges) {
      _close(saved: false);
      return;
    }
    await _confirmDiscardAndPop();
  }

  Future<void> _confirmDiscardAndPop() async {
    final discard = await confirmDiscardHabitChanges(context);
    if (!discard || !mounted) return;
    _close(saved: false);
  }

  void _close({required bool saved}) {
    if (context.canPop()) {
      context.pop(saved);
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final activeCount = ref.watch(activeHabitsProvider).value?.length ?? 0;
    final showOverLimit =
        !_saving && isOverGentleHabitLimit(activeCount, isEditing: _isEditing);
    final repeatChangedInEdit =
        _editingHabit != null && !sameWeekdays(_repeatDays, _initialRepeatDays);

    return PopScope(
      canPop: !_saving && !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _saving) return;
        _confirmDiscardAndPop();
      },
      child: Scaffold(
        appBar: AppBar(
          centerTitle: true,
          title: Text(
            _isEditing
                ? HabitSetupCopy.setupEditTitle
                : HabitSetupCopy.setupAddTitle,
          ),
          leading: IconButton(
            key: const ValueKey('habit-setup-back'),
            onPressed: _saving ? null : _handleBack,
            icon: const Icon(Icons.chevron_left, size: 28),
            tooltip: OnboardingCopy.back,
          ),
        ),
        body: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _notFound || _loadFailed
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(OrbSpacing.screen),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _loadFailed
                              ? HabitSetupCopy.loadFailed
                              : HabitSetupCopy.habitNotFound,
                          style: text.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                        if (_loadFailed) ...[
                          const SizedBox(height: OrbSpacing.lg),
                          OutlinedButton(
                            key: const ValueKey('habit-load-retry'),
                            onPressed: _retryLoad,
                            child: const Text(HabitSetupCopy.retry),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          OrbSpacing.screen,
                          OrbSpacing.md,
                          OrbSpacing.screen,
                          OrbSpacing.xl,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (showOverLimit) ...[
                              _GentleNoteBanner(
                                key: const ValueKey('habit-over-limit-note'),
                                text: HabitSetupCopy.overLimitNote(
                                  activeCount,
                                  limit: gentleHabitLimit,
                                  isEditing: _isEditing,
                                ),
                              ),
                              const SizedBox(height: OrbSpacing.lg),
                            ],
                            _SectionLabel(HabitSetupCopy.nameLabel),
                            const SizedBox(height: OrbSpacing.sm),
                            TextField(
                              key: const ValueKey('habit-name-field'),
                              controller: _title,
                              onChanged: _onTitleChanged,
                              textCapitalization: TextCapitalization.sentences,
                              textInputAction: TextInputAction.done,
                              inputFormatters: [
                                LengthLimitingTextInputFormatter(
                                  HabitSetupCopy.nameMaxLength,
                                ),
                              ],
                              decoration: InputDecoration(
                                hintText: HabitSetupCopy.nameHint,
                                errorText: _titleError,
                              ),
                            ),
                            const SizedBox(height: OrbSpacing.xl),
                            _SectionLabel(HabitSetupCopy.repeatLabel),
                            const SizedBox(height: OrbSpacing.sm),
                            _RepeatPicker(
                              preset: _preset,
                              selectedDays: _repeatDays,
                              showMinDayNote: _showMinDayNote,
                              showPastTicksNote: repeatChangedInEdit,
                              onPresetSelected: _selectPreset,
                              onDayToggled: _toggleDay,
                            ),
                            const SizedBox(height: OrbSpacing.xl),
                            _SectionLabel(HabitSetupCopy.timeLabel),
                            const SizedBox(height: OrbSpacing.sm),
                            _TimeOfDayPicker(
                              selected: _time,
                              onSelected: (time) =>
                                  setState(() => _time = time),
                            ),
                            const SizedBox(height: OrbSpacing.xl),
                            _SectionLabel(HabitSetupCopy.needLabel),
                            const SizedBox(height: OrbSpacing.xs),
                            Text(
                              HabitSetupCopy.needHelp,
                              style: text.bodySmall?.copyWith(
                                color: OrbColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: OrbSpacing.sm),
                            _NeedPicker(
                              selected: _need,
                              onSelected: (need) =>
                                  setState(() => _need = need),
                            ),
                            const SizedBox(height: OrbSpacing.xl),
                            _SectionLabel(HabitSetupCopy.iconLabel),
                            const SizedBox(height: OrbSpacing.sm),
                            _IconPicker(
                              selected: _icon,
                              onSelected: (icon) =>
                                  setState(() => _icon = icon),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        OrbSpacing.screen,
                        OrbSpacing.sm,
                        OrbSpacing.screen,
                        OrbSpacing.xl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton(
                            key: const ValueKey('habit-submit'),
                            onPressed: _saving ? null : _submit,
                            child: Text(
                              _isEditing
                                  ? HabitSetupCopy.saveButton
                                  : HabitSetupCopy.addButton,
                            ),
                          ),
                          if (_editingHabit != null) ...[
                            const SizedBox(height: OrbSpacing.sm),
                            TextButton.icon(
                              key: const ValueKey('habit-delete'),
                              onPressed: _saving ? null : _delete,
                              style: TextButton.styleFrom(
                                foregroundColor: OrbColors.error,
                                minimumSize: const Size(64, 48),
                              ),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                              ),
                              label: const Text(HabitSetupCopy.deleteAction),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(color: OrbColors.ink),
      ),
    );
  }
}

class _GentleNoteBanner extends StatelessWidget {
  const _GentleNoteBanner({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(OrbSpacing.md),
      decoration: BoxDecoration(
        color: OrbColors.mist,
        borderRadius: BorderRadius.circular(OrbRadii.lg),
        border: Border.all(color: OrbColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: OrbColors.primary,
            ),
          ),
          const SizedBox(width: OrbSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: OrbColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _RepeatPicker extends StatelessWidget {
  const _RepeatPicker({
    required this.preset,
    required this.selectedDays,
    required this.showMinDayNote,
    required this.showPastTicksNote,
    required this.onPresetSelected,
    required this.onDayToggled,
  });

  final RepeatPreset preset;
  final Set<int> selectedDays;
  final bool showMinDayNote;
  final bool showPastTicksNote;
  final ValueChanged<RepeatPreset> onPresetSelected;
  final ValueChanged<int> onDayToggled;

  static const _presetLabels = {
    RepeatPreset.everyDay: HabitSetupCopy.repeatEveryDay,
    RepeatPreset.weekdays: HabitSetupCopy.repeatWeekdays,
    RepeatPreset.custom: HabitSetupCopy.repeatCustom,
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(OrbSpacing.lg),
      decoration: BoxDecoration(
        color: OrbColors.surface,
        borderRadius: BorderRadius.circular(OrbRadii.lg),
        border: Border.all(color: OrbColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: OrbSpacing.sm,
            runSpacing: OrbSpacing.sm,
            children: [
              for (final option in RepeatPreset.values)
                ChoiceChip(
                  key: ValueKey('repeat-preset-${option.name}'),
                  label: Text(_presetLabels[option]!),
                  selected: preset == option,
                  onSelected: (_) => onPresetSelected(option),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                ),
            ],
          ),
          if (preset == RepeatPreset.custom) ...[
            const SizedBox(height: OrbSpacing.md),
            Wrap(
              spacing: OrbSpacing.sm,
              runSpacing: OrbSpacing.sm,
              children: [
                for (final day in orderedWeekdays)
                  _WeekdayChip(
                    day: day,
                    selected: selectedDays.contains(day),
                    onTap: () => onDayToggled(day),
                  ),
              ],
            ),
            if (showMinDayNote) ...[
              const SizedBox(height: OrbSpacing.sm),
              Text(
                HabitSetupCopy.atLeastOneDayNote,
                key: const ValueKey('habit-min-day-note'),
                style: text.bodySmall?.copyWith(color: OrbColors.warning),
              ),
            ],
          ],
          if (showPastTicksNote) ...[
            const SizedBox(height: OrbSpacing.sm),
            Text(
              HabitSetupCopy.repeatPastTicksNote,
              key: const ValueKey('habit-repeat-past-ticks-note'),
              style: text.bodySmall?.copyWith(color: OrbColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekdayChip extends StatelessWidget {
  const _WeekdayChip({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  final int day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final full = HabitSetupCopy.weekdayFull[day]!;
    final short = HabitSetupCopy.weekdayShort[day]!;
    return Semantics(
      button: true,
      selected: selected,
      label: full,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? OrbColors.primary : OrbColors.mist,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('weekday-$day'),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: OrbSizes.touchTarget,
              minHeight: OrbSizes.touchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: OrbSpacing.md),
              child: Center(
                widthFactor: 1,
                child: Text(
                  short,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: selected ? OrbColors.surface : OrbColors.ink,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeOfDayPicker extends StatelessWidget {
  const _TimeOfDayPicker({required this.selected, required this.onSelected});

  final HabitTime selected;
  final ValueChanged<HabitTime> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(OrbSpacing.lg),
      decoration: BoxDecoration(
        color: OrbColors.surface,
        borderRadius: BorderRadius.circular(OrbRadii.lg),
        border: Border.all(color: OrbColors.border),
      ),
      child: Wrap(
        spacing: OrbSpacing.sm,
        runSpacing: OrbSpacing.sm,
        children: [
          for (final time in HabitTime.values)
            ChoiceChip(
              key: ValueKey('habit-time-${time.name}'),
              label: Text(HabitSetupCopy.timeName[time]!),
              selected: selected == time,
              onSelected: (_) => onSelected(time),
              materialTapTargetSize: MaterialTapTargetSize.padded,
            ),
        ],
      ),
    );
  }
}

/// The six Needs, plus None (#60). A Habit doesn't have to have a Need.
class _NeedPicker extends StatelessWidget {
  const _NeedPicker({required this.selected, required this.onSelected});

  final Need? selected;
  final ValueChanged<Need?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(OrbSpacing.lg),
      decoration: BoxDecoration(
        color: OrbColors.surface,
        borderRadius: BorderRadius.circular(OrbRadii.lg),
        border: Border.all(color: OrbColors.border),
      ),
      child: Wrap(
        spacing: OrbSpacing.sm,
        runSpacing: OrbSpacing.sm,
        children: [
          ChoiceChip(
            key: const ValueKey('habit-need-none'),
            label: const Text(HabitSetupCopy.needNone),
            selected: selected == null,
            onSelected: (_) => onSelected(null),
            materialTapTargetSize: MaterialTapTargetSize.padded,
          ),
          for (final need in Need.values)
            ChoiceChip(
              key: ValueKey('habit-need-${need.name}'),
              // The avatar gives way to a check mark when selected, so the
              // choice isn't shown by colour alone.
              avatar: Icon(needIcon(need), color: OrbColors.primary),
              label: Text(NeedCopy.name(need)),
              selected: selected == need,
              onSelected: (_) => onSelected(need),
              materialTapTargetSize: MaterialTapTargetSize.padded,
            ),
        ],
      ),
    );
  }
}

/// Every [HabitIcon] as a 48dp choice (#60).
class _IconPicker extends StatelessWidget {
  const _IconPicker({required this.selected, required this.onSelected});

  final HabitIcon selected;
  final ValueChanged<HabitIcon> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(OrbSpacing.md),
      decoration: BoxDecoration(
        color: OrbColors.surface,
        borderRadius: BorderRadius.circular(OrbRadii.lg),
        border: Border.all(color: OrbColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // As many 48dp circles as fit with at least the minimum gap, then
          // the leftover width is shared evenly between the columns, so the
          // first circle meets the left padding and the last the right.
          const size = OrbSizes.touchTarget;
          const minGap = OrbSpacing.xs;
          final width = constraints.maxWidth;
          final columns = math.max(
            1,
            ((width + minGap) / (size + minGap)).floor(),
          );
          final gap = columns > 1
              ? math.max(minGap, (width - columns * size) / (columns - 1))
              : minGap;
          // Rows stay close together even when the columns are far apart.
          final rowGap = math.min(gap, OrbSpacing.lg);
          final icons = HabitIcon.values;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var start = 0; start < icons.length; start += columns) ...[
                if (start > 0) SizedBox(height: rowGap),
                // The last row is shorter and starts at the same columns.
                Row(
                  children: [
                    for (
                      var i = start;
                      i < math.min(start + columns, icons.length);
                      i++
                    ) ...[
                      if (i > start) SizedBox(width: gap),
                      _IconChoice(
                        icon: icons[i],
                        selected: icons[i] == selected,
                        onTap: () => onSelected(icons[i]),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final HabitIcon icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: HabitIconCopy.name(icon),
      excludeSemantics: true,
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: selected ? OrbColors.primary : OrbColors.mist,
            // Filled when selected, like the weekday chips, and a check
            // badge too, so the state is never shown by colour alone.
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: ValueKey('habit-icon-${icon.name}'),
              onTap: onTap,
              child: SizedBox(
                width: OrbSizes.touchTarget,
                height: OrbSizes.touchTarget,
                child: Icon(
                  habitIconData(icon),
                  color: selected ? OrbColors.surface : OrbColors.primary,
                ),
              ),
            ),
          ),
          if (selected)
            const Positioned(
              right: OrbSizes.selectedBadgeOffset,
              bottom: OrbSizes.selectedBadgeOffset,
              // Decoration only: the selected state is already announced.
              child: ExcludeSemantics(
                child: IgnorePointer(child: _CheckBadge()),
              ),
            ),
        ],
      ),
    );
  }
}

class _CheckBadge extends StatelessWidget {
  const _CheckBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: OrbSizes.selectedBadge,
      height: OrbSizes.selectedBadge,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: OrbColors.primary,
        border: Border.all(
          color: OrbColors.surface,
          width: OrbSizes.selectedBadgeBorder,
        ),
      ),
      child: const Icon(
        Icons.check,
        size: OrbSizes.selectedBadgeIcon,
        color: OrbColors.surface,
      ),
    );
  }
}
