# Manual testing only

From Sprint 3 we write no new automated tests and have no separate QA tickets. Each dev checks every acceptance criterion by hand on the emulator or a real Android phone before moving a ticket to Done, and the demo build gets one full run-through on a phone. We chose this because the course deadline leaves too little time for both features and tests. The tests written in Sprint 2 stay and CI still runs them, so the "Analyze and test" check on `main` keeps working.

## Consequences

- Logic such as Energy and the Journey state is checked by hand using debug aids (an on-screen Energy total, the 1-minute Trip), so those aids must exist while building.
- The QA plan in `docs/qa/` covers Sprint 2 only and is not extended.
