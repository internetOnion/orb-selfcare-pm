/// All user-facing text, in one place so it can be reviewed and later
/// translated (Khmer).
///
/// PMG6-52 adds the trait greetings and the rest of the onboarding and
/// check-in text here.
library;

import '../app/theme/tokens.dart';
import '../data/habit/habit.dart';
import '../data/profile/profile.dart';
import '../features/check_in/mood_level.dart';
import 'pig_pose.dart';

/// Text for the onboarding screens (N1 to N4).
abstract final class OnboardingCopy {
  // N1 Meet your companion
  static const meetTitle = "Hi! I'm your new companion";
  static const meetPromises = [
    'One small check-in a day is enough',
    "We'll travel across Cambodia together",
    'Everything stays on your phone',
  ];
  static const meetButton = "Let's begin";
  static const meetFootnote = 'Takes about a minute';

  // N2 Name your companion
  static const nameTitle = 'What would you like to call me?';
  static const nameHint = 'Give me a name';
  static const nameHelper =
      'I picked one for you. Keep it, change it, or try another.';
  static const nameSuggest = 'Suggest another name';
  static const nameMaxLength = 20;

  /// Suggested pig names. The first is the default.
  static const pigNames = [
    'Bao',
    'Mochi',
    'Sokha',
    'Bopha',
    'Kiri',
    'Mango',
    'Nom',
    'Lotus',
    'Pepper',
    'Dumpling',
    'Tuk Tuk',
    'Kampot',
  ];

  // N3 Companion trait
  static const traitTitle = 'What am I like?';
  static const traitSubtitle =
      "Pick my personality for good days. On hard days, I'm always gentle.";
  static const traitName = {
    Trait.gentle: 'Gentle',
    Trait.cheerful: 'Cheerful',
    Trait.playful: 'Playful',
  };
  static const traitDescription = {
    Trait.gentle: 'Calm and soft, never in a hurry',
    Trait.cheerful: 'Bright, celebrates small wins',
    Trait.playful: 'A bit silly, here to make you smile',
  };

  /// A line in each trait's voice, shown on its card.
  static const traitSample = {
    Trait.gentle: "“Whenever you're ready, I'm here.”",
    Trait.cheerful: '“Yay! You showed up today!”',
    Trait.playful: '“Psst… I saved you a spot.”',
  };

  // N4 Your name
  static String youIntro(String pigName) => "Nice to meet you. I'm $pigName!";
  static const youTitle = "And what's your name?";
  static const youHint = 'Your first name or nickname';
  static const youHelper =
      "I'll use it when I talk to you. Only you will see it.";
  static const saveFailed = "I couldn't save that. Please try again.";

  // N15 Day one done
  static const dayOneTitle = 'Day one, done!';
  static const dayOneButton = 'Go to Home';

  /// The pig's line on N15, in its trait's voice.
  ///
  /// On a Rough or Low first check-in every trait speaks gently: the pig
  /// stays close and never sounds disappointed.
  static String dayOneLine({
    required Trait trait,
    required int level,
    required String userName,
  }) {
    if (level <= 2) {
      return "Thank you for telling me, $userName. Hard days count too, "
          "and I'm right here with you. Let's go home and take it slow.";
    }
    return switch (trait) {
      Trait.gentle =>
        'Thank you for telling me how you feel, $userName. '
            "That's day one, and it counts. Let's go home together.",
      Trait.cheerful =>
        'You did it, $userName! Your first check-in is in. '
            "I'm so happy we started. Let's go see our home!",
      Trait.playful =>
        'Ding ding! Day one unlocked, $userName. '
            "I'm putting this in my scrapbook. Race you home?",
    };
  }

  // Shared
  static const back = 'Back';
  static const next = 'Next';
  static String progress(int step, int total) => 'Step $step of $total';
}

/// Text for the Home tab.
abstract final class HomeCopy {
  static const title = 'Orb';
  static const checkIn = 'Check in';

