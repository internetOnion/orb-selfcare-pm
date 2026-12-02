# home

The Home tab: the pig, the trait greeting, the Check in button, the Journey card, the Today card and today's Habits.

After check-in (PMG6-64): Home watches `todayCheckInProvider`. The pig takes `PigPose.forLevel(level)`, the greeting is `HomeCopy.greetingFor(trait, level)`, and the Today card shows the level face (`levelFaceAsset`) and label, the time of the first check-in, the emotion, the note (2 lines) and the tags in display order. The Check in button becomes a quieter outlined Edit. Both open `/check-in`, which pre-fills today's entry. `todayCheckInProvider` moves to the new day at local midnight and on app resume, so Home then falls back to the before-check-in state.

Today's Habits (#63): below the Today card, `HomeHabitsSection` from `features/habits/` shows today's due Habits with a "2 of 5" count and an Add button. It reuses the Habits tab's list, so ticking on Home works exactly as on the Habits tab.

Debug builds show the Energy total (`energyTotalProvider`) as a plain line above the debug tools at the bottom, for checking Energy by hand (#33). Release builds hide it.

Journey card (#35): `journey_card.dart`, below the Companion's greeting and above the Today card. It watches `journeyProvider` and shows "Visiting <Stop>", the Province, and an Energy bar with "N of 40 to travel on" and "Next: <Stop>". TalkBack reads the bar as "N of 40 Energy to <next Stop>". A full bar (Ready) looks the same until #36 adds Travel. The whole card is one 48dp button that opens the Journey page (#39): TalkBack reads "Visiting <Stop>, Phnom Penh. N of 40 Energy to <next Stop>", then "Double tap to see the Journey". The Companion's pose on Home still follows today's Mood while Visiting.
