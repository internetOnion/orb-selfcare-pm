# data

Everything stored on the device. There are no accounts and no network.

- `db/`: the drift database (check_ins, tags, check_in_tags), PMG6-49; habits and habit_log in schema 2, PMG6-77; energy_ledger in schema 3, #33
- `profile/`: the Profile model and `ProfileRepository` on shared_preferences, PMG6-48
- `check_in/`: the `CheckIn` model, `dayKey` (local date, rolls over at midnight) and `CheckInRepository` with its providers (`checkInRepositoryProvider`, `todayCheckInProvider`, `tagsProvider`, `clockProvider`), PMG6-50
- `habit/`: the `Habit` and `TodayHabit` models, `HabitTime`, and `HabitRepository` with `habitRepositoryProvider`, `activeHabitsProvider`, `todayHabitsProvider` and `todayHabitProgressProvider` (today's "2 of 5", #63), PMG6-77
- `energy/`: `JourneyConfig` (`journeyConfig`, `journeyConfigProvider`), the one place for every Journey and Energy number; and `EnergyRepository` with `energyRepositoryProvider` and `energyTotalProvider`, #33. Each Energy-earning action is one ledger row (day, source, source id, amount), at most one per source and id a day. The source id is the Check-in id, the Habit id, or for an Exercise the run id (not the Exercise id), so two runs on one day both earn. A source the config sets to 0 earns nothing and adds no row, and the total is always the sum of the rows. Other repositories call `add` and `remove` inside their own transaction.
- `exercise/`: the `Need` enum, the `Exercise` model with its step kind (`ExerciseSteps`), and the bundled `ExerciseCatalogue` of 12 Exercises with `exerciseCatalogueProvider`, #42. The catalogue is code, not database rows; its text lives in `ExerciseCopy`. Each Exercise's ticket fills in its step content.

- `journey/`: the Journey, #35. `stop.dart` holds the `Stop` model and `journeyStops`, the 4 Phnom Penh Stops in route order (real names; placeholder sentences, fun facts and photos until #41). `journey_state.dart` holds `JourneyPosition` (what the single Journey row holds: Stop index and Energy spent; every User is at `JourneyPosition.start` until #36 adds the table) and the sealed `JourneyState` (`JourneyVisiting`, `JourneyReady`, and a bare `JourneyRouteEnd` so the last Stop never throws), built only by the pure `journeyStateFor(totalEnergy, position, now, config, stops)`. Every state carries the current and next Stop, the Energy toward the next Stop (capped at what it needs), the Energy needed and any spare Energy. `journey_provider.dart` has `journeyProvider`, the one read model for the UI and tests, plus `journeyStopsProvider` and `journeyPositionProvider`. The Trip (#36) and Arrival (#37) add their states, #38 builds the end of the route on `JourneyRouteEnd`, to `JourneyState` and their branches to `journeyStateFor`.

Tests swap the database with `overrideDatabase()` from `test/helpers/test_database.dart`: an in-memory one by default, or `fileDatabase(file)` to test a restart.

UI code only uses the repositories and their providers, never drift or shared_preferences directly.
