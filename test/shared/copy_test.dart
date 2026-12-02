import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/exercise/need.dart';
import 'package:orb_pm/data/profile/profile.dart';
import 'package:orb_pm/shared/copy.dart';

void main() {
  group('HomeCopy.greetingFor', () {
    String greet(Trait trait, int? level) => HomeCopy.greetingFor(
      trait: trait,
      level: level,
      userName: 'Dara',
      pigName: 'Mochi',
    );

    test('before check-in it is the before-check-in greeting', () {
      for (final trait in Trait.values) {
        expect(
          greet(trait, null),
          HomeCopy.greetingBefore(
            trait: trait,
            userName: 'Dara',
            pigName: 'Mochi',
          ),
        );
      }
    });

    for (final trait in Trait.values) {
      for (final level in [1, 2, 3, 4, 5]) {
        test('${trait.name} at level $level has its own line', () {
          final line = greet(trait, level);
          expect(line, isNotEmpty);
          expect(line, contains('Dara'));
          expect(line, isNot(contains(r'$')));
        });
      }
    }

    test('all 15 lines are different', () {
      final lines = {
        for (final trait in Trait.values)
          for (final level in [1, 2, 3, 4, 5]) greet(trait, level),
      };
      expect(lines, hasLength(15));
    });

    test('Rough and Low never judge or sound disappointed', () {
      const banned = [
        'disappoint',
        'should',
        'again?',
        'why',
        'cheer up',
        'come on',
        'at least',
        '!',
      ];
      for (final trait in Trait.values) {
        for (final level in [1, 2]) {
          final line = greet(trait, level).toLowerCase();
          for (final word in banned) {
            expect(line, isNot(contains(word)), reason: '$trait $level');
          }
        }
      }
    });
  });

  group('NeedCopy.description (#43)', () {
    test('each Need has its own description', () {
      final descriptions = {
        for (final need in Need.values) NeedCopy.description(need),
      };
      expect(descriptions, hasLength(Need.values.length));
      expect(descriptions, everyElement(isNotEmpty));
    });
  });

  group('ExerciseIntroCopy (#43)', () {
    test('TalkBack reads the length in words', () {
      expect(
        ExerciseIntroCopy.lengthSemantics(const Duration(minutes: 1)),
        'About 1 minute',
      );
      expect(
        ExerciseIntroCopy.lengthSemantics(const Duration(minutes: 5)),
        'About 5 minutes',
      );
    });

    test('TalkBack reads whether "Why it helps" is open', () {
      expect(
        ExerciseIntroCopy.whyItHelpsSemantics(expanded: true),
        'Why it helps, expanded',
      );
      expect(
        ExerciseIntroCopy.whyItHelpsSemantics(expanded: false),
        'Why it helps, collapsed',
      );
    });
  });

  group('ExerciseFrameCopy (#44)', () {
    test('shows the time left as m:ss', () {
      expect(ExerciseFrameCopy.timeLeft(60), '1:00 left');
      expect(ExerciseFrameCopy.timeLeft(42), '0:42 left');
      expect(ExerciseFrameCopy.timeLeft(5), '0:05 left');
      expect(ExerciseFrameCopy.timeLeft(0), '0:00 left');
    });

    test('TalkBack reads the time left in words', () {
      expect(ExerciseFrameCopy.timeLeftSemantics(60), '1 minute left');
      expect(ExerciseFrameCopy.timeLeftSemantics(61), '1 minute 1 second left');
      expect(ExerciseFrameCopy.timeLeftSemantics(42), '42 seconds left');
      expect(ExerciseFrameCopy.timeLeftSemantics(0), '0 seconds left');
    });

    test('the finish screen shows the Energy earned, and the breath', () {
      expect(ExerciseFrameCopy.energyEarned(10), '+10 Energy');
      expect(ExerciseCopy.breathingRound(2, 6), 'Breath 2 of 6');
    });
  });

  group('HabitsCopy TalkBack labels (#63)', () {
    test('a Habit row reads its title and whether it is done', () {
      expect(
        HabitsCopy.rowSemantics('Walk to class', ticked: true),
        'Walk to class, done',
      );
      expect(
        HabitsCopy.rowSemantics('Walk to class', ticked: false),
        'Walk to class, not done',
      );
    });

    test("Home's Habits heading reads the count in words", () {
      expect(
        HabitsCopy.homeHeadingSemantics(2, 5),
        'Habits, 2 of 5 done today',
      );
    });

    test('a Habit group header reads its count and whether it is open', () {
      expect(
        HabitsCopy.groupSemantics('Morning', 1, expanded: true),
        'Morning, 1 Habit, expanded',
      );
      expect(
        HabitsCopy.groupSemantics('Evening', 3, expanded: false),
        'Evening, 3 Habits, collapsed',
      );
    });
  });
}
