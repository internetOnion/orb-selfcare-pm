# habits

The Habits tab (PMG6-78, PMG6-81): shows today's due Habits grouped by time of day (Morning, Afternoon, Evening, Anytime) with a collapsed Done group, tap/swipe-right to tick with an Undo snackbar, and tap in Done to untick (today only).

Add, edit and delete (PMG6-79, PMG6-80, PMG6-83): the Add button opens 8 suggested Habits plus "Add my own", then one setup screen with name, Repeat (Every day, Weekdays or chosen days) and Time of day. Long-press a row to Edit or Delete it. Delete archives the Habit and keeps past ticks.

Kind messages (PMG6-82): with no Habits, "Start small" and an Add button; with Habits but none due today, "Nothing due today"; when every due Habit is ticked, "All done for today" above the Done group (no pig moment).

Home card (PMG6-84): `habits_left_card.dart` shows "3 Habits left today" or "All done for today" on Home, with Pig D's face reacting to progress, and opens the Habits tab on tap. It is hidden until a Habit is due today.
