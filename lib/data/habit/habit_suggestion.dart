import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/copy.dart';
import 'habit.dart';

/// A Habit idea offered for one Need when the User adds a Habit (#61).
///
/// Picking it opens the setup screen pre-filled with all of these, and the
/// User can change any of them before saving.
@immutable
class HabitSuggestion {
  const HabitSuggestion({
    required this.id,
    required this.need,
    required this.title,
    required this.icon,
    required this.time,
    this.repeatDays = _everyDay,
  });

  /// A stable id, unique in the catalogue.
  final String id;
  final Need need;
  final String title;
  final HabitIcon icon;
  final HabitTime time;

  /// The ISO weekdays it repeats on: `DateTime.monday` (1) to
  /// `DateTime.sunday` (7).
  final Set<int> repeatDays;

  @override
  String toString() => 'HabitSuggestion($id)';
}

const _everyDay = <int>{
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
  DateTime.saturday,
  DateTime.sunday,
};

const _weekdays = <int>{
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
};

/// The suggested Habits bundled with the app, six for each Need.
///
/// To change one, edit its text in `HabitSuggestionCopy` and its entry in
/// [bundledHabitSuggestions].
class HabitSuggestionCatalogue {
  const HabitSuggestionCatalogue(this.suggestions);

  /// The catalogue that ships with the app.
  static const bundled = HabitSuggestionCatalogue(bundledHabitSuggestions);

  /// Every suggestion, grouped by Need in [Need] order.
  final List<HabitSuggestion> suggestions;

  /// The suggestions for [need], in display order.
  List<HabitSuggestion> forNeed(Need need) => [
    for (final suggestion in suggestions)
      if (suggestion.need == need) suggestion,
  ];
}

/// The suggested Habit catalogue. Tests can override it.
final habitSuggestionCatalogueProvider = Provider<HabitSuggestionCatalogue>(
  (ref) => HabitSuggestionCatalogue.bundled,
);

