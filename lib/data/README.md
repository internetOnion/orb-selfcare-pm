# data

Everything stored on the device. There are no accounts and no network.

- `db/`: the drift database (check_ins, tags, check_in_tags), PMG6-49; habits and habit_log in schema 2, PMG6-77; energy_ledger in schema 3, #33
- `profile/`: the Profile model and `ProfileRepository` on shared_preferences, PMG6-48
- `check_in/`: the `CheckIn` model, `dayKey` (local date, rolls over at midnight) and `CheckInRepository` with its providers (`checkInRepositoryProvider`, `todayCheckInProvider`, `tagsProvider`, `clockProvider`), PMG6-50
- `habit/`: the `Habit` and `TodayHabit` models, `HabitTime`, and `HabitRepository` with `habitRepositoryProvider`, `activeHabitsProvider`, `todayHabitsProvider` and `todayHabitProgressProvider` (today's "2 of 5", #63), PMG6-77
- `energy/`: `JourneyConfig` (`journeyConfig`, `journeyConfigProvider`), the one place for every Journey and Energy number; and `EnergyRepository` with `energyRepositoryProvider` and `energyTotalProvider`, #33. Each Energy-earning action is one ledger row (day, source, source id, amount), at most one per source and id a day. The source id is the Check-in id, the Habit id, or for an Exercise the run id (not the Exercise id), so two runs on one day both earn. A source the config sets to 0 earns nothing and adds no row, and the total is always the sum of the rows. Other repositories call `add` and `remove` inside their own transaction. The Energy repository owns the daily Habit cap: a Habit tick earns only while fewer than `habitTicksCountedPerDay` Habit rows hold Energy that day. Unticking the same day removes that tick's row, which frees a place for the next tick but never pays a tick already saved past the cap. Archiving or editing a Habit never takes Energy back, #34.

Tests swap the database with `overrideDatabase()` from `test/helpers/test_database.dart`: an in-memory one by default, or `fileDatabase(file)` to test a restart.

UI code only uses the repositories and their providers, never drift or shared_preferences directly.