  /// What the pig says before today's check-in, in its trait's voice.
  static String greetingBefore({
    required Trait trait,
    required String userName,
    required String pigName,
  }) {
    return switch (trait) {
      Trait.gentle =>
        "Hi $userName, it's $pigName. Whenever you're ready, "
            "tell me how today feels.",
      Trait.cheerful =>
        "Hey $userName! $pigName here. I can't wait to hear "
            'how your day is going!',
      Trait.playful =>
        'Psst, $userName… $pigName saved you a spot. '
            'How are we feeling today?',
    };
  }

  /// What the pig says on Home: [greetingBefore] until today's check-in,
  /// then a line for today's [level] (1 Rough to 5 Great) in the trait's
  /// voice.
  ///
  /// On Rough and Low the pig is warm and stays close. It never judges,
  /// guilt-trips or sounds disappointed.
  static String greetingFor({
    required Trait trait,
    required int? level,
    required String userName,
    required String pigName,
  }) {
    if (level == null) {
      return greetingBefore(trait: trait, userName: userName, pigName: pigName);
    }
    return switch ((trait, level)) {
      // Rough
      (Trait.gentle, 1) =>
        "Thank you for telling me, $userName. Today sounds heavy. "
            "I'm right here, and we can take it slowly.",
      (Trait.cheerful, 1) =>
        "That sounds like a really hard day, $userName. "
            "$pigName's staying right by your side.",
      (Trait.playful, 1) =>
        "No jokes today, $userName. Just me, sitting close. "
            "You don't have to do anything else.",
      // Low
      (Trait.gentle, 2) =>
        "A low day is still a day you showed up, $userName. "
            "Be soft with yourself. I'm here.",
      (Trait.cheerful, 2) =>
        "Thanks for being honest, $userName. Low days pass, "
            "and I'll keep you company until this one does.",
      (Trait.playful, 2) =>
        "Low battery day? That's okay, $userName. "
            "$pigName will hold the snacks while you rest.",
      // Okay
      (Trait.gentle, 3) =>
        'An okay day is a good place to be, $userName. '
            "Let's keep it gentle.",
      (Trait.cheerful, 3) =>
        "Okay is great, $userName! Steady days count. "
            "Proud of you for checking in.",
      (Trait.playful, 3) =>
        'Okay-ish? $pigName approves, $userName. '
            'Solid, steady, snack-worthy.',
      // Good
      (Trait.gentle, 4) =>
        "I'm glad today feels good, $userName. "
            "Let's notice what helped.",
      (Trait.cheerful, 4) =>
        'Yay, a good day, $userName! '
            "That's made $pigName's tail wiggle.",
      (Trait.playful, 4) =>
        'Good day detected, $userName! '
            "$pigName is doing a tiny happy dance.",
      // Great
      (Trait.gentle, _) =>
        'What a lovely day, $userName. '
            'I hope you can hold onto this feeling.',
      (Trait.cheerful, _) =>
        "A great day, $userName! I'm cheering so loud for you!",
      (Trait.playful, _) =>
        "Great?! Okay, $pigName is doing cartwheels, $userName. "
            'Tell me everything!',
    };
  }

  static const editCheckIn = "Edit today's check-in";

  /// What TalkBack reads for the pig on Home.
  static String pigSemantics(String pigName, PigPose pose) {
    final name = pigName.isEmpty ? 'Your pig companion' : pigName;
    return switch (pose) {
      PigPose.curious => '$name, your pig companion, waiting for you',
      PigPose.comforting => '$name, opening its arms to comfort you',
      PigPose.listening => '$name, listening closely',
      PigPose.calm => '$name, calm and settled',
      PigPose.joyful => '$name, happy with you',
      PigPose.cheering => '$name, cheering for you',
      PigPose.hello => '$name, waving hello',
    };
  }

  // Today card
  static const todayLabel = 'Today';
  static String todayCheckedInAt(String time) =>
      'Checked in at $time · Tap to edit';
  static const todayEmptyTitle = 'No check-in yet today';
  static const todayEmptyBody = 'One tap is enough. It takes a few seconds.';

