# shared

Widgets used by more than one feature, and `copy.dart` (all user-facing text, PMG6-52).

`habit_icon_data.dart` maps each `HabitIcon` to its Material icon (#60); the icon's TalkBack name is `HabitIconCopy.name` in `copy.dart`.

`journey_energy_bar.dart`: `JourneyEnergyBar`, the Energy bar to the next Stop with its words, read by TalkBack as one line. Used by the Home Journey card and an Exercise's finish screen.

`need_icon.dart` maps each Need to its icon, for the Space tab and the Need picker on the Habit setup screen.
