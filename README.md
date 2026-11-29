# Orb – SelfCare App

Orb is a self-care companion for university students. You check in how you feel each day, and Pig D, your companion, reflects it back.

This is Group 6's project. Sprint planning and tickets live in Jira (project **PMG6**). Sprint decisions are on the Confluence page "SelfCare App – Sprint 2 plan and decisions".

## Requirements

- **Flutter 3.47.7 (stable)**. Everyone uses this exact version. Check with `flutter --version`.
- Android Studio, or VS Code with the Flutter extension
- An Android emulator or an Android phone. The app is **Android only** for now.

## Run the app

```bash
flutter pub get
flutter run
```

## Checks (CI runs these on every pull request)

```bash
flutter analyze
flutter test
```

`flutter test` runs the unit tests. We also check every acceptance criterion by hand, and write no end-to-end tests (see `docs/adr/0002-manual-and-unit-testing-no-end-to-end.md`).

## How we work

1. Pick a ticket from the PMG6 board.
2. Create a branch named after the ticket key, for example:
   ```bash
   git checkout -b PMG6-58-mood-step
   ```
   The Jira key in the branch name links the work to the ticket and moves it to **In Progress**.
3. Start every commit message with the key, for example `PMG6-58 Add mood faces`.
4. Open a pull request into `main` (this moves the ticket to **In Review**). Another dev reviews it, and CI must be green.
5. Before moving the ticket to **Done**, the dev checks every acceptance criterion by hand on the emulator or a real Android phone, and the designer checks the design.

Never push directly to `main`.

### Rules on `main`

`main` is protected by the **Protect main** ruleset (Settings → Rules → Rulesets):

- Every change goes through a pull request with 1 approval. New pushes dismiss old approvals.
- The **Analyze and test** CI check must pass.
- No force-pushes, and the branch can't be deleted.
- **Bypass:** organization owners (the repo owner) can merge a pull request without meeting these rules. This is for emergencies and for when no reviewer is available. It still has to be a pull request; direct pushes are blocked for everyone.

## Project structure

Each folder has a short README saying what goes in it.

```
lib/
  app/        router, theme, tab shell
  features/
    onboarding/
    check_in/
    home/
  data/       drift database, repositories
  shared/     shared widgets, copy.dart
assets/svg/   Pig D poses, mood faces, tab icons
docs/qa/      QA test plan (Sprint 2)
docs/adr/     decision records
GLOSSARY.md   the words we use for the app
```

## Tech

Riverpod · go_router · drift (SQLite) · shared_preferences · flutter_svg. All data stays on the device.

## Code generation

Riverpod providers (`@riverpod`) and the drift database use generated `*.g.dart` files. After changing them, run:

```bash
dart run build_runner build
```