  /// The debug-only line for checking Energy by hand (#33, ADR 0002).
  /// Never shown in release builds.
  static String debugEnergyTotal(int total) => 'Energy total: $total (debug)';
}

/// Text for the daily check-in.
abstract final class CheckInCopy {
  static const title = 'Today';
  static const editTitle = 'Edit today';

  // First check-in inside onboarding (N12, N13)
  static const firstTitle = 'Your first check-in';
  static const firstQuestion = 'How are you feeling right now?';
  static const continueLabel = 'Continue';
  static const skip = 'Skip';
  static const question = 'How are you feeling today?';
  static const reassurance = "Pick what fits. There's no wrong answer.";
  static const done = 'Done';
  static const saved = "Saved. That's enough for today, or add a little more.";
  static const saveFailed = "I couldn't save that. Please try again.";

  static const levelName = {
    MoodLevel.rough: 'Rough',
    MoodLevel.low: 'Low',
    MoodLevel.okay: 'Okay',
    MoodLevel.good: 'Good',
    MoodLevel.great: 'Great',
  };

  // Optional emotion (PMG6-59)
  static const emotionTitle = 'Want to name it?';
  static const emotionHint = 'Optional. Tap again to clear.';

  static const emotionName = {
    Mood.happy: 'Happy',
    Mood.excited: 'Excited',
    Mood.loved: 'Loved',
    Mood.surprised: 'Surprised',
    Mood.peaceful: 'Peaceful',
    Mood.okay: 'Okay',
    Mood.tired: 'Tired',
    Mood.sleepy: 'Sleepy',
    Mood.angry: 'Angry',
    Mood.anxious: 'Anxious',
    Mood.stressed: 'Stressed',
    Mood.sad: 'Sad',
    Mood.disappointed: 'Disappointed',
    Mood.numb: 'Numb',
  };

  // Note and tags (PMG6-60)
  static const noteHint = 'Add a note (optional)';
  static const noteMaxLength = 500;
  static const tagsTitle = "What's it about?";
  static const moreTags = 'More tags';
  static const fewerTags = 'Fewer tags';

  /// A level as a feeling, e.g. "Feeling Low": what TalkBack reads for a
  /// level face, and the label on Home's Today card.
  static String levelSemantics(MoodLevel level) =>
      'Feeling ${levelName[level]}';
}

/// Text for the Journey: the Stops and Home's Journey card (#35).
abstract final class JourneyCopy {
  /// The Province every Stop is in, for now.
  static const phnomPenh = 'Phnom Penh';

  // The Stops, in route order. The names are real; the sentences, fun
  // facts and photo credits are placeholders until the real Stop content
  // lands (#41). Each one says so, so nothing made up reaches a User as
  // a fact.
  static const watPhnom = 'Wat Phnom';
  static const royalPalace = 'Royal Palace';
  static const nationalMuseum = 'National Museum';
  static const independenceMonument = 'Independence Monument';
  static const placeholderSentences = [
    'Placeholder: a few plain sentences about this place come later.',
    'Placeholder: the real text is still being written and checked.',
  ];
  static const placeholderFunFact =
      'Placeholder: a checked fun fact about this place comes later.';
  static const placeholderPhotoCredit = 'Placeholder: no photo yet.';

  /// The Journey card's title while the Companion waits at [stop].
  static String visiting(String stop) => 'Visiting $stop';

  /// Under the bar: how full it is, for example "10 of 40 to travel on".
  static String toTravelOn(int energy, int needed) =>
      '$energy of $needed to travel on';

  /// Under the bar, beside [toTravelOn]: where the Companion goes next.
  static String nextStop(String stop) => 'Next: $stop';

  /// What TalkBack reads for the bar, for example
  /// "25 of 40 Energy to Royal Palace".
  static String barSemantics(int energy, int needed, String nextStop) =>
      '$energy of $needed Energy to $nextStop';
}

/// Text for the Habits tab and today's Habits on Home
/// (PMG6-78, PMG6-81, PMG6-82, #63).
abstract final class HabitsCopy {
  static const title = 'Habits';
  static const add = 'Add habit';
  static const doneGroup = 'Done';

