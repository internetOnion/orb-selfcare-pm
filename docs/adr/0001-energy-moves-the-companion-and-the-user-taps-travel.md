# Energy moves the Companion, and the user taps Travel

The Journey first moved the Companion by days logged. We changed it so that Check-ins, Habits and finished Exercises earn Energy, which fills a bar to the next Stop. The Companion then waits (Visiting) until the user taps Travel on Home, and the Trip takes a fixed amount of real time. We chose this so that every kind of self-care moves the Companion forward, not only checking in, and so that every Stop is seen before the Companion moves on. Energy is never a currency: nothing can buy it, it never shortens a Trip, and Energy beyond what one Stop needs counts toward the Stop after.

## Consequences

- Tickets written before this change (for example "logged days decide the current stop") are out of date; the Sprint 4 tickets follow this rule.
- The Trip length is tuned together with the Energy amounts. A hidden debug switch makes a Trip take 1 minute for demos.
