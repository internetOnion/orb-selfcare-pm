import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/tokens.dart';
import '../../data/habit/habit_repository.dart';
import '../../data/habit/habit_suggestion.dart';
import '../../shared/copy.dart';
import '../../shared/habit_icon_data.dart';
import '../../shared/need_icon.dart';
import 'habit_repeat.dart';
import 'habit_routes.dart';

/// The first step of adding a Habit (#61): "What would you like to care
/// for?" with the six Needs, and "Create my own Habit".
///
/// A Need opens its suggested Habits; "Create my own Habit" opens an empty
/// setup screen. When the User saves a Habit further on, every step closes
/// so they land back where they tapped Add.
class AddHabitScreen extends ConsumerStatefulWidget {
  const AddHabitScreen({super.key});

  @override
  ConsumerState<AddHabitScreen> createState() => _AddHabitScreenState();
}

class _AddHabitScreenState extends ConsumerState<AddHabitScreen>
    with _ClosesAfterSave {
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: _addHabitAppBar(close),
      body: SafeArea(
        child: ListView(
          padding: _listPadding,
          children: [
            Semantics(
              header: true,
              child: Text(
                HabitSetupCopy.needPickerTitle,
                style: text.headlineSmall?.copyWith(color: OrbColors.ink),
              ),
            ),
            const SizedBox(height: OrbSpacing.xs),
            Text(
              HabitSetupCopy.needPickerIntro,
              style: text.bodyMedium?.copyWith(color: OrbColors.textSecondary),
            ),
            if (!closing) const _GentleLimitNote(),
            const SizedBox(height: OrbSpacing.lg),
            for (final need in Need.values) ...[
              _NeedTile(
                need: need,
                onTap: () => openThenCloseOnSave(HabitRoutes.addForNeed(need)),
              ),
              const SizedBox(height: OrbSpacing.sm),
            ],
            const SizedBox(height: OrbSpacing.sm),
            const _OrDivider(),
            const SizedBox(height: OrbSpacing.md),
            _AddOwnCard(
              key: const ValueKey('habit-create-own'),
              title: HabitSetupCopy.createMyOwn,
              subtitle: HabitSetupCopy.createMyOwnSubtitle,
              onTap: () => openThenCloseOnSave(HabitRoutes.setup),
            ),
          ],
        ),
      ),
    );
  }
}

/// The second step of adding a Habit (#61): six suggested Habits for [need],
/// and "Add my own" with [need] already chosen.
///
/// A suggestion opens the setup screen pre-filled with its name, Need, icon,
/// repeat days and time of day, all still editable.
class HabitSuggestionsScreen extends ConsumerStatefulWidget {
  const HabitSuggestionsScreen({super.key, required this.need});

  final Need need;

  @override
  ConsumerState<HabitSuggestionsScreen> createState() =>
      _HabitSuggestionsScreenState();
}

