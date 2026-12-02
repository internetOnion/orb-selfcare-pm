import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/shell/orb_tab.dart';
import '../../app/theme/tokens.dart';
import '../../data/exercise/exercise.dart';
import '../../data/exercise/exercise_catalogue.dart';
import '../../data/exercise/why_it_helps.dart';
import '../../shared/copy.dart';
import '../exercise/exercise_routes.dart';
import 'exercise_card.dart';
import '../../shared/need_icon.dart';

/// An Exercise's intro (#43): its Need, title, length, short intro and
/// Start.
///
/// The longer "why it helps" text opens by itself the first time this
/// Exercise's intro is shown ([whyItHelpsOpensByItselfProvider]). After
/// that it stays closed behind the "Why it helps" info button.
///
/// Start opens the Exercise frame (#44). When the User leaves the
/// Exercise (closes it or taps Done), the intro closes too, so they are
/// back where they started it. For an Exercise whose steps aren't built
/// yet, Start stays disabled with a short note.
class ExerciseIntroScreen extends ConsumerStatefulWidget {
  const ExerciseIntroScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  ConsumerState<ExerciseIntroScreen> createState() =>
      _ExerciseIntroScreenState();
}

class _ExerciseIntroScreenState extends ConsumerState<ExerciseIntroScreen> {
  /// Set once the User taps the info button; until then the text follows
  /// whether this is the first visit.
  bool? _whyOpen;

  /// Set while the frame is open, so a double tap starts one run.
  var _running = false;

  Future<void> _start() async {
    if (_running) return;
    _running = true;
    final left = await ExerciseRoutes.start(context, widget.exerciseId);
    if (!mounted) return;
    _running = false;
    if (!left) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(OrbTab.space.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final exercise = ref
        .watch(exerciseCatalogueProvider)
        .byId(widget.exerciseId);
    final opensByItself =
        ref.watch(whyItHelpsOpensByItselfProvider(widget.exerciseId)).value ??
        false;
    final whyOpen = _whyOpen ?? opensByItself;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: exercise == null
            ? const SizedBox.shrink()
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        OrbSpacing.screen,
                        OrbSpacing.sm,
                        OrbSpacing.screen,
                        OrbSpacing.xl,
                      ),
                      children: [
                        _NeedLabel(exercise: exercise),
                        const SizedBox(height: OrbSpacing.sm),
                        Semantics(
                          header: true,
                          child: Text(
                            exercise.title,
                            style: text.headlineMedium?.copyWith(
                              color: OrbColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(height: OrbSpacing.md),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Semantics(
                            label: ExerciseIntroCopy.lengthSemantics(
                              exercise.length,
                            ),
                            excludeSemantics: true,
                            child: ExerciseLengthPill(length: exercise.length),
                          ),
                        ),
                        const SizedBox(height: OrbSpacing.lg),
                        Text(
                          exercise.intro,
                          style: text.bodyLarge?.copyWith(color: OrbColors.ink),
                        ),
                        const SizedBox(height: OrbSpacing.lg),
                        _WhyItHelps(
                          text: exercise.whyItHelps,
                          open: whyOpen,
                          onToggle: () => setState(() => _whyOpen = !whyOpen),
                        ),
                      ],
                    ),
                  ),
                  _StartBar(onStart: exercise.steps.isBuilt ? _start : null),
                ],
              ),
      ),
    );
  }
}

/// The Exercise's Need, small, above its title.
class _NeedLabel extends StatelessWidget {
  const _NeedLabel({required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: OrbColors.textSecondary);
    return Row(
      children: [
        Icon(
          needIcon(exercise.need),
          size: style?.fontSize,
          applyTextScaling: true,
          color: OrbColors.primary,
        ),
        const SizedBox(width: OrbSpacing.xs),
        Flexible(child: Text(NeedCopy.name(exercise.need), style: style)),
      ],
    );
  }
}

/// The "Why it helps" info button and, while open, the text below it.
///
/// The arrow turns and TalkBack reads "expanded" or "collapsed", so the
/// state never rests on colour. Opening and closing is instant when the
/// User has turned animations off.
class _WhyItHelps extends StatelessWidget {
  const _WhyItHelps({
    required this.text,
    required this.open,
    required this.onToggle,
  });

  final String text;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          container: true,
          button: true,
          expanded: open,
          // Flutter's Android bridge drops the expanded flag, so the state
          // is also in the label.
          label: ExerciseIntroCopy.whyItHelpsSemantics(expanded: open),
          excludeSemantics: true,
          onTap: onToggle,
          child: TextButton(
            key: const ValueKey('why-it-helps'),
            onPressed: onToggle,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, kMinInteractiveDimension),
              padding: const EdgeInsets.symmetric(horizontal: OrbSpacing.sm),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.info_outline_rounded),
                const SizedBox(width: OrbSpacing.sm),
                const Flexible(child: Text(ExerciseIntroCopy.whyItHelps)),
                const SizedBox(width: OrbSpacing.xs),
                Icon(
                  open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 200),
          alignment: AlignmentDirectional.topStart,
          child: open
              ? Container(
                  key: const ValueKey('why-it-helps-text'),
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: OrbSpacing.sm),
                  padding: const EdgeInsets.all(OrbSpacing.lg),
                  decoration: BoxDecoration(
                    color: OrbColors.mist,
                    borderRadius: BorderRadius.circular(OrbRadii.lg),
                  ),
                  child: Text(
                    text,
                    style: textTheme.bodyMedium?.copyWith(color: OrbColors.ink),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// Start, pinned to the bottom. With no [onStart] (the Exercise's steps
/// aren't built yet) it is disabled, with a short note.
class _StartBar extends StatelessWidget {
  const _StartBar({required this.onStart});

  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OrbSpacing.screen,
        OrbSpacing.sm,
        OrbSpacing.screen,
        OrbSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            key: const ValueKey('exercise-start'),
            onPressed: onStart,
            child: const Text(ExerciseIntroCopy.start),
          ),
          if (onStart == null) ...[
            const SizedBox(height: OrbSpacing.sm),
            Text(
              ExerciseIntroCopy.startSoon,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: OrbColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
