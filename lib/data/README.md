# data

Everything stored on the device. There are no accounts and no network.

- `db/`: the drift database (check_ins, tags, check_in_tags), PMG6-49; habits and habit_log in schema 2, PMG6-77; energy_ledger in schema 3, #33
- `profile/`: the Profile model and `ProfileRepository` on shared_preferences, PMG6-48
- `check_in/`: the `CheckIn` model, `dayKey` (local date, rolls over at midnight) and `CheckInRepository` with its providers (`checkInRepositoryProvider`, `todayCheckInProvider`, `tagsProvider`, `clockProvider`), PMG6-50
- `habit/`: the `Habit` and `TodayHabit` models, `HabitTime`, and `HabitRepository` with `habitRepositoryProvider`, `activeHabitsProvider`, `todayHabitsProvider` and `todayHabitProgressProvider` (today's "2 of 5", #63), PMG6-77
- `energy/`: `JourneyConfig` (`journeyConfig`, `journeyConfigProvider`), the one place for every Journey and Energy number; and `EnergyRepository` with `energyRepositoryProvider` and `energyTotalProvider`, #33. Each Energy-earning action is one ledger row (day, source, source id, amount), at most one per source and id a day. The source id is the Check-in id, the Habit id, or for an Exercise the run id (not the Exercise id), so two runs on one day both earn. A source the config sets to 0 earns nothing and adds no row, and the total is always the sum of the rows. Other repositories call `add` and `remove` inside their own transaction. The Energy repository owns the daily Habit cap, #34: a day's Habit Energy is always min(Habits ticked that day, `habitTicksCountedPerDay`) × `habitTickEnergy`, and the earliest ticks of the day are the paid ones. A tick earns while fewer than the cap hold Energy that day. Unticking a paid tick (`EnergyRepository.removeHabitTick`) removes its row and, in the same transaction, pays the earliest unpaid tick of that day; unticking an unpaid tick changes nothing. An untick acts on the day of its tick (the Undo passes it), not on the day it is tapped. Archiving or editing a Habit never takes Energy back.
- `exercise/`: the `Need` enum, the `Exercise` model with its step kind (`ExerciseSteps`), and the bundled `ExerciseCatalogue` of 12 Exercises with `exerciseCatalogueProvider`, #42. The catalogue is code, not database rows; its text lives in `ExerciseCopy`. Each Exercise's ticket fills in its step content.

Tests swap the database with `overrideDatabase()` from `test/helpers/test_database.dart`: an in-memory one by default, or `fileDatabase(file)` to test a restart.

UI code only uses the repositories and their providers, never drift or shared_preferences directly.
