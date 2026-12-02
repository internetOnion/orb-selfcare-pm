import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/exercise/exercise.dart';
import 'package:orb_pm/data/exercise/exercise_catalogue.dart';
import 'package:orb_pm/data/exercise/need.dart';

void main() {
  late ProviderContainer container;

  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  ExerciseCatalogue catalogue() => container.read(exerciseCatalogueProvider);

  List<String> titlesFor(Need need) => [
    for (final exercise in catalogue().forNeed(need)) exercise.title,
  ];

  test('lists exactly two Exercises for each of the six Needs', () {
    expect(Need.values, hasLength(6));
    for (final need in Need.values) {
      expect(catalogue().forNeed(need), hasLength(2), reason: need.name);
    }
    expect(catalogue().exercises, hasLength(12));
  });

  test('each Need holds the Exercises from the spec, in order', () {
    expect(titlesFor(Need.calmDown), [
      'One-minute breathing',
      'Check the thought',
    ]);
    expect(titlesFor(Need.sleepBetter), ['Tomorrow list', 'Sleepy words']);
    expect(titlesFor(Need.move), ['Desk stretch', 'Shake it out']);
    expect(titlesFor(Need.bePresent), ['Notice 3 things', 'Mindful sip']);
    expect(titlesFor(Need.connect), ['Thank-you message', 'Reach out']);
    expect(titlesFor(Need.grow), ['Little wins', 'Little compass']);
  });

  test('each Exercise runs on the step kind from the spec', () {
    Type kindOf(String id) => catalogue().byId(id)!.steps.runtimeType;

    for (final id in [
      'one-minute-breathing',
      'desk-stretch',
      'shake-it-out',
      'mindful-sip',
    ]) {
      expect(kindOf(id), TimedGuideSteps, reason: id);
    }
    expect(kindOf('notice-3-things'), TapToNoticeSteps);
    for (final id in [
      'check-the-thought',
      'tomorrow-list',
      'little-wins',
      'little-compass',
    ]) {
      expect(kindOf(id), WritingPromptsSteps, reason: id);
    }
    for (final id in ['thank-you-message', 'reach-out']) {
      expect(kindOf(id), MessageToSendSteps, reason: id);
    }
    expect(kindOf('sleepy-words'), DimScreenSteps);
  });

  test('every Exercise has a unique id and all its text', () {
    final exercises = catalogue().exercises;
    expect({for (final e in exercises) e.id}, hasLength(exercises.length));
    for (final e in exercises) {
      expect(e.title, isNotEmpty, reason: e.id);
      expect(e.description, isNotEmpty, reason: e.id);
      expect(e.intro, isNotEmpty, reason: e.id);
      expect(e.whyItHelps, isNotEmpty, reason: e.id);
      expect(e.length, greaterThan(Duration.zero), reason: e.id);
      expect(catalogue().byId(e.id), same(e));
    }
  });

  test('an unknown id finds no Exercise', () {
    expect(catalogue().byId('not-an-exercise'), isNull);
  });
}
