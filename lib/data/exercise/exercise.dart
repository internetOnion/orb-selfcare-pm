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
}

/// Timed segments with words: breathing, stretches, moves and sips.
final class TimedGuideSteps extends ExerciseSteps {
  const TimedGuideSteps();
}

/// Rounds with a prompt and a tap count: Notice 3 things.
final class TapToNoticeSteps extends ExerciseSteps {
  const TapToNoticeSteps();
}

/// Prompt pages for the User to write on. Nothing written is ever stored.
final class WritingPromptsSteps extends ExerciseSteps {
  const WritingPromptsSteps();
}

/// Writing prompts that end in a message the User can send from their phone.
final class MessageToSendSteps extends ExerciseSteps {
  const MessageToSendSteps();
}

/// A dimmed screen that stays on for a set time: Sleepy words.
final class DimScreenSteps extends ExerciseSteps {
  const DimScreenSteps();
}
