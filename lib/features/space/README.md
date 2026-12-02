# space

The Space tab (#42): a Check-in shortcut, then the six Needs in order, each with its two Exercise cards.

- `space_screen.dart`: `SpaceScreen`. The Check-in shortcut opens `/check-in` and reads "Edit check-in" once today's Check-in is saved. The Needs and their Exercises come from `exerciseCatalogueProvider` (`lib/data/exercise/`).
- `exercise_card.dart`: `ExerciseCard`, an Exercise's title, one-line description and length. The whole card is one button of at least 48dp, read by TalkBack as "Desk stretch, 2 minutes. Easy stretches without leaving your seat." Reuse it wherever Exercises are listed.
- `need_icon.dart`: the icon for each Need.
- `space_routes.dart`: `/need/:need` (keyed on `Need.name`) and `/exercise/:id`, both full screen outside the tab shell. An unknown Need or Exercise goes back to Space.
- `need_screen.dart`: `NeedScreen`, a Need's page (#43): its name, its description (`NeedCopy.description`) and its Exercise cards. Opened by tapping the Need's heading on Space, a 48dp button.
- `exercise_intro_screen.dart`: `ExerciseIntroScreen`, an Exercise's intro (#43): its Need, title, length, short intro, the "Why it helps" info button and Start. The "why it helps" text opens by itself the first time an Exercise's intro is shown (`whyItHelpsOpensByItselfProvider`), and stays closed behind the button after that. Start is disabled, with a short note, until the Exercise frame (#44) wires it up.

Figma 3a is inspiration only: no favourites, series or new-exercises carousel.
