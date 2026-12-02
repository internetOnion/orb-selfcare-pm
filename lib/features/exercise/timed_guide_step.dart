import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/tokens.dart';
import '../../data/check_in/check_in_repository.dart' show clockProvider;
import '../../data/exercise/exercise.dart';
import '../../shared/copy.dart';
import 'timed_guide_controller.dart';

/// The Timed guide step kind (#44): timed segments with words and the time
/// left, driven by a [TimedGuideController]. Reports [onFinished] once at
/// 0:00, with no Done button.
///
/// Exercises with [TimedGuideSteps.showsCircle] (One-minute breathing) get
/// a circle that grows on a breath in and shrinks on a breath out. With
/// Android's remove-animations setting on, the circle stays still and the
/// words and timer guide alone.
class TimedGuideStep extends ConsumerStatefulWidget {
  const TimedGuideStep({
    super.key,
    required this.steps,
    required this.onFinished,
  });

  final TimedGuideSteps steps;
  final VoidCallback onFinished;

  @override
  ConsumerState<TimedGuideStep> createState() => _TimedGuideStepState();
}

class _TimedGuideStepState extends ConsumerState<TimedGuideStep>
    with SingleTickerProviderStateMixin {
  late final TimedGuideController _controller;
  late final Ticker _ticker;
  var _reported = false;

  @override
  void initState() {
    super.initState();
    _controller = TimedGuideController(
      widget.steps,
      now: ref.read(clockProvider),
    )..addListener(_onMoment);
    // The time comes from the clock; the ticker only says when to look.
    _ticker = createTicker((_) => _controller.tick());
    _controller.start();
    _ticker.start();
  }

  void _onMoment() {
    if (_reported || !_controller.moment.isFinished) return;
    _reported = true;
    _ticker.stop();
    widget.onFinished();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final steps = widget.steps;
    final roundLabel = steps.roundLabel;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final moment = _controller.moment;
        final round = moment.round;
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            OrbSpacing.screen,
            OrbSpacing.sm,
            OrbSpacing.screen,
            OrbSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (roundLabel != null)
                // Keeps its room during the lead-in, so nothing jumps when
                // the first breath starts.
                Visibility(
                  visible: round != null,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: Text(
                    roundLabel(round ?? 1, steps.rounds),
                    key: const ValueKey('timed-guide-round'),
                    textAlign: TextAlign.center,
                    style: text.titleMedium?.copyWith(
                      color: OrbColors.textSecondary,
                    ),
                  ),
                ),
              Expanded(
                child: steps.showsCircle
                    ? _BreathingCircle(moment: moment)
                    : Center(
                        child: moment.isLeadIn
                            ? _Countdown(seconds: moment.segmentSecondsLeft)
                            : null,
                      ),
              ),
              const SizedBox(height: OrbSpacing.xl),
              Semantics(
                liveRegion: true,
                child: Text(
                  moment.segment.words,
                  key: const ValueKey('timed-guide-words'),
                  textAlign: TextAlign.center,
                  style: text.headlineMedium?.copyWith(color: OrbColors.ink),
                ),
              ),
              const SizedBox(height: OrbSpacing.sm),
              Semantics(
                label: ExerciseFrameCopy.timeLeftSemantics(moment.secondsLeft),
                excludeSemantics: true,
                child: Text(
                  ExerciseFrameCopy.timeLeft(moment.secondsLeft),
                  key: const ValueKey('timed-guide-time-left'),
                  textAlign: TextAlign.center,
                  style: text.titleMedium?.copyWith(
                    color: OrbColors.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The circle that grows as the User breathes in and shrinks as they
/// breathe out. During the lead-in it shows the countdown, small.
///
/// It is drawn from the guide's moment on every frame, so it never runs
/// ahead of the timer. It is decoration: the words say what to do.
class _BreathingCircle extends StatelessWidget {
  const _BreathingCircle({required this.moment});

  final TimedGuideMoment moment;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final eased = Curves.easeInOut.transform(moment.progress.clamp(0, 1));
    final fullness = still
        ? OrbSizes.breathingCircleStill
        : switch (moment.isLeadIn ? CircleCue.still : moment.segment.circle) {
            CircleCue.grow => _between(eased),
            CircleCue.shrink => _between(1 - eased),
            CircleCue.still => OrbSizes.breathingCircleSmallest,
          };

    return LayoutBuilder(
      builder: (context, constraints) {
        final largest = math.min(constraints.maxWidth, constraints.maxHeight);
        return Center(
          child: Container(
            width: largest,
            height: largest,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: OrbColors.mist,
              border: Border.all(color: OrbColors.border),
            ),
            alignment: Alignment.center,
            child: Container(
              key: const ValueKey('breathing-circle'),
              width: largest * fullness,
              height: largest * fullness,
              // Sapphire on mist keeps the circle's edge well above 3:1.
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: OrbColors.primary,
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(OrbSpacing.lg),
              child: moment.isLeadIn
                  ? _Countdown(
                      seconds: moment.segmentSecondsLeft,
                      color: OrbColors.surface,
                    )
                  : null,
            ),
          ),
        );
      },
    );
  }

  static double _between(double t) =>
      OrbSizes.breathingCircleSmallest +
      (1 - OrbSizes.breathingCircleSmallest) * t;
}

/// The lead-in's countdown number: 3, 2, 1. The words beside it ("Get
/// comfortable") are what TalkBack reads.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.seconds, this.color = OrbColors.ink});

  final int seconds;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: FittedBox(
        child: Text(
          '$seconds',
          key: const ValueKey('timed-guide-countdown'),
          style: Theme.of(context).textTheme.displayMedium?.copyWith(
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
