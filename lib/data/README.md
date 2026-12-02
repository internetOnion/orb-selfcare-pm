# data

Everything stored on the device. There are no accounts and no network.

- `db/`: the drift database (check_ins, tags, check_in_tags), PMG6-49; habits and habit_log in schema 2, PMG6-77
- `profile/`: the Profile model and `ProfileRepository` on shared_preferences, PMG6-48
- `check_in/`: the `CheckIn` model, `dayKey` (local date, rolls over at midnight) and `CheckInRepository` with its providers (`checkInRepositoryProvider`, `todayCheckInProvider`, `tagsProvider`, `clockProvider`), PMG6-50
- `habit/`: the `Habit` and `TodayHabit` models, `HabitTime`, and `HabitRepository` with `habitRepositoryProvider`, `activeHabitsProvider`, `todayHabitsProvider` and `todayHabitProgressProvider` (today's "2 of 5", #63), PMG6-77

Tests swap the database with `overrideDatabase()` from `test/helpers/test_database.dart`: an in-memory one by default, or `fileDatabase(file)` to test a restart.

UI code only uses the repositories and their providers, never drift or shared_preferences directly.
