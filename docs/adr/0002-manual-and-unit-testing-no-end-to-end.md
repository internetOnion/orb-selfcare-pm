# Manual and unit testing, no end-to-end tests

From Sprint 3 we test in two ways. Unit tests cover logic that needs no UI, such as repositories, providers and database migrations, and CI runs them. Each dev also checks every acceptance criterion by hand on the emulator or a real Android phone before moving a ticket to Done, and the demo build gets one full run-through on a phone. We write no end-to-end tests (`integration_test/` or anything else that drives the whole app) and have no separate QA tickets. We chose this because the course deadline leaves too little time to build and maintain end-to-end tests, while unit tests are cheap and catch logic bugs that are hard to see by hand.

## Consequences

- Flows through the UI, from one screen to the next, are checked by hand only.
- Logic such as Energy and the Journey state can get unit tests, and is also checked by hand using debug aids (an on-screen Energy total, the 1-minute Trip), so those aids must exist while building.
- The QA plan in `docs/qa/` covers Sprint 2 only and is not extended.