  static String progress(int done, int total) => '$done of $total';

  /// What TalkBack reads for the Habits heading on Home (#63), e.g.
  /// "Habits, 2 of 5 done today".
  static String homeHeadingSemantics(int done, int total) =>
      '$title, $done of $total done today';

  /// What TalkBack reads for a Habit group header, with its open or closed
  /// state in the words, e.g. "Morning, 1 Habit, expanded".
  static String groupSemantics(
    String name,
    int count, {
    required bool expanded,
  }) =>
      '$name, $count ${count == 1 ? 'Habit' : 'Habits'}, '
      '${expanded ? 'expanded' : 'collapsed'}';

  static const timeName = {
    HabitTime.morning: 'Morning',
    HabitTime.afternoon: 'Afternoon',
    HabitTime.evening: 'Evening',
    HabitTime.anytime: 'Anytime',
  };

  /// What TalkBack reads for a Habit row, e.g. "Drink water, not done".
  static String rowSemantics(String title, {required bool ticked}) =>
      ticked ? '$title, done' : '$title, not done';

  /// Tooltip and TalkBack label for a row's Edit and Delete menu (PMG6-80).
  static String rowMenu(String title) => 'Edit or delete $title';

  // Kind messages (PMG6-82)
  static const startSmall =
      "Start small: add one thing you'd like to do for yourself";
  static const allDoneToday = 'All done for today';
  static const nothingDue = 'Nothing due today';

  // Tick and undo (PMG6-81)
  static const tickedSnackbar = 'Nice, done';
  static const undo = 'Undo';
}

/// Text for adding, editing, deleting and repeating Habits
/// (PMG6-79, PMG6-80, PMG6-83).
abstract final class HabitSetupCopy {
  // Adding a Habit by Need (#61)
  static const addTitle = 'Add a Habit';
  static const needPickerTitle = 'What would you like to care for?';
  static const needPickerIntro =
      'Pick a Need to see a few small ideas, or write your own.';
  static const needPickerOr = 'or';
  static const createMyOwn = 'Create my own Habit';
  static const createMyOwnSubtitle = 'Write a Habit in your own words';
  static const openNeedHint = 'see suggested Habits';
  static const setUpSuggestionHint = 'set up this Habit';
  static const setUpOwnHint = 'set up your own Habit';

  /// The heading above a Need's suggested Habits.
  static String suggestionsTitle(Need need) => switch (need) {
    Need.calmDown => 'How would you like to calm down?',
    Need.sleepBetter => 'How would you like to sleep better?',
    Need.move => 'How would you like to move?',
    Need.bePresent => 'How would you like to be present?',
    Need.connect => 'How would you like to connect?',
    Need.grow => 'How would you like to grow?',
  };
  static const suggestionsIntro =
      'Pick one to start with. You can change anything before you add it.';
  static const addMyOwn = 'Add my own';
  static const addMyOwnSubtitle = 'Write your own Habit for this Need';

  /// A suggestion's second line, e.g. "Every day · Morning".
  static String suggestionDetails(String repeat, String time) =>
      '$repeat · $time';

  // Setup screen (PMG6-79, PMG6-80, PMG6-83)
  static const setupAddTitle = 'New Habit';
  static const setupEditTitle = 'Edit Habit';
  static const nameLabel = 'Name';
  static const nameHint = 'e.g. ${HabitSuggestionCopy.readTenPages}';
  static const nameEmptyError = 'Give your Habit a name first.';
  static const nameMaxLength = 60;

  static const repeatLabel = 'Repeat';
  static const repeatEveryDay = 'Every day';
  static const repeatWeekdays = 'Weekdays';
  static const repeatCustom = 'Choose days';
  static const atLeastOneDayNote = 'Pick at least one day.';
  static const repeatPastTicksNote =
      'Changes start today and keep your past ticks.';

  static const weekdayShort = {
    DateTime.monday: 'Mon',
    DateTime.tuesday: 'Tue',
    DateTime.wednesday: 'Wed',
    DateTime.thursday: 'Thu',
    DateTime.friday: 'Fri',
    DateTime.saturday: 'Sat',
    DateTime.sunday: 'Sun',
  };

