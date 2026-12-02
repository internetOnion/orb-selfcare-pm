import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/exercise/need.dart';
import 'package:orb_pm/data/journey/journey_route.dart';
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
  group('JourneyCopy on the Journey page', () {
    test('TalkBack reads each Stop with its place on the route', () {
      expect(
        JourneyCopy.stopSemantics('Wat Phnom', RouteStopStatus.visited),
        'Wat Phnom, visited',
      );
      expect(
        JourneyCopy.stopSemantics('Wat Phnom', RouteStopStatus.current),
        'Wat Phnom, you are here',
      );
      expect(
        JourneyCopy.stopSemantics(
          'Royal Palace',
          RouteStopStatus.next,
          energyToGo: 15,
        ),
        'Royal Palace, next, 15 Energy to go',
      );
      expect(
        JourneyCopy.stopSemantics(
          'Royal Palace',
          RouteStopStatus.next,
          energyToGo: 0,
        ),
        'Royal Palace, next, ready to travel',
      );
      expect(
        JourneyCopy.stopSemantics('National Museum', RouteStopStatus.ahead),
        'National Museum, not reached yet',
      );
    });

    test('the bottom card names the next Stop and the Energy to go', () {
      expect(
        JourneyCopy.nextWithEnergy('Royal Palace', 15),
        'Next: Royal Palace, 15 Energy to go',
      );
    });
  });
}
