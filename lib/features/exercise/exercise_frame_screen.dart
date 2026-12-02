import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/exercise/exercise_catalogue.dart';
import '../../data/exercise/exercise_run_repository.dart';
import '../../shared/copy.dart';
import 'exercise_finish_view.dart';
import 'exercise_routes.dart';
import 'exercise_steps_view.dart';

/// Where the frame is in an Exercise. The intro comes before, on its own
/// screen. #45 adds the Mood Rating before and after.
enum _Phase { steps, finish }

/// The Exercise frame every Exercise runs in (#44): after the intro, the
/// Exercise's own steps, then the finish screen.
///
/// The run is saved, unfinished, as soon as the frame opens. When the
/// steps report finished, the frame marks the run finished (adding
/// Exercise Energy in the same transaction) and moves on by itself.
///
/// The close button on every step, and Android back, end the run at once
/// with no confirm: it stays unfinished and earns no Energy. Close and Done
/// both return to where the Exercise was started.
class ExerciseFrameScreen extends ConsumerStatefulWidget {
  const ExerciseFrameScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  ConsumerState<ExerciseFrameScreen> createState() =>
      _ExerciseFrameScreenState();
}

class _ExerciseFrameScreenState extends ConsumerState<ExerciseFrameScreen> {
  late final Future<int> _runId;
  var _phase = _Phase.steps;
  var _finishing = false;
  var _energyEarned = 0;

  @override
  void initState() {
    super.initState();
    _runId = ref.read(exerciseRunRepositoryProvider).start(widget.exerciseId);
  }

  Future<void> _onStepsFinished() async {
    if (_finishing) return;
    _finishing = true;
    final runs = ref.read(exerciseRunRepositoryProvider);
    final earned = await runs.finish(await _runId);
    if (!mounted) return;
    setState(() {
      _phase = _Phase.finish;
      _energyEarned = earned;
    });
  }

  void _leave() => ExerciseRoutes.leave(context);

  @override
  Widget build(BuildContext context) {
    final exercise = ref
        .watch(exerciseCatalogueProvider)
        .byId(widget.exerciseId);
    final inSteps = _phase == _Phase.steps;

    return PopScope(
      canPop: false,
      // Android back closes the run on a step, and is Done on the finish
      // screen: both leave the Exercise.
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: inSteps
            ? AppBar(
                automaticallyImplyLeading: false,
                leading: IconButton(
                  key: const ValueKey('exercise-close'),
                  onPressed: _leave,
                  icon: const Icon(Icons.close_rounded),
                  tooltip: ExerciseFrameCopy.close,
                ),
                title: exercise == null ? null : Text(exercise.title),
                centerTitle: true,
              )
            : null,
        body: SafeArea(
          child: exercise == null
              ? const SizedBox.shrink()
              : inSteps
              ? ExerciseStepsView(
                  steps: exercise.steps,
                  onFinished: _onStepsFinished,
                )
              : ExerciseFinishView(energyEarned: _energyEarned, onDone: _leave),
        ),
      ),
    );
  }
}