  static const weekdayFull = {
    DateTime.monday: 'Monday',
    DateTime.tuesday: 'Tuesday',
    DateTime.wednesday: 'Wednesday',
    DateTime.thursday: 'Thursday',
    DateTime.friday: 'Friday',
    DateTime.saturday: 'Saturday',
    DateTime.sunday: 'Sunday',
  };

  static const timeLabel = 'Time of day';
  static const timeName = HabitsCopy.timeName;

  // Need and icon (#60)
  static const needLabel = 'Need';
  static const needHelp = 'Optional: what this Habit helps you with.';
  static const needNone = 'None';
  static const iconLabel = 'Icon';

  /// Shown softly when the user has reached or passed [limit] active Habits —
  /// never a block.
  static String overLimitNote(
    int activeCount, {
    required int limit,
    required bool isEditing,
  }) {
    if (!isEditing && activeCount == limit) {
      return 'You already have $limit active Habits. Keeping your list small '
          'makes it easier to stick with — you can still add this one.';
    }
    return 'You have $activeCount active Habits. Keeping your list small '
        'makes it easier to stick with — there is no limit.';
  }

  static const addButton = 'Add Habit';
  static const saveButton = 'Save changes';
  static const saveFailed = "I couldn't save that. Please try again.";
  static const loadFailed = "I couldn't load that Habit. Please try again.";
  static const retry = 'Try again';

  // Edit / discard / delete (PMG6-80)
  static const editAction = 'Edit Habit';
  static const deleteAction = 'Delete Habit';
  static const discardTitle = 'Discard changes?';
  static const discardBody = 'Your edits have not been saved yet.';
  static const keepEditing = 'Keep editing';
  static const discardConfirm = 'Discard';
  static const deleteTitle = 'Delete Habit?';
  static String deleteBody(String title) =>
      '"$title" will disappear from your Habits. Past ticks stay saved.';
  static const cancel = 'Cancel';
  static const deleteConfirm = 'Delete';
  static const habitNotFound = 'That Habit could not be found.';
}

/// The titles of the suggested Habits, six for each Need (#61), from the
/// Figma file's Habits row.
abstract final class HabitSuggestionCopy {
  // Calm down
  static const slowBreaths = 'Take 3 slow breaths before class';
  static const stepOutside = 'Step outside for 5 minutes';
  static const calmSong = 'Listen to one calm song';
  static const worryLetGo = 'Write down one worry and let it go';
  static const coolWaterFace = 'Wash your face with cool water';
  static const sipWater = 'Sip a glass of water slowly';

  // Sleep better
  static const phoneAwayBeforeBed = 'Put your phone away 30 minutes before bed';
  static const noPhoneInBed = 'No phone in bed';
  static const bedBeforeMidnight = 'Go to bed before midnight';
  static const sameWakeTime = 'Wake up at the same time';
  static const noLateCoffee = 'No coffee after 3 pm';
  static const makeBed = 'Make your bed in the morning';

  // Move
  static const walkTenMinutes = 'Walk for 10 minutes';
  static const stretchAfterStudying = 'Stretch for 5 minutes after studying';
  static const takeStairs = 'Take the stairs';
  static const tenSquats = 'Do 10 squats';
  static const danceOneSong = 'Dance to one song';
  static const walkToClass = 'Walk to class or the market';

  // Be present
  static const mealWithoutPhone = 'Eat one meal without your phone';
  static const noticeThreeThings = 'Notice 3 things on the way to class';
  static const slowCoffee = 'Drink your morning coffee slowly';
  static const outsideWithoutPhone =
      'Spend 10 minutes outside without your phone';
  static const tidyDesk = 'Tidy your desk';
  static const lookAtSky = 'Look at the sky for one minute';

  // Connect
  static const messageFriend = 'Message a friend you miss';
  static const callFamily = 'Call your family';
  static const mealWithSomeone = 'Eat a meal with someone';
  static const sayThankYou = 'Say thank you to someone';
  static const askClassmate = 'Ask a classmate how they are';
  static const helpSomeone = 'Help someone with something small';