/// The 36 bundled suggestions, from the Figma file's Habits row.
const bundledHabitSuggestions = <HabitSuggestion>[
  // Calm down
  HabitSuggestion(
    id: 'slow-breaths-before-class',
    need: Need.calmDown,
    title: HabitSuggestionCopy.slowBreaths,
    icon: HabitIcon.breath,
    time: HabitTime.morning,
    repeatDays: _weekdays,
  ),
  HabitSuggestion(
    id: 'step-outside',
    need: Need.calmDown,
    title: HabitSuggestionCopy.stepOutside,
    icon: HabitIcon.sun,
    time: HabitTime.afternoon,
  ),
  HabitSuggestion(
    id: 'calm-song',
    need: Need.calmDown,
    title: HabitSuggestionCopy.calmSong,
    icon: HabitIcon.music,
    time: HabitTime.anytime,
  ),
  HabitSuggestion(
    id: 'worry-let-go',
    need: Need.calmDown,
    title: HabitSuggestionCopy.worryLetGo,
    icon: HabitIcon.notes,
    time: HabitTime.evening,
  ),
  HabitSuggestion(
    id: 'cool-water-face',
    need: Need.calmDown,
    title: HabitSuggestionCopy.coolWaterFace,
    icon: HabitIcon.shower,
    time: HabitTime.anytime,
  ),
  HabitSuggestion(
    id: 'sip-water',
    need: Need.calmDown,
    title: HabitSuggestionCopy.sipWater,
    icon: HabitIcon.water,
    time: HabitTime.anytime,
  ),
  // Sleep better
  HabitSuggestion(
    id: 'phone-away-before-bed',
    need: Need.sleepBetter,
    title: HabitSuggestionCopy.phoneAwayBeforeBed,
    icon: HabitIcon.phoneAway,
    time: HabitTime.evening,
  ),
  HabitSuggestion(
    id: 'no-phone-in-bed',
    need: Need.sleepBetter,
    title: HabitSuggestionCopy.noPhoneInBed,
    icon: HabitIcon.bed,
    time: HabitTime.evening,
  ),
  HabitSuggestion(
    id: 'bed-before-midnight',
    need: Need.sleepBetter,
    title: HabitSuggestionCopy.bedBeforeMidnight,
    icon: HabitIcon.moon,
    time: HabitTime.evening,
  ),
  HabitSuggestion(
    id: 'same-wake-time',
    need: Need.sleepBetter,
    title: HabitSuggestionCopy.sameWakeTime,
    icon: HabitIcon.alarm,
    time: HabitTime.morning,
  ),
  HabitSuggestion(
    id: 'no-coffee-after-3',
    need: Need.sleepBetter,
    title: HabitSuggestionCopy.noLateCoffee,
    icon: HabitIcon.tea,
    time: HabitTime.afternoon,
  ),
  HabitSuggestion(
    id: 'make-your-bed',
    need: Need.sleepBetter,
    title: HabitSuggestionCopy.makeBed,
    icon: HabitIcon.bed,
    time: HabitTime.morning,
  ),
  // Move
  HabitSuggestion(
    id: 'walk-10-minutes',
    need: Need.move,
    title: HabitSuggestionCopy.walkTenMinutes,
    icon: HabitIcon.walk,
    time: HabitTime.afternoon,
  ),
  HabitSuggestion(
    id: 'stretch-after-studying',
    need: Need.move,
    title: HabitSuggestionCopy.stretchAfterStudying,
    icon: HabitIcon.stretch,
    time: HabitTime.anytime,
  ),
  HabitSuggestion(
    id: 'take-the-stairs',
    need: Need.move,
    title: HabitSuggestionCopy.takeStairs,
    icon: HabitIcon.stairs,
    time: HabitTime.anytime,
  ),
  HabitSuggestion(
    id: 'ten-squats',
    need: Need.move,
    title: HabitSuggestionCopy.tenSquats,
    icon: HabitIcon.weights,
    time: HabitTime.morning,
  ),
  HabitSuggestion(
    id: 'dance-one-song',
    need: Need.move,
    title: HabitSuggestionCopy.danceOneSong,
    icon: HabitIcon.music,
    time: HabitTime.anytime,
  ),
  HabitSuggestion(
    id: 'walk-to-class',
    need: Need.move,
    title: HabitSuggestionCopy.walkToClass,
    icon: HabitIcon.walk,
    time: HabitTime.morning,
  ),
  // Be present
  HabitSuggestion(
    id: 'meal-without-phone',
    need: Need.bePresent,
    title: HabitSuggestionCopy.mealWithoutPhone,
    icon: HabitIcon.meal,
    time: HabitTime.afternoon,
  ),
  HabitSuggestion(
    id: 'notice-3-things',
    need: Need.bePresent,
    title: HabitSuggestionCopy.noticeThreeThings,
    icon: HabitIcon.eye,
    time: HabitTime.morning,
    repeatDays: _weekdays,
  ),
  HabitSuggestion(
    id: 'slow-morning-coffee',
    need: Need.bePresent,
    title: HabitSuggestionCopy.slowCoffee,
    icon: HabitIcon.tea,
    time: HabitTime.morning,
  ),
  HabitSuggestion(
    id: 'outside-without-phone',
    need: Need.bePresent,
    title: HabitSuggestionCopy.outsideWithoutPhone,
    icon: HabitIcon.park,
    time: HabitTime.afternoon,
  ),
  HabitSuggestion(
    id: 'tidy-desk',
    need: Need.bePresent,
    title: HabitSuggestionCopy.tidyDesk,
    icon: HabitIcon.tidy,
    time: HabitTime.anytime,
  ),
  HabitSuggestion(
    id: 'look-at-the-sky',
    need: Need.bePresent,
    title: HabitSuggestionCopy.lookAtSky,
    icon: HabitIcon.sun,
    time: HabitTime.anytime,
  ),
  // Connect
  HabitSuggestion(
    id: 'message-a-friend',
    need: Need.connect,
    title: HabitSuggestionCopy.messageFriend,
    icon: HabitIcon.message,
    time: HabitTime.anytime,
  ),
  HabitSuggestion(
    id: 'call-family',
    need: Need.connect,
    title: HabitSuggestionCopy.callFamily,
    icon: HabitIcon.call,
    time: HabitTime.evening,
  ),
  HabitSuggestion(
    id: 'meal-with-someone',
    need: Need.connect,
    title: HabitSuggestionCopy.mealWithSomeone,
    icon: HabitIcon.friends,
    time: HabitTime.afternoon,
  ),
  HabitSuggestion(
    id: 'say-thank-you',
    need: Need.connect,
    title: HabitSuggestionCopy.sayThankYou,
    icon: HabitIcon.heart,
    time: HabitTime.anytime,
  ),
  HabitSuggestion(
    id: 'ask-a-classmate',
    need: Need.connect,
    title: HabitSuggestionCopy.askClassmate,
    icon: HabitIcon.smile,
    time: HabitTime.anytime,
    repeatDays: _weekdays,
  ),
  HabitSuggestion(
    id: 'help-someone',
    need: Need.connect,
    title: HabitSuggestionCopy.helpSomeone,
    icon: HabitIcon.kindness,
    time: HabitTime.anytime,
  ),
  // Grow
  HabitSuggestion(
    id: 'read-10-pages',
    need: Need.grow,
    title: HabitSuggestionCopy.readTenPages,
    icon: HabitIcon.book,
    time: HabitTime.evening,
  ),
  HabitSuggestion(
    id: 'review-class-notes',
    need: Need.grow,
    title: HabitSuggestionCopy.reviewNotes,
    icon: HabitIcon.study,
    time: HabitTime.evening,
    repeatDays: _weekdays,
  ),
  HabitSuggestion(
    id: 'five-english-words',
    need: Need.grow,
    title: HabitSuggestionCopy.englishWords,
    icon: HabitIcon.idea,
    time: HabitTime.morning,
  ),
  HabitSuggestion(
    id: 'plan-top-3',
    need: Need.grow,
    title: HabitSuggestionCopy.planTopThree,
    icon: HabitIcon.checklist,
    time: HabitTime.evening,
  ),
  HabitSuggestion(
    id: 'one-thing-done-well',
    need: Need.grow,
    title: HabitSuggestionCopy.didWell,
    icon: HabitIcon.star,
    time: HabitTime.evening,
  ),
  HabitSuggestion(
    id: 'save-a-little-money',
    need: Need.grow,
    title: HabitSuggestionCopy.saveMoney,
    icon: HabitIcon.savings,
    time: HabitTime.anytime,
  ),
];
