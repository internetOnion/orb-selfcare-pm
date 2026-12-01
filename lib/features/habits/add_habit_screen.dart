import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/tokens.dart';
import '../../data/habit/habit_repository.dart';
import '../../shared/copy.dart';
import 'habit_repeat.dart';
import 'habit_routes.dart';
import 'habit_suggestions.dart';

/// Picker screen opened from the Habits tab's Add button (PMG6-79).
///
/// Shows eight gentle suggested Habits alongside "Add my own". Picking either
/// opens the single Habit setup screen; when the user saves there, this screen
/// closes too so they land straight back on the Habits tab.
class AddHabitScreen extends ConsumerStatefulWidget {
  const AddHabitScreen({super.key});

  @override
  ConsumerState<AddHabitScreen> createState() => _AddHabitScreenState();
}

class _AddHabitScreenState extends ConsumerState<AddHabitScreen> {
  bool _inSetup = false;
  bool _closing = false;

  Future<void> _openSetup({HabitSuggestion? suggestion}) async {
    if (_inSetup || _closing) return;
    setState(() => _inSetup = true);
    final saved = await context.push<bool>(
      HabitRoutes.setup,
      extra: suggestion,
    );
    if (!mounted) return;
    if (saved == true) {
      setState(() => _closing = true);
      if (context.canPop()) {
        context.pop(true);
      } else {
        context.go('/home');
      }
      return;
    }
    setState(() => _inSetup = false);
  }

  void _close() {
    if (context.canPop()) {
      context.pop(false);
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final activeCount = ref.watch(activeHabitsProvider).value?.length ?? 0;
    // Hide the note while setup is open or closing after a save so adding the
    // 8th Habit doesn't flash the over-limit banner during the pop animation.
    final showOverLimit =
        !_inSetup &&
        !_closing &&
        isOverGentleHabitLimit(activeCount, isEditing: false);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text(HabitSetupCopy.addTitle),
        leading: IconButton(
          key: const ValueKey('add-habit-back'),
          onPressed: _close,
          icon: const Icon(Icons.chevron_left, size: 28),
          tooltip: OnboardingCopy.back,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            OrbSpacing.screen,
            OrbSpacing.sm,
            OrbSpacing.screen,
            OrbSpacing.xl,
          ),
          children: [
            Text(
              HabitSetupCopy.suggestionsIntro,
              style: text.bodyMedium?.copyWith(color: OrbColors.textSecondary),
            ),
            if (showOverLimit) ...[
              const SizedBox(height: OrbSpacing.md),
              Container(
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
            ],
            const SizedBox(height: OrbSpacing.lg),
            _AddOwnCard(onTap: () => _openSetup()),
            const SizedBox(height: OrbSpacing.xl),
            Semantics(
              header: true,
              child: Text(
                HabitSetupCopy.suggestionsHeading,
                style: text.titleSmall?.copyWith(
                  color: OrbColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: OrbSpacing.sm),
            Material(
              color: OrbColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(OrbRadii.lg),
                side: const BorderSide(color: OrbColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < suggestedHabits.length; i++) ...[
                    if (i > 0) const Divider(indent: OrbSpacing.lg),
                    _SuggestionRow(
                      suggestion: suggestedHabits[i],
                      onTap: () => _openSetup(
                        suggestion: suggestedHabits[i],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddOwnCard extends StatelessWidget {
  const _AddOwnCard({required this.onTap});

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
      child: InkWell(
        key: const ValueKey('habit-add-own'),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.all(OrbSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: OrbColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: OrbColors.surface,
                    size: 22,
                  ),
                ),
                const SizedBox(width: OrbSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        HabitSetupCopy.addMyOwn,
                        style: text.titleMedium?.copyWith(
                          color: OrbColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        HabitSetupCopy.addMyOwnSubtitle,
                        style: text.bodySmall,
                      ),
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
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({required this.suggestion, required this.onTap});

  final HabitSuggestion suggestion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final timeLabel = HabitSetupCopy.timeName[suggestion.defaultTime]!;
    return InkWell(
      key: ValueKey('habit-suggestion-${suggestion.id}'),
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
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: OrbColors.mist,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  suggestion.icon,
                  color: OrbColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: OrbSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(suggestion.title, style: text.bodyLarge),
                    const SizedBox(height: 2),
                    Text(timeLabel, style: text.bodySmall),
                  ],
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
    );
  }
}