  // Grow
  static const readTenPages = 'Read 10 pages';
  static const reviewNotes = "Review today's class notes for 10 minutes";
  static const englishWords = 'Learn 5 new English words';
  static const planTopThree = "Plan tomorrow's top 3 things";
  static const didWell = 'Write one thing you did well today';
  static const saveMoney = 'Save a little money today';
}

/// The TalkBack name of each Habit icon in the icon picker (#60).
abstract final class HabitIconCopy {
  static String name(HabitIcon icon) => switch (icon) {
    HabitIcon.sparkle => 'Sparkle',
    HabitIcon.water => 'Water drop',
    HabitIcon.meal => 'Plate and cutlery',
    HabitIcon.tea => 'Cup of tea',
    HabitIcon.cooking => 'Cooking pot',
    HabitIcon.sun => 'Sun',
    HabitIcon.moon => 'Moon',
    HabitIcon.bed => 'Bed',
    HabitIcon.alarm => 'Alarm clock',
    HabitIcon.shower => 'Shower',
    HabitIcon.breath => 'Breath of air',
    HabitIcon.calmPose => 'Sitting calmly',
    HabitIcon.eye => 'Eye',
    HabitIcon.flower => 'Lotus flower',
    HabitIcon.leaf => 'Leaf',
    HabitIcon.park => 'Tree',
    HabitIcon.walk => 'Walking',
    HabitIcon.stairs => 'Stairs',
    HabitIcon.run => 'Running',
    HabitIcon.stretch => 'Stretching',
    HabitIcon.weights => 'Weights',
    HabitIcon.heart => 'Heart',
    HabitIcon.smile => 'Smile',
    HabitIcon.kindness => 'Giving hands',
    HabitIcon.friends => 'Friends',
    HabitIcon.family => 'Family',
    HabitIcon.call => 'Phone call',
    HabitIcon.message => 'Message',
    HabitIcon.pet => 'Paw print',
    HabitIcon.book => 'Book',
    HabitIcon.study => 'Graduation cap',
    HabitIcon.notes => 'Notes',
    HabitIcon.idea => 'Light bulb',
    HabitIcon.music => 'Music note',
    HabitIcon.art => 'Paint palette',
    HabitIcon.tidy => 'Tidying up',
    HabitIcon.checklist => 'Checklist',
    HabitIcon.savings => 'Piggy bank',
    HabitIcon.phoneAway => 'Phone away',
    HabitIcon.star => 'Star',
  };
}

/// Text for the Space tab (#42).
abstract final class SpaceCopy {
  static const title = 'Space';
  static const intro = 'What do you need right now?';
  static const checkIn = HomeCopy.checkIn;
  static const editCheckIn = 'Edit check-in';

  /// An Exercise's length on its card, e.g. "3 min".
  static String length(Duration length) => '${_minutes(length)} min';

  /// What TalkBack reads for an Exercise card, e.g.
  /// "Desk stretch, 2 minutes. Easy stretches without leaving your seat."
  static String exerciseSemantics({
    required String title,
    required String description,
    required Duration length,
  }) {
    return '$title, ${spokenLength(length)}. $description';
  }

  /// An Exercise's length as TalkBack reads it, e.g. "1 minute".
  static String spokenLength(Duration length) {
    final minutes = _minutes(length);
    return minutes == 1 ? '1 minute' : '$minutes minutes';
  }

  /// What TalkBack adds to a Need heading, read as "Double tap to learn
  /// more". The heading opens the Need's page (#43).
  static const openNeedHint = 'learn more';

  /// Whole minutes, rounded up, at least 1.
  static int _minutes(Duration length) =>
      length.inSeconds <= 60 ? 1 : (length.inSeconds / 60).ceil();
}

