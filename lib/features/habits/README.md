# habits

The Habits tab (PMG6-78, PMG6-81): shows today's due Habits grouped by time of day (Morning, Afternoon, Evening, Anytime) with a collapsed Done group, tap/swipe-right to tick with an Undo snackbar, and tap in Done to untick (today only).

Add, edit and delete (PMG6-79, PMG6-80, PMG6-83): the Add button opens 8 suggested Habits plus "Add my own", then one setup screen with name, Repeat (Every day, Weekdays or chosen days) and Time of day. Long-press a row to Edit or Delete it. Delete archives the Habit and keeps past ticks.

Kind messages (PMG6-82): with no Habits, "Start small" and an Add button; with Habits but none due today, "Nothing due today"; when every due Habit is ticked, "All done for today" above the Done group (no pig moment).

Today's Habits on Home (#63): `home_habits_section.dart` puts a "Habits 2 of 5" heading with an Add button above the same `TodayHabitsList` the Habits tab uses, so grouping, tick and untick, the Undo snackbar and the kind messages behave the same in both places. It replaces the "Habits left today" card (PMG6-84). The "2 of 5" comes from `todayHabitProgressProvider`.

The open part of the day comes from `currentHabitTimeProvider`, which moves on at 12:00, 17:00 and midnight and on app resume. When it changes, the list opens the new part of the day and closes the others. Until then, groups the User opened stay open, even after scrolling far away on Home.

Need and icon (#60): the setup screen has a Need picker (None or one of the six Needs) and an icon picker with every `HabitIcon`. A suggestion pre-selects its icon. Each row on the Habits tab and Home shows the Habit's icon, decorative for TalkBack since the row already reads its name.

All Habits (#64): `all_habits_screen.dart` at `/habits/all`, a full screen outside the tab shell, opened from the list button in the Habits tab header and "See all Habits" under the Home Habits card (shown once the User has a Habit). A "New Habit" button opens Add, then "Active 5" and every active Habit with its icon, repeat days and time of day. Tapping a row opens Edit until the Habit detail page exists. A "Paused" section shows whenever `allHabitsProvider` has paused Habits, which pausing (#66) fills in.
