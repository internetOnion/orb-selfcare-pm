import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb_pm/data/check_in/check_in_repository.dart';
import 'package:orb_pm/data/habit/habit_repository.dart';
import 'package:orb_pm/data/habit/habit_suggestion.dart';

import '../../helpers/test_database.dart';

// The suggested Habits, six for each Need (#61).
void main() {
  group('the suggestion catalogue', () {
    late ProviderContainer container;

    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    HabitSuggestionCatalogue catalogue() =>
        container.read(habitSuggestionCatalogueProvider);

    test('has six suggestions for each of the six Needs, 36 in all', () {
      for (final need in Need.values) {
        expect(catalogue().forNeed(need), hasLength(6), reason: need.name);
      }
      expect(catalogue().suggestions, hasLength(36));
    });

    test('each suggestion has its Need, a name, an icon, days and a time', () {
      for (final need in Need.values) {
        for (final suggestion in catalogue().forNeed(need)) {
          expect(suggestion.need, need, reason: suggestion.id);
          expect(suggestion.title.trim(), isNotEmpty, reason: suggestion.id);
          expect(HabitIcon.values, contains(suggestion.icon));
          expect(suggestion.repeatDays, isNotEmpty, reason: suggestion.id);
          expect(
            suggestion.repeatDays.every((day) => day >= 1 && day <= 7),
            isTrue,
            reason: suggestion.id,
          );
          expect(HabitTime.values, contains(suggestion.time));
        }
      }
    });

    test('ids and names are unique', () {
      final suggestions = catalogue().suggestions;
      expect(suggestions.map((s) => s.id).toSet(), hasLength(36));
      expect(suggestions.map((s) => s.title).toSet(), hasLength(36));
    });

    test('each Need offers at least three different icons', () {
      for (final need in Need.values) {
        final icons = catalogue().forNeed(need).map((s) => s.icon).toSet();
        expect(icons.length, greaterThanOrEqualTo(3), reason: need.name);
      }
    });

    test('lists the Figma suggestions for a Need in order', () {
      expect(catalogue().forNeed(Need.move).map((s) => s.title), [
        'Walk for 10 minutes',
        'Stretch for 5 minutes after studying',
        'Take the stairs',
        'Do 10 squats',
        'Dance to one song',
        'Walk to class or the market',
      ]);
    });
  });

  // 2026-11-18 is a Wednesday.
  final now = DateTime(2026, 11, 18, 9, 30);

  testWidgets('a Habit added as suggested keeps every pre-filled value', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        overrideDatabase(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    container.listen(activeHabitsProvider, (_, _) {});
    final suggestion = container
        .read(habitSuggestionCatalogueProvider)
        .forNeed(Need.calmDown)
        .first;

    await container
        .read(habitRepositoryProvider)
        .add(
          title: suggestion.title,
          time: suggestion.time,
          repeatDays: suggestion.repeatDays,
          need: suggestion.need,
          icon: suggestion.icon,
        );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }

    final habit = container.read(activeHabitsProvider).requireValue.single;
    expect(habit.title, suggestion.title);
    expect(habit.need, Need.calmDown);
    expect(habit.icon, suggestion.icon);
    expect(habit.time, suggestion.time);
    expect(habit.repeatDays, suggestion.repeatDays);
    container.dispose();
  });
}
