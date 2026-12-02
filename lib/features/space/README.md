# space

The Space tab (#42): a Check-in shortcut, then the six Needs in order, each with its two Exercise cards.

- `space_screen.dart`: `SpaceScreen`. The Check-in shortcut opens `/check-in` and reads "Edit check-in" once today's Check-in is saved. The Needs and their Exercises come from `exerciseCatalogueProvider` (`lib/data/exercise/`).
- `exercise_card.dart`: `ExerciseCard`, an Exercise's title, one-line description and length. The whole card is one button of at least 48dp, read by TalkBack as "Desk stretch, 2 minutes. Easy stretches without leaving your seat." Reuse it wherever Exercises are listed.
- `need_icon.dart`: the icon for each Need.
- `space_routes.dart`: `/exercise/:id`, full screen outside the tab shell. Until the Exercise intro exists (#43) it shows a "coming soon" placeholder.

Figma 3a is inspiration only: no favourites, series or new-exercises carousel.
