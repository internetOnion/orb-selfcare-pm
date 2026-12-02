import 'package:flutter/foundation.dart';

import 'need.dart';

/// A short guided self-care technique from the bundled catalogue.
///
/// Every Exercise is content plus one step kind: [steps] is that kind,
/// holding the content its steps need.
@immutable
class Exercise {
  const Exercise({
    required this.id,
    required this.need,
    required this.title,
    required this.length,
    required this.description,
    required this.intro,
    required this.whyItHelps,
    required this.steps,
  });

  /// A stable id, safe to store (for example on an Exercise run).
  final String id;
  final Need need;
  final String title;

  /// About how long it takes, shown on its card.
  final Duration length;

  /// One line for its card on Space.
  final String description;

  /// The short text on its intro screen.
  final String intro;

  /// The longer "why it helps" text.
  final String whyItHelps;

  /// The step kind it runs on, with that kind's content.
  final ExerciseSteps steps;

  @override
  String toString() => 'Exercise($id)';
}

/// The step kind an Exercise runs on, and the content for it.
///
/// There are five kinds, each a widget driven entirely by this content.
/// Each Exercise's own ticket adds the fields its kind needs.
sealed class ExerciseSteps {
  const ExerciseSteps();

  /// Whether this kind and its content are built, so the Exercise can be
  /// started. Until then its intro keeps Start disabled.
  bool get isBuilt;
}

/// What the breathing circle does during a [TimedSegment].
enum CircleCue {
  /// No circle, or it stays as it is.
  still,

  /// Grows over the segment, as the User breathes in.
  grow,

  /// Shrinks over the segment, as the User breathes out.
  shrink,
}

/// One timed part of a [TimedGuideSteps]: words to follow for [length].
@immutable
final class TimedSegment {
  const TimedSegment({
    required this.words,
    required this.length,
    this.circle = CircleCue.still,
    this.round,
  });

  /// What the User does now, such as "Breathe in".
  final String words;
  final Duration length;

  /// What the breathing circle does, for Exercises that show one.
  final CircleCue circle;

  /// Which round (from 1) this segment belongs to, such as the breath
  /// number, or null if it is not part of a round.
  final int? round;
}

/// Timed segments with words: breathing, stretches, moves and sips.
///
/// An optional [leadIn] (such as a "Get comfortable" countdown) comes
/// first; it is not part of the Exercise's length. The [segments] then run
/// one after another, and together they last the Exercise's length.
final class TimedGuideSteps extends ExerciseSteps {
  const TimedGuideSteps({
    this.leadIn,
    this.segments = const [],
    this.showsCircle = false,
    this.roundLabel,
  });

  /// A short countdown before the [segments], or null for none.
  final TimedSegment? leadIn;

  /// The timed segments, in order.
  final List<TimedSegment> segments;

  /// Whether a circle grows and shrinks with the segments' [CircleCue]s
  /// (One-minute breathing).
  final bool showsCircle;

  /// The words for which round the User is on, such as "Breath 2 of 6",
  /// or null to show no round.
  final String Function(int round, int rounds)? roundLabel;

  /// How long the [segments] last together, without the [leadIn].
  Duration get length =>
      segments.fold(Duration.zero, (sum, s) => sum + s.length);

  /// How many rounds the [segments] hold: the highest [TimedSegment.round].
  int get rounds =>
      segments.fold(0, (most, s) => (s.round ?? 0) > most ? s.round! : most);

  @override
  bool get isBuilt => segments.isNotEmpty;
}

/// Rounds with a prompt and a tap count: Notice 3 things.
final class TapToNoticeSteps extends ExerciseSteps {
  const TapToNoticeSteps();

  @override
  bool get isBuilt => false;
}

/// Prompt pages for the User to write on. Nothing written is ever stored.
final class WritingPromptsSteps extends ExerciseSteps {
  const WritingPromptsSteps();

  @override
  bool get isBuilt => false;
}

/// Writing prompts that end in a message the User can send from their phone.
final class MessageToSendSteps extends ExerciseSteps {
  const MessageToSendSteps();

  @override
  bool get isBuilt => false;
}

/// A dimmed screen that stays on for a set time: Sleepy words.
final class DimScreenSteps extends ExerciseSteps {
  const DimScreenSteps();

  @override
  bool get isBuilt => false;
}
