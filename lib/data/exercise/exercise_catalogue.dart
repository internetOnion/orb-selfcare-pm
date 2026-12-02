import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/copy.dart';
import 'exercise.dart';
import 'need.dart';

/// The Exercises bundled with the app, two for each Need.
///
/// To add or fill in an Exercise, add its text to `ExerciseCopy` and its
/// entry, or its step content, to [bundledExercises].
class ExerciseCatalogue {
  const ExerciseCatalogue(this.exercises);

  /// The catalogue that ships with the app.
  static const bundled = ExerciseCatalogue(bundledExercises);

  /// Every Exercise, grouped by Need in [Need] order.
  final List<Exercise> exercises;

  /// The Exercises for [need], in display order.
  List<Exercise> forNeed(Need need) => [
    for (final exercise in exercises)
      if (exercise.need == need) exercise,
  ];

  /// The Exercise with [id], or null if there is none.
  Exercise? byId(String id) {
    for (final exercise in exercises) {
      if (exercise.id == id) return exercise;
    }
    return null;
  }
}

/// The Exercise catalogue. Tests can override it.
final exerciseCatalogueProvider = Provider<ExerciseCatalogue>(
  (ref) => ExerciseCatalogue.bundled,
);

/// The 12 bundled Exercises.
const bundledExercises = <Exercise>[
  // Calm down
  Exercise(
    id: 'one-minute-breathing',
    need: Need.calmDown,
    title: ExerciseCopy.breathingTitle,
    length: Duration(minutes: 1),
    description: ExerciseCopy.breathingDescription,
    intro: ExerciseCopy.breathingIntro,
    whyItHelps: ExerciseCopy.breathingWhy,
    steps: TimedGuideSteps(),
  ),
  Exercise(
    id: 'check-the-thought',
    need: Need.calmDown,
    title: ExerciseCopy.thoughtTitle,
    length: Duration(minutes: 5),
    description: ExerciseCopy.thoughtDescription,
    intro: ExerciseCopy.thoughtIntro,
    whyItHelps: ExerciseCopy.thoughtWhy,
    steps: WritingPromptsSteps(),
  ),
  // Sleep better
  Exercise(
    id: 'tomorrow-list',
    need: Need.sleepBetter,
    title: ExerciseCopy.tomorrowTitle,
    length: Duration(minutes: 3),
    description: ExerciseCopy.tomorrowDescription,
    intro: ExerciseCopy.tomorrowIntro,
    whyItHelps: ExerciseCopy.tomorrowWhy,
    steps: WritingPromptsSteps(),
  ),
  Exercise(
    id: 'sleepy-words',
    need: Need.sleepBetter,
    title: ExerciseCopy.sleepyTitle,
    length: Duration(minutes: 10),
    description: ExerciseCopy.sleepyDescription,
    intro: ExerciseCopy.sleepyIntro,
    whyItHelps: ExerciseCopy.sleepyWhy,
    steps: DimScreenSteps(),
  ),
  // Move
  Exercise(
    id: 'desk-stretch',
    need: Need.move,
    title: ExerciseCopy.stretchTitle,
    length: Duration(minutes: 2),
    description: ExerciseCopy.stretchDescription,
    intro: ExerciseCopy.stretchIntro,
    whyItHelps: ExerciseCopy.stretchWhy,
    steps: TimedGuideSteps(),
  ),
  Exercise(
    id: 'shake-it-out',
    need: Need.move,
    title: ExerciseCopy.shakeTitle,
    length: Duration(minutes: 2),
    description: ExerciseCopy.shakeDescription,
    intro: ExerciseCopy.shakeIntro,
    whyItHelps: ExerciseCopy.shakeWhy,
    steps: TimedGuideSteps(),
  ),
  // Be present
  Exercise(
    id: 'notice-3-things',
    need: Need.bePresent,
    title: ExerciseCopy.noticeTitle,
    length: Duration(minutes: 2),
    description: ExerciseCopy.noticeDescription,
    intro: ExerciseCopy.noticeIntro,
    whyItHelps: ExerciseCopy.noticeWhy,
    steps: TapToNoticeSteps(),
  ),
  Exercise(
    id: 'mindful-sip',
    need: Need.bePresent,
    title: ExerciseCopy.sipTitle,
    length: Duration(minutes: 3),
    description: ExerciseCopy.sipDescription,
    intro: ExerciseCopy.sipIntro,
    whyItHelps: ExerciseCopy.sipWhy,
    steps: TimedGuideSteps(),
  ),
  // Connect
  Exercise(
    id: 'thank-you-message',
    need: Need.connect,
    title: ExerciseCopy.thanksTitle,
    length: Duration(minutes: 3),
    description: ExerciseCopy.thanksDescription,
    intro: ExerciseCopy.thanksIntro,
    whyItHelps: ExerciseCopy.thanksWhy,
    steps: MessageToSendSteps(),
  ),
  Exercise(
    id: 'reach-out',
    need: Need.connect,
    title: ExerciseCopy.reachOutTitle,
    length: Duration(minutes: 3),
    description: ExerciseCopy.reachOutDescription,
    intro: ExerciseCopy.reachOutIntro,
    whyItHelps: ExerciseCopy.reachOutWhy,
    steps: MessageToSendSteps(),
  ),
  // Grow
  Exercise(
    id: 'little-wins',
    need: Need.grow,
    title: ExerciseCopy.winsTitle,
    length: Duration(minutes: 2),
    description: ExerciseCopy.winsDescription,
    intro: ExerciseCopy.winsIntro,
    whyItHelps: ExerciseCopy.winsWhy,
    steps: WritingPromptsSteps(),
  ),
  Exercise(
    id: 'little-compass',
    need: Need.grow,
    title: ExerciseCopy.compassTitle,
    length: Duration(minutes: 5),
    description: ExerciseCopy.compassDescription,
    intro: ExerciseCopy.compassIntro,
    whyItHelps: ExerciseCopy.compassWhy,
    steps: WritingPromptsSteps(),
  ),
];
