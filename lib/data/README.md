# data

Everything stored on the device. There are no accounts and no network.

- `db/`: the drift database (check_ins, tags, check_in_tags), PMG6-49; habits and habit_log in schema 2, PMG6-77; energy_ledger in schema 3, #33; a Need and an icon on habits in schema 4, #60
- `profile/`: the Profile model and `ProfileRepository` on shared_preferences, PMG6-48
- `check_in/`: the `CheckIn` model, `dayKey` (local date, rolls over at midnight) and `CheckInRepository` with its providers (`checkInRepositoryProvider`, `todayCheckInProvider`, `tagsProvider`, `clockProvider`), PMG6-50
- `habit/`: the `Habit` and `TodayHabit` models, `HabitTime`, and `HabitRepository` with `habitRepositoryProvider`, `activeHabitsProvider`, `todayHabitsProvider` and `todayHabitProgressProvider` (today's "2 of 5", #63), PMG6-77. A Habit has an optional `Need` and a `HabitIcon` (`habit_icon.dart`), #60: both are stored by their stable `name`; a Habit from before schema 4 has no Need and shows `HabitIcon.fallback`, and so does an icon id the app no longer knows
- `energy/`: `JourneyConfig` (`journeyConfig`, `journeyConfigProvider`), the one place for every Journey and Energy number; and `EnergyRepository` with `energyRepositoryProvider` and `energyTotalProvider`, #33. Each Energy-earning action is one ledger row (day, source, source id, amount), at most one per source and id a day. The source id is the Check-in id, the Habit id, or for an Exercise the run id (not the Exercise id), so two runs on one day both earn. A source the config sets to 0 earns nothing and adds no row, and the total is always the sum of the rows. Other repositories call `add` and `remove` inside their own transaction.
- `exercise/`: the `Need` enum, the `Exercise` model with its step kind (`ExerciseSteps`), and the bundled `ExerciseCatalogue` of 12 Exercises with `exerciseCatalogueProvider`, #42. The catalogue is code, not database rows; its text lives in `ExerciseCopy`. Each Exercise's ticket fills in its step content.

Tests swap the database with `overrideDatabase()` from `test/helpers/test_database.dart`: an in-memory one by default, or `fileDatabase(file)` to test a restart.

UI code only uses the repositories and their providers, never drift or shared_preferences directly.
