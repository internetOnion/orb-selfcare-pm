import 'package:flutter/material.dart';

import '../../app/theme/tokens.dart';
import '../../data/exercise/exercise.dart';
import '../../shared/copy.dart';
import 'timed_guide_step.dart';

/// An Exercise's own steps: the widget for its step kind, given that
/// kind's content (#44).
///
/// Each step kind reports [onFinished] once when its steps are done; the
/// frame then moves on by itself. A kind that isn't built yet shows a
/// short note, and its Exercise's Start stays disabled
/// ([ExerciseSteps.isBuilt]), so the User normally never sees it.
class ExerciseStepsView extends StatelessWidget {
  const ExerciseStepsView({
    super.key,
    required this.steps,
    required this.onFinished,
  });

  final ExerciseSteps steps;
  final VoidCallback onFinished;

  @override
  Widget build(BuildContext context) => switch (steps) {
    final TimedGuideSteps timed when timed.isBuilt => TimedGuideStep(
      steps: timed,
      onFinished: onFinished,
    ),
    // Each kind's own ticket replaces its placeholder.
    TimedGuideSteps() ||
    TapToNoticeSteps() ||
    WritingPromptsSteps() ||
    MessageToSendSteps() ||
    DimScreenSteps() => const _StepsSoon(),
  };
}

class _StepsSoon extends StatelessWidget {
  const _StepsSoon();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(OrbSpacing.screen),
      child: Text(
        ExerciseFrameCopy.stepsSoon,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(color: OrbColors.textSecondary),
      ),
    ),
  );
}