/// The names of the six Needs (#42) and the short description on each
/// Need's page (#43).
abstract final class NeedCopy {
  static String name(Need need) => switch (need) {
    Need.calmDown => 'Calm down',
    Need.sleepBetter => 'Sleep better',
    Need.move => 'Move',
    Need.bePresent => 'Be present',
    Need.connect => 'Connect',
    Need.grow => 'Grow',
  };

  /// What the Need's Exercises are for, at the top of its page.
  static String description(Need need) => switch (need) {
    Need.calmDown =>
      'For when your mind is racing or your body feels tense. These help '
          'you slow down, one breath or one thought at a time.',
    Need.sleepBetter =>
      'For winding down at night. These help you set tomorrow aside and '
          'let your mind get sleepy.',
    Need.move =>
      'For when you have been sitting for a long time. A few minutes of '
          'moving wakes up your body and clears your head.',
    Need.bePresent =>
      'For coming back to right now. These help you notice what is around '
          'you, gently and without hurry.',
    Need.connect =>
      'For feeling closer to the people in your life. A small message can '
          'mean a lot, to them and to you.',
    Need.grow =>
      'For noticing how far you have come and what matters to you. Small '
          'steps count.',
  };
}

/// Text on an Exercise's intro, before it starts (#43).
abstract final class ExerciseIntroCopy {
  /// The info button that opens and closes the "why it helps" text.
  static const whyItHelps = 'Why it helps';

  /// What TalkBack reads for the info button, e.g. "Why it helps, expanded".
  static String whyItHelpsSemantics({required bool expanded}) =>
      '$whyItHelps, ${expanded ? 'expanded' : 'collapsed'}';

  static const start = 'Start';

  /// Under Start while it is disabled, until the Exercise frame exists.
  static const startSoon = 'Starting Exercises is coming soon.';

  /// What TalkBack reads for the length, e.g. "About 2 minutes".
  static String lengthSemantics(Duration length) =>
      'About ${SpaceCopy.spokenLength(length)}';
}

/// The text of each bundled Exercise: its title, the one line on its card,
/// the short intro and the longer "why it helps" (#42).
///
/// Each Exercise's own ticket adds its step text below its entry.
abstract final class ExerciseCopy {
  // One-minute breathing
  static const breathingTitle = 'One-minute breathing';
  static const breathingDescription = 'Six slow breaths, in and out.';
  static const breathingIntro =
      'Breathing out slowly tells your body it is safe, so your heart and '
      'mind slow down.';
  static const breathingWhy =
      'When you feel stressed, your breath gets fast and your mind gets '
      'busy. A circle grows as you breathe in for 4 seconds and shrinks as '
      'you breathe out for 6. The longer breath out helps your body relax. '
      'Even one minute counts.';

  // Check the thought
  static const thoughtTitle = 'Check the thought';
  static const thoughtDescription = 'Look at one worry from a kinder side.';
  static const thoughtIntro =
      'A worry feels very true when it stays in your head. Looking at both '
      'sides makes it smaller.';
  static const thoughtWhy =
      'When one worrying thought keeps coming back, it is hard to see it '
      'clearly. A few short questions, one at a time, help you look at what '
      'makes it feel true and what does not fit it. Then you write a kinder, '
      'more balanced view. Seeing both sides often makes a worry feel '
      'smaller. Nothing you write is kept.';

  // Tomorrow list
  static const tomorrowTitle = 'Tomorrow list';
  static const tomorrowDescription = "Put tomorrow's to-dos down, then rest.";
  static const tomorrowIntro =
      'Write the few things you need to do tomorrow, then put your phone '
      'down with a clear plan.';
  static const tomorrowWhy =
      'Thinking about tomorrow can keep you awake. Writing down up to five '
      'things tells your mind they are handled, so it can stop worrying '
      'about them tonight. You can send the list to your notes or a chat if '
      'you want to keep it. Orb does not keep it.';

  // Sleepy words
  static const sleepyTitle = 'Sleepy words';
  static const sleepyDescription = 'Follow one calm word as you drift off.';
  static const sleepyIntro =
      'Follow one calm word with the screen dim for up to 10 minutes. A '
      'gentle way to get ready for sleep.';
  static const sleepyWhy =
      "When your mind won't stop in bed, sleep feels far away. Thinking of "
      'words for each letter of one calm word gives a busy mind one gentle '
      'thing to follow, so worries fade into the background. If you fall '
      'asleep, you do not need to do anything.';

