# features

One folder per feature. Each feature keeps its own screens, widgets and state (Riverpod providers) inside its folder.

- `onboarding/`: N1 to N4 and N15 (PMG6-53 to 57, 62)
- `check_in/`: the daily check-in (PMG6-58 to 62)
- `home/`: Home before and after check-in (PMG6-63, 64)
- `habits/`: the Habits tab: today's Habits grouped by time of day, tick and untick, add, edit, delete and repeat days, kind messages, and today's Habits on Home (PMG6-78 to 83, #63)
- `space/`: the Space tab: a Check-in shortcut and the six Needs with their Exercise cards (#42)
- `journey/`: the Journey page, every Stop in route order, opened from the Journey card on Home (#39)

Screens never talk to the database directly. They go through a repository in `lib/data/`.
