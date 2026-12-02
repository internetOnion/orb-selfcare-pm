# Orb – SelfCare App

Orb is a self-care app for university students. Each day the User does a Check-in, ticks off Habits and does short Exercises. That earns Energy, which moves their Companion along a Journey of real places in Phnom Penh. Android only for now, all data on the device.

## Commands

```bash
flutter pub get
flutter analyze                      # CI runs this
flutter test                         # CI runs this
dart run build_runner build          # after changing drift tables or @riverpod providers
```

Use Flutter 3.47.7 (stable), the same version as CI.

## Where things live

- `lib/app/`: router (go_router `StatefulShellRoute`, tabs Home, Space, Habits, Profile), theme tokens, shell.
- `lib/features/<feature>/`: screens and widgets, one folder per feature.
- `lib/data/`: the drift database, one repository per area, and their Riverpod providers.
- `lib/shared/`: shared widgets, Companion poses, and `copy.dart`, which holds **all** user-facing text.
- `assets/svg/`: Companion poses, mood faces, tab icons.
- `drift_schemas/`: schema snapshots for migrations.
- Each folder has a short README; read it before adding files there.

## Rules

- **Use the glossary's words.** Use Companion, Check-in, Mood, Habit, Exercise, Mood Rating, Need, Energy, Journey, Stop, Trip, Postcard, Visiting, as defined in `GLOSSARY.md`. Avoid the synonyms it lists in tickets, UI text and names.
- **Respect the ADRs** in `docs/adr/`:
  - Energy is never a currency, and the User taps Travel (0001).
  - Unit tests only, no end-to-end tests (0002).
- **User-facing text goes in `copy.dart`,** never inline in widgets.
- **Theme:** use the tokens (`OrbColors`, `OrbSpacing`, `OrbRadii`) and the existing shared widgets; never hard-code colours or sizes.
- **Database changes:** every schema change bumps the drift schema version, adds a migration step, saves a schema snapshot, and extends the migration test. Existing Check-ins and Habits must survive every upgrade.
- **Time:** read the time through the existing clock provider, never `DateTime.now()` directly, so tests can control it. Day keys are the local date (`yyyy-MM-dd`), as `CheckInRepository` uses.
- **Tone:** no guilt, ever. No "missed" counters, red marks, streak pressure or warnings for days the User skipped. A missed day is simply missed.
- **Privacy:** nothing the User types in an Exercise is stored.

## Design

The Figma file ("Orb", High-fi page) is **inspiration, not a rulebook**. It still has flaws. Take layout ideas, tone, copy and illustrations from it, but build every screen in the app's existing style and follow best practice:

- Material 3 components and Android back behaviour.
- Touch targets of at least 48dp, and text contrast that meets WCAG AA.
- Layouts that survive large font sizes.
- A TalkBack label on every interactive element, and state never shown by colour alone.
- Respect the reduce-motion setting.

Where Figma conflicts with the tickets or ADRs, the tickets win. That means no coins, no Shop, no drawn map, Phnom Penh rather than Takeo, and the 5 Check-in faces for Mood Ratings.

## Testing

- Unit-test logic through the highest seam: a Riverpod `ProviderContainer` with the in-memory database (`memoryDatabase()` and `overrideDatabase()` in `test/helpers/`) and the clock provider overridden. Act through public repository methods, assert on providers, and never assert on table rows or private helpers.
- Pure UI-free controllers (for example an Exercise step's timer) can be tested directly.
- Screens are checked by hand on the emulator or a phone, never with widget or end-to-end tests (ADR 0002). Check every acceptance criterion by hand before closing a ticket.

## Workflow

- Never push to `main`. Branch per ticket, open a pull request, and keep CI (`flutter analyze`, `flutter test`) green.
- Name branches after the GitHub issue, for example `33-check-in-energy`. Start each commit message with the issue reference, for example `#33 Add the Energy ledger`.
- Never add AI attribution: no co-author trailers and no "generated with" lines in commits, PRs, docs or code comments.
- The main spec is issue #32. Each sub-issue is one ticket, with its blockers set as native GitHub issue dependencies. Pick tickets whose blockers are all closed.
- Jira (project PMG6) is the team board, but work is tracked in GitHub. Don't create Jira tickets. When a merged ticket fully covers an existing PMG6 ticket's acceptance criteria (named in the GitHub issue's "Jira" section), move that Jira ticket to Done.

## Agent skills

### Issue tracker

Issues and specs live in GitHub Issues on `internetOnion/orb-selfcare-pm`, used through the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

The default five-role vocabulary: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