  // Desk stretch
  static const stretchTitle = 'Desk stretch';
  static const stretchDescription = 'Easy stretches without leaving your seat.';
  static const stretchIntro =
      'Do a few easy stretches right at your desk. Hold each one and let '
      'your body loosen up.';
  static const stretchWhy =
      'Sitting for hours makes your neck, shoulders and back stiff. A few '
      'easy stretches, each held for a short time, give your body a break '
      'without leaving your seat. Move only as far as feels comfortable. '
      'Afterwards you feel less tight and can focus better.';

  // Shake it out
  static const shakeTitle = 'Shake it out';
  static const shakeDescription = 'Short moves to shake off tension.';
  static const shakeIntro =
      'Shake out your body with short moves, then be still for a moment. '
      'Sitting or standing, both work.';
  static const shakeWhy =
      'After long study or a stressful day, your body can feel tight and '
      'heavy. Moving lets out stress and helps you feel more awake. A few '
      'short moves, then a moment to be still and feel your body, and you '
      'are ready to carry on.';

  // Notice 3 things
  static const noticeTitle = 'Notice 3 things';
  static const noticeDescription = 'What you see, hear and feel, right now.';
  static const noticeIntro =
      'Notice what you see, hear and feel right now. Tap each time you '
      'notice something, at your own speed.';
  static const noticeWhy =
      'Overthinking keeps your mind in the past or the future. Noticing '
      'what is around you brings you back to now: first what you see, then '
      'what you hear, then what you feel in your body. There is no timer, '
      'so you go at your own speed.';

  // Mindful sip
  static const sipTitle = 'Mindful sip';
  static const sipDescription = 'Turn one drink into a calm little break.';
  static const sipIntro =
      'Grab a drink and take slow, mindful sips. A small break just for you.';
  static const sipWhy =
      'We often drink without noticing. Slow sips, noticing one thing at a '
      'time like the temperature or the taste, turn a small moment into a '
      'calm one. Water, tea or anything you like works.';

  // Thank-you message
  static const thanksTitle = 'Thank-you message';
  static const thanksDescription = 'Thank someone who helped you.';
  static const thanksIntro =
      'Think of someone who helped you and write them a short thank-you.';
  static const thanksWhy =
      'We often forget to thank the people who help us. Saying thanks makes '
      'you and the other person feel good. Two short questions become a '
      'draft you can edit and send from your phone. Orb never sends '
      'anything by itself and does not keep your message.';

  // Reach out
  static const reachOutTitle = 'Reach out';
  static const reachOutDescription =
      'Send a small message to someone you trust.';
  static const reachOutIntro =
      'Think of someone you trust and send them a small message. Orb helps '
      'you find the words.';
  static const reachOutWhy =
      'Reaching out can feel hard, so this keeps it small. Think of someone '
      'you trust, pick what would help, and choose a starter message or '
      'write your own. You send it from your phone when you are ready. Orb '
      'never sends anything by itself and does not keep your message.';

  // Little wins
  static const winsTitle = 'Little wins';
  static const winsDescription = 'Up to three small things that went well.';
  static const winsIntro =
      'Notice up to three small, good things you did today, even tiny ones.';
  static const winsWhy =
      "It is easy to see only what you didn't get to. Naming a few small "
      'things you did today, even tiny ones, helps you see your own effort '
      'and feel a little prouder. Nothing you write is kept.';

  // Little compass
  static const compassTitle = 'Little compass';
  static const compassDescription = 'Find one small step for this week.';
  static const compassIntro =
      'Look at one part of your life and find one small step for this week.';
  static const compassWhy =
      'When you feel a bit lost, it is hard to know what to do next. Looking '
      'at one part of your life, where you are now and where you would like '
      'to be, helps you find one small step you can take this week. Nothing '
      'you write is kept.';
}
