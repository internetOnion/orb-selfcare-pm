# home

The Home tab: the pig, the trait greeting, the Check in button and the Today card.

After check-in (PMG6-64): Home watches `todayCheckInProvider`. The pig takes `PigPose.forLevel(level)`, the greeting is `HomeCopy.greetingFor(trait, level)`, and the Today card shows the level face (`levelFaceAsset`) and label, the time of the first check-in, the emotion, the note (2 lines) and the tags in display order. The Check in button becomes a quieter outlined Edit. Both open `/check-in`, which pre-fills today's entry. `todayCheckInProvider` moves to the new day at local midnight and on app resume, so Home then falls back to the before-check-in state.

Debug builds show the Energy total (`energyTotalProvider`) as a plain line above the debug tools at the bottom, for checking Energy by hand (#33). Release builds hide it.
