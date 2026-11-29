# Orb SelfCare App

A self-care app for university students. Each day the user checks in and looks after themselves, and their Companion travels a short Journey through Phnom Penh as a result.

## Language

### The user and the Companion

**User**:
The university student who uses the app.
_Avoid_: Student (in tickets and UI), patient, client

**Companion**:
The pig character the user names and looks after; it reflects how the user feels and travels the Journey on their behalf.
_Avoid_: Pig D (that is the art version), pig, mascot, pet

**Trait**:
The Companion's personality, chosen at onboarding (Gentle, Cheerful or Playful), which sets the voice of its greetings.
_Avoid_: Personality, mood

### Daily self-care

**Check-in**:
The user's record of how they feel today: a Mood, plus an optional emotion, note and Tags. One per day, editable that day.
_Avoid_: Mood log, entry

**Mood**:
One of five values describing how the user feels: Rough, Low, Okay, Good, Great.
_Avoid_: Level, score (fine as names in code, not in tickets or UI)

**Emotion**:
An optional named feeling the user picks after their Mood in a Check-in, from faces that match that Mood.
_Avoid_: Feeling

**Tag**:
A life area a Check-in is about, chosen from the 18 built-in tags.
_Avoid_: Category, topic

**Habit**:
A real-life action the user chooses to repeat on chosen days and ticks off when done. It can only be ticked on a day it is due; a due day left unticked is simply missed, with nothing lost.
_Avoid_: Quest, goal, task

**Space**:
The area of the app that holds Exercises.
_Avoid_: Library, toolkit

**Need**:
What the user wants to feel or do, used to group Exercises: Calm down, Sleep better, Move, Be present, Connect, Grow.
_Avoid_: Category, area

**Exercise**:
A short guided self-care technique the user follows on screen, between two Mood Ratings.
_Avoid_: Activity, technique

**Mood Rating**:
A Mood the user gives just before or just after an Exercise.
_Avoid_: Score, Check-in (a Check-in is the daily record)

### Journey

**Energy**:
What the user earns from Check-ins, Habits and finished Exercises; it fills the way to the next Stop. It is never a currency and nothing can buy it.
_Avoid_: Points, XP, coins

**Journey**:
The Companion's fixed route of Stops, the same for every user.
_Avoid_: Map, path, adventure

**Province**:
A section of the Journey named after a real Cambodian province. Only Phnom Penh exists for now.

**Stop**:
A real place on the Journey that the Companion reaches. Before it is reached, only its name is known.
_Avoid_: Level, node, checkpoint

**Visiting**:
The state of the Companion while it waits at a Stop it has reached, until the user sends it on.
_Avoid_: Resting, paused, stuck

**Trip**:
The Companion's travel from one Stop to the next, started by the user once enough Energy is collected, and lasting a fixed amount of real time.
_Avoid_: Walk, leg

**Postcard**:
The keepsake the user gets when the Companion reaches a Stop: a real photo of the place, a few plain sentences about it, and one fun fact.
_Avoid_: Souvenir, badge, card