class _HabitSuggestionsScreenState extends ConsumerState<HabitSuggestionsScreen>
    with _ClosesAfterSave {
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final need = widget.need;
    final suggestions = ref
        .watch(habitSuggestionCatalogueProvider)
        .forNeed(need);

    return Scaffold(
      appBar: _addHabitAppBar(close),
      body: SafeArea(
        child: ListView(
          padding: _listPadding,
          children: [
            Row(
              children: [
                _IconBadge(icon: needIcon(need)),
                const SizedBox(width: OrbSpacing.md),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      HabitSetupCopy.suggestionsTitle(need),
                      style: text.headlineSmall?.copyWith(color: OrbColors.ink),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: OrbSpacing.sm),
            Text(
              HabitSetupCopy.suggestionsIntro,
              style: text.bodyMedium?.copyWith(color: OrbColors.textSecondary),
            ),
            if (!closing) const _GentleLimitNote(),
            const SizedBox(height: OrbSpacing.lg),
            Material(
              color: OrbColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(OrbRadii.lg),
                side: const BorderSide(color: OrbColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < suggestions.length; i++) ...[
                    if (i > 0) const Divider(indent: OrbSpacing.lg),
                    _SuggestionRow(
                      suggestion: suggestions[i],
                      onTap: () => openThenCloseOnSave(
                        HabitRoutes.setup,
                        extra: suggestions[i],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: OrbSpacing.xl),
            _AddOwnCard(
              key: const ValueKey('habit-add-own'),
              title: HabitSetupCopy.addMyOwn,
              subtitle: HabitSetupCopy.addMyOwnSubtitle,
              onTap: () => openThenCloseOnSave(HabitRoutes.setup, extra: need),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the next step of adding a Habit and, once the User has saved a
/// Habit there, closes this step too with `true`.
mixin _ClosesAfterSave<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool _opening = false;

  /// True while closing after a save. The gentle note hides then, so it
  /// doesn't flash on the way out.
  bool closing = false;

  Future<void> openThenCloseOnSave(String location, {Object? extra}) async {
    if (_opening || closing) return;
    _opening = true;
    final saved = await context.push<bool>(location, extra: extra);
    _opening = false;
    if (!mounted || saved != true) return;
    setState(() => closing = true);
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go('/home');
    }
  }

  void close() {
    if (context.canPop()) {
      context.pop(false);
    } else {
      context.go('/home');
    }
  }
}

const _listPadding = EdgeInsets.fromLTRB(
  OrbSpacing.screen,
  OrbSpacing.sm,
  OrbSpacing.screen,
  OrbSpacing.xl,
);

PreferredSizeWidget _addHabitAppBar(VoidCallback onBack) => AppBar(
  centerTitle: true,
  title: const Text(HabitSetupCopy.addTitle),
  leading: IconButton(
    key: const ValueKey('add-habit-back'),
    onPressed: onBack,
    icon: const Icon(Icons.chevron_left_rounded),
    tooltip: OnboardingCopy.back,
  ),
);

/// The gentle note shown once the User has [gentleHabitLimit] active Habits
/// or more. It never blocks adding another.
class _GentleLimitNote extends ConsumerWidget {
  const _GentleLimitNote();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeCount = ref.watch(activeHabitsProvider).value?.length ?? 0;
    if (!isOverGentleHabitLimit(activeCount, isEditing: false)) {
      return const SizedBox.shrink();
    }
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: OrbSpacing.md),
      child: Container(
        key: const ValueKey('add-habit-over-limit-note'),
        padding: const EdgeInsets.all(OrbSpacing.md),
        decoration: BoxDecoration(
          color: OrbColors.mist,
          borderRadius: BorderRadius.circular(OrbRadii.lg),
          border: Border.all(color: OrbColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: OrbSizes.rowIcon,
              color: OrbColors.primary,
            ),
            const SizedBox(width: OrbSpacing.sm),
            Expanded(
              child: Text(
                HabitSetupCopy.overLimitNote(
                  activeCount,
                  limit: gentleHabitLimit,
                  isEditing: false,
                ),
                style: text.bodyMedium?.copyWith(color: OrbColors.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A round mist badge holding [icon], as on the Space tab's Needs.
class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(OrbSpacing.sm),
      decoration: const BoxDecoration(
        color: OrbColors.mist,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: OrbColors.primary, applyTextScaling: true),
    );
  }
}

/// One Need on the picker: its icon and name. TalkBack reads it as "Calm
/// down, button, double tap to see suggested Habits".
class _NeedTile extends StatelessWidget {
  const _NeedTile({required this.need, required this.onTap});

  final Need need;
  final VoidCallback onTap;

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
      child: Semantics(
        button: true,
        onTapHint: HabitSetupCopy.openNeedHint,
        child: InkWell(
          key: ValueKey('add-habit-need-${need.name}'),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: OrbSizes.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: OrbSpacing.lg,
                vertical: OrbSpacing.md,
              ),
              child: Row(
                children: [
                  _IconBadge(icon: needIcon(need)),
                  const SizedBox(width: OrbSpacing.md),
                  Expanded(
                    child: Text(
                      NeedCopy.name(need),
                      style: text.titleMedium?.copyWith(color: OrbColors.ink),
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
    );
  }
}

/// A thin "or" between the Needs and "Create my own Habit".
class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ExcludeSemantics(
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: OrbSpacing.md),
            child: Text(
              HabitSetupCopy.needPickerOr,
              style: text.bodySmall?.copyWith(color: OrbColors.textMuted),
            ),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}

class _AddOwnCard extends StatelessWidget {
  const _AddOwnCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: OrbColors.mist,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OrbRadii.lg),
        side: const BorderSide(color: OrbColors.soft),
      ),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        onTapHint: HabitSetupCopy.setUpOwnHint,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: OrbSizes.touchTarget),
            child: Padding(
              padding: const EdgeInsets.all(OrbSpacing.lg),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(OrbSpacing.sm),
                    decoration: const BoxDecoration(
                      color: OrbColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: OrbColors.surface,
                      applyTextScaling: true,
                    ),
                  ),
                  const SizedBox(width: OrbSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: text.titleMedium?.copyWith(
                            color: OrbColors.primary,
                          ),
                        ),
                        const SizedBox(height: OrbSpacing.xs),
                        Text(subtitle, style: text.bodySmall),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: OrbColors.primary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One suggested Habit: its icon, name, and when it repeats. The icon is
/// decorative for TalkBack, since the row reads the name.
class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({required this.suggestion, required this.onTap});

  final HabitSuggestion suggestion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final repeat = switch (repeatPresetFor(suggestion.repeatDays)) {
      RepeatPreset.everyDay => HabitSetupCopy.repeatEveryDay,
      RepeatPreset.weekdays => HabitSetupCopy.repeatWeekdays,
      RepeatPreset.custom => HabitSetupCopy.repeatCustom,
    };
    final details = HabitSetupCopy.suggestionDetails(
      repeat,
      HabitSetupCopy.timeName[suggestion.time]!,
    );
    return Semantics(
      button: true,
      onTapHint: HabitSetupCopy.setUpSuggestionHint,
      child: InkWell(
        key: ValueKey('habit-suggestion-${suggestion.id}'),
        onTap: onTap,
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
                  padding: const EdgeInsets.all(OrbSpacing.sm),
                  decoration: const BoxDecoration(
                    color: OrbColors.mist,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    habitIconData(suggestion.icon),
                    color: OrbColors.primary,
                    size: OrbSizes.rowIcon,
                    applyTextScaling: true,
                  ),
                ),
                const SizedBox(width: OrbSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(suggestion.title, style: text.bodyLarge),
                      const SizedBox(height: OrbSpacing.xs),
                      Text(details, style: text.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: OrbSpacing.sm),
                const Icon(Icons.add_rounded, color: OrbColors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
