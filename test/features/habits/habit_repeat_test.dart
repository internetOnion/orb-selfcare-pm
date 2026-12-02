import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/habit/habit.dart';
import 'package:orb_pm/features/habits/habit_repeat.dart';
import 'package:orb_pm/features/habits/habit_suggestions.dart';

void main() {
  group('repeat presets and weekdays (PMG6-83)', () {
    test('repeatPresetFor identifies every day, weekdays, and custom', () {
      expect(repeatPresetFor(everyDayWeekdays), RepeatPreset.everyDay);
      expect(repeatPresetFor(weekdayOnlyDays), RepeatPreset.weekdays);
      expect(
        repeatPresetFor({DateTime.monday, DateTime.wednesday}),
        RepeatPreset.custom,
      );
      expect(
        repeatPresetFor({DateTime.saturday, DateTime.sunday}),
        RepeatPreset.custom,
      );
    });

    test('daysForPreset returns expected weekday sets', () {
      expect(daysForPreset(RepeatPreset.everyDay), everyDayWeekdays);
      expect(daysForPreset(RepeatPreset.weekdays), weekdayOnlyDays);
      expect(
        daysForPreset(
          RepeatPreset.custom,
          current: {DateTime.tuesday, DateTime.thursday},
        ),
        {DateTime.tuesday, DateTime.thursday},
      );
      expect(daysForPreset(RepeatPreset.custom, current: {}), everyDayWeekdays);
    });

    test('toggleWeekday adds and removes days while keeping at least one', () {
      expect(toggleWeekday({DateTime.monday}, DateTime.wednesday), {
        DateTime.monday,
        DateTime.wednesday,
      });
      expect(
        toggleWeekday({DateTime.monday, DateTime.wednesday}, DateTime.monday),
        {DateTime.wednesday},
      );
      // Refuses to clear the last remaining weekday.
      expect(toggleWeekday({DateTime.monday}, DateTime.monday), isNull);
      expect(() => toggleWeekday({DateTime.monday}, 0), throwsArgumentError);
      expect(() => toggleWeekday({DateTime.monday}, 8), throwsArgumentError);
    });

    test('formatRepeatDays produces readable labels', () {
      expect(formatRepeatDays(everyDayWeekdays), 'Every day');
      expect(formatRepeatDays(weekdayOnlyDays), 'Weekdays');
      expect(
        formatRepeatDays({
          DateTime.friday,
          DateTime.monday,
          DateTime.wednesday,
        }),
        'Mon, Wed, Fri',
      );
    });

    test('formatRepeatDays spoken uses full day names for TalkBack (#64)', () {
      expect(formatRepeatDays(everyDayWeekdays, spoken: true), 'Every day');
      expect(formatRepeatDays(weekdayOnlyDays, spoken: true), 'Weekdays');
      expect(
        formatRepeatDays({DateTime.sunday, DateTime.tuesday}, spoken: true),
        'Tuesday, Sunday',
      );
    });
  });

  group('title, gentle limit and unsaved changes (PMG6-79, PMG6-80)', () {
    test('validHabitTitle trims text and rejects blanks', () {
      expect(validHabitTitle('  Drink water  '), 'Drink water');
      expect(validHabitTitle(''), isNull);
      expect(validHabitTitle('   '), isNull);
    });

    test(
      'isOverGentleHabitLimit triggers at 8 when adding and >8 when editing',
      () {
        expect(isOverGentleHabitLimit(7, isEditing: false), isFalse);
        expect(isOverGentleHabitLimit(8, isEditing: false), isTrue);
        expect(isOverGentleHabitLimit(9, isEditing: false), isTrue);

        expect(isOverGentleHabitLimit(8, isEditing: true), isFalse);
        expect(isOverGentleHabitLimit(9, isEditing: true), isTrue);
      },
    );

    test('hasUnsavedHabitChanges detects title, time or repeat edits', () {
      expect(
        hasUnsavedHabitChanges(
          initialTitle: 'Walk',
          initialTime: HabitTime.morning,
          initialRepeatDays: everyDayWeekdays,
          currentTitle: '  Walk ',
          currentTime: HabitTime.morning,
          currentRepeatDays: {7, 6, 5, 4, 3, 2, 1},
        ),
        isFalse,
      );
      expect(
        hasUnsavedHabitChanges(
          initialTitle: 'Walk',
          initialTime: HabitTime.morning,
          initialRepeatDays: everyDayWeekdays,
          currentTitle: 'Long walk',
          currentTime: HabitTime.morning,
          currentRepeatDays: everyDayWeekdays,
        ),
        isTrue,
      );
      expect(
        hasUnsavedHabitChanges(
          initialTitle: 'Walk',
          initialTime: HabitTime.morning,
          initialRepeatDays: everyDayWeekdays,
          currentTitle: 'Walk',
          currentTime: HabitTime.evening,
          currentRepeatDays: everyDayWeekdays,
        ),
        isTrue,
      );
      expect(
        hasUnsavedHabitChanges(
          initialTitle: 'Walk',
          initialTime: HabitTime.morning,
          initialRepeatDays: everyDayWeekdays,
          currentTitle: 'Walk',
          currentTime: HabitTime.morning,
          currentRepeatDays: weekdayOnlyDays,
        ),
        isTrue,
      );
    });

    test('hasUnsavedHabitChanges detects Need or icon edits (#60)', () {
      bool changed({
        Need? initialNeed,
        Need? currentNeed,
        HabitIcon initialIcon = HabitIcon.fallback,
        HabitIcon currentIcon = HabitIcon.fallback,
      }) => hasUnsavedHabitChanges(
        initialTitle: 'Walk',
        initialTime: HabitTime.morning,
        initialRepeatDays: everyDayWeekdays,
        currentTitle: 'Walk',
        currentTime: HabitTime.morning,
        currentRepeatDays: everyDayWeekdays,
        initialNeed: initialNeed,
        currentNeed: currentNeed,
        initialIcon: initialIcon,
        currentIcon: currentIcon,
      );

      expect(changed(initialNeed: Need.move, currentNeed: Need.move), isFalse);
      expect(changed(currentNeed: Need.move), isTrue);
      expect(changed(initialNeed: Need.move), isTrue);
      expect(changed(currentIcon: HabitIcon.walk), isTrue);
    });
  });

  group('suggestedHabits (PMG6-79)', () {
    test('provides 8 unique starter Habits including ticket examples', () {
      expect(suggestedHabits, hasLength(8));
      final ids = suggestedHabits.map((s) => s.id).toSet();
      final titles = suggestedHabits.map((s) => s.title).toSet();
      expect(ids, hasLength(8));
      expect(titles, hasLength(8));
      expect(titles, contains('Drink a glass of water'));
      expect(titles, contains('Go outside for 5 minutes'));
      expect(titles, contains('Put the phone away before bed'));
      for (final s in suggestedHabits) {
        expect(s.title.trim(), isNotEmpty);
        expect(s.defaultRepeatDays, isNotEmpty);
      }
    });
  });
}
