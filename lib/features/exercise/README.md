# exercise

The Exercise frame every Exercise runs in (#44), its step kinds and the finish screen. Full-screen routes outside the tab shell.

- `exercise_routes.dart`: `/exercise/:id/run`, pushed on top of the Exercise's intro (`/exercise/:id`, in `space/`). `ExerciseRoutes.start` opens it and completes with true once the User has left; the intro then closes too. An unknown Exercise, or one whose steps aren't built, goes back to Space.
- `exercise_frame_screen.dart`: `ExerciseFrameScreen`. Saves the run (unfinished) when it opens, shows the Exercise's steps, and when they report finished marks the run finished (Energy in the same transaction) and moves on by itself to the finish screen. The close button on every step, and Android back, end the run at once with no confirm, saved as unfinished with no Energy. #45 adds the Mood Rating before and after as new phases.
- `exercise_steps_view.dart`: `ExerciseStepsView`, a switch on the sealed `ExerciseSteps`: each step kind is a widget given its content and an `onFinished` callback. Kinds not built yet show a placeholder; each kind's ticket replaces its own.
- `timed_guide_controller.dart`: `TimedGuideController`, the Timed guide's timing as a plain Dart `ChangeNotifier`, read from the clock provider and unit-tested directly. `TimedGuideMoment.at(steps, elapsed)` says which segment, how far into it, the seconds left in it and in the Exercise (rounded up, so 0:00 only at the end), the round and whether it is finished. #46 adds pause and resume here.
- `timed_guide_step.dart`: `TimedGuideStep`, the Timed guide step kind: words (a TalkBack live region), time left, the round ("Breath 2 of 6") and, for One-minute breathing, a circle that grows and shrinks. A ticker asks the controller to read the clock every frame. With remove animations on, the circle stays still.
- `exercise_finish_view.dart`: `ExerciseFinishView`, the Companion, "+10 Energy" (hidden when nothing was earned) and the Energy bar to the next Stop. It never shows the mood change. Done returns to where the Exercise was started. #47 adds "ready to travel" and the arrival after Done.

Nothing the User types in an Exercise is ever stored.
