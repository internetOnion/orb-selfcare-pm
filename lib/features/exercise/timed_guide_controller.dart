import 'package:flutter/foundation.dart';

import '../../data/exercise/exercise.dart';

/// Where a Timed guide is at one moment: the segment, how far into it,
/// and the time left. Built only by [TimedGuideMoment.at].
@immutable
class TimedGuideMoment {
  const TimedGuideMoment._({
    required this.segment,
    required this.segmentIndex,
    required this.progress,
    required this.segmentSecondsLeft,
    required this.secondsLeft,
    required this.isFinished,
  });

  /// Where [steps] is [elapsed] after Start.
  factory TimedGuideMoment.at(TimedGuideSteps steps, Duration elapsed) {
    assert(steps.segments.isNotEmpty, 'A Timed guide needs segments');
    var rest = elapsed.isNegative ? Duration.zero : elapsed;
    final total = steps.length;
    final leadIn = steps.leadIn;
    if (leadIn != null && rest < leadIn.length) {
      return TimedGuideMoment._(
        segment: leadIn,
        segmentIndex: null,
        progress: _fraction(rest, leadIn.length),
        segmentSecondsLeft: _ceilSeconds(leadIn.length - rest),
        secondsLeft: _ceilSeconds(total),
        isFinished: false,
      );
    }
    if (leadIn != null) rest -= leadIn.length;
    final secondsLeft = rest >= total ? 0 : _ceilSeconds(total - rest);
    for (final (i, segment) in steps.segments.indexed) {
      if (rest < segment.length) {
        return TimedGuideMoment._(
          segment: segment,
          segmentIndex: i,
          progress: _fraction(rest, segment.length),
          segmentSecondsLeft: _ceilSeconds(segment.length - rest),
          secondsLeft: secondsLeft,
          isFinished: false,
        );
      }
      rest -= segment.length;
    }
    // Past the end: the last segment, complete.
    return TimedGuideMoment._(
      segment: steps.segments.last,
      segmentIndex: steps.segments.length - 1,
      progress: 1,
      segmentSecondsLeft: 0,
      secondsLeft: 0,
      isFinished: true,
    );
  }

  /// The segment the User follows now: the lead-in, or one of the steps'
  /// segments.
  final TimedSegment segment;

  /// The index of [segment] in the steps' segments, or null during the
  /// lead-in.
  final int? segmentIndex;

  /// Whether this is the lead-in countdown before the segments.
  bool get isLeadIn => segmentIndex == null;

  /// How far into [segment], from 0 to 1.
  final double progress;

  /// Whole seconds left in [segment], rounded up: 3, 2, 1.
  final int segmentSecondsLeft;

  /// Whole seconds left in the Exercise, without the lead-in, rounded up,
  /// so it shows 0:00 only at the very end.
  final int secondsLeft;

  /// Which round the User is on, such as the breath number, or null.
  int? get round => segment.round;

  /// Whether every segment has run. The frame then moves on by itself.
  final bool isFinished;

  static double _fraction(Duration part, Duration whole) =>
      whole <= Duration.zero ? 1 : part.inMicroseconds / whole.inMicroseconds;

  static int _ceilSeconds(Duration d) =>
      (d.inMicroseconds + Duration.microsecondsPerSecond - 1) ~/
      Duration.microsecondsPerSecond;
}

/// Runs a Timed guide's segments against the clock (#44). A plain Dart
/// state object, with no widgets, so its timing is unit-tested directly.
///
/// The widget calls [tick] on every frame; the controller reads the time
/// from [now] (the app's clock provider), so tests move time by hand. It
/// notifies its listeners on every tick while running, and stops moving
/// once [TimedGuideMoment.isFinished].
///
/// Pause, resume and pausing when the app goes to the background come in
/// #46: they can keep the time run so far and restart [_runningSince].
class TimedGuideController extends ChangeNotifier {
  TimedGuideController(this.steps, {required this._now})
    : _moment = TimedGuideMoment.at(steps, Duration.zero);

  final TimedGuideSteps steps;
  final DateTime Function() _now;

  /// When the guide started, or null before [start] and once finished.
  DateTime? _runningSince;

  TimedGuideMoment _moment;

  /// Where the guide is now, as of the last [start] or [tick].
  TimedGuideMoment get moment => _moment;

  /// Starts the first segment (or the lead-in) now. Calling it again does
  /// nothing.
  void start() {
    if (_runningSince != null || _moment.isFinished) return;
    _runningSince = _now();
    _update();
  }

  /// Reads the clock and moves the guide on.
  void tick() {
    if (_runningSince == null || _moment.isFinished) return;
    _update();
  }

  void _update() {
    _moment = TimedGuideMoment.at(steps, _now().difference(_runningSince!));
    if (_moment.isFinished) _runningSince = null;
    notifyListeners();
  }
}
