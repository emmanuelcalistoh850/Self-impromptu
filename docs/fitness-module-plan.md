# Fitness, Exercise & Defence — implementation plan

## Product objective

Extend the existing Fitness & recovery workspace into an offline-first coaching and performance-tracking module. Keep the current workout, sleep and habit records. Do not replace the existing fitness page with a second tracker or fabricate historical progress.

The user's training baseline is 20 consecutive clean push-ups. Weight is entered weekly by the user. Other baseline measurements and performance tests remain empty until the user records them.

## Existing implementation audit (2027-01-02)

- `lib/features/fitness/fitness_page.dart` currently combines the editable seven-day plan, generic workout CRUD, sleep logging/history and presentation in one stateful page.
- SQLite schema version is 10. Existing tables include `workouts` (date, activity, duration, notes, sets, reps, rounds, intensity), `sleep_logs` and `settings`.
- The app already has local ZIP backup/restore in `lib/core/backup/backup_service.dart`; it archives the SQLite database and private book library.
- Cloud progress snapshots use an explicit table allowlist in `lib/core/firebase/progress_backup.dart`. New fitness tables MUST be added to that allowlist and restore validation; otherwise they will not sync.
- Analytics are calculated in `lib/core/analytics/analytics_repository.dart`; the current analytics page includes workout minutes/volume but not body measurements or fitness benchmark history.
- Fitness is currently opened from Home and More; it is not a bottom-navigation destination.
- Existing Fitness records work offline. Maintain this behaviour.

## Functional scope

### A. Training home and programme
- Show today's planned session, session type, target duration, completion status and next rest day.
- Seven-day weekly rhythm:
  - Monday: upper-body strength and shoulders.
  - Tuesday: isometric strength and core.
  - Wednesday: solo combat conditioning and movement.
  - Thursday: recovery and mobility.
  - Friday: full-body strength.
  - Saturday: combat conditioning and athletic endurance.
  - Sunday: complete rest.
- Programme phases: Foundation (weeks 1–4), Development (weeks 5–8), Intensification (weeks 9–12).
- Store programme definition/version separately from the user's enrolment and completed history. Do not rewrite old sessions when a programme definition changes.
- Session instructions include exercise order, sets/reps or hold duration, rounds, rest periods, warm-up, cool-down and safety notes.
- Deload/recovery guidance at phase transitions; no forced progression when form or recovery is poor.

### B. Session execution and actual performance
- Start, pause/resume, complete, skip and cancel a planned session.
- Record actual duration, perceived effort (1–10), notes and completion state.
- Record actual performance for each exercise: sets, reps, hold seconds, rounds and/or duration as appropriate.
- Distinguish planned prescription from actual result. A skipped session is not a completed session.
- Keep the existing generic workout log usable; link a workout to a structured session with a nullable foreign key rather than discarding old records.

### C. Body measurements
- Weekly weight entry in kilograms, with date and optional note.
- Optional waist measurement in centimetres; allow other measurements later without requiring them now.
- Validate positive, plausible values and prevent duplicate accidental saves for the same measurement type/date while still allowing edits.
- History is append-only by date except explicit user edit/delete.
- Charts show actual recorded values only; never interpolate or generate future data. Missing weeks are gaps, not zeroes.
- Show change from first recorded value and selected-period change. Avoid claiming that weight change alone equals fat loss or muscle gain.

### D. Performance benchmarks
- Push-up maximum (clean consecutive reps), plank hold (seconds), squats in 60 seconds and combat-round completion.
- Initial push-up benchmark: 20, recorded as the baseline once, with source/date clearly identified as user-provided. Do not prefill other benchmark values.
- Retests are dated events. Preserve every test so charts can compare baseline and latest result.
- Personal records are calculated from recorded test events, not from workout prescriptions.

### E. Progress dashboard
- Separate charts for body weight, waist, push-up maximum, plank duration and squat test.
- Weekly adherence: completed planned sessions / planned non-rest sessions; skipped and missed sessions are distinct.
- Show completed sessions, training minutes, current programme week, phase, best result and last test date.
- Empty states explain how to create the first data point. No fake sample series in production.
- Use native Flutter CustomPainter or existing Flutter primitives for compact charts; do not add a chart dependency unless a concrete limitation justifies it.
- Accessible labels, readable mobile layout and no reliance on colour alone.

### F. Exercise library and defence content
- Structured exercise catalogue with category, equipment requirement, instructions, breathing/form cues, common mistakes, regression/progression and safety notes.
- No-equipment bodyweight and isometric exercises: push-up variations, squat/lunge patterns, glute bridge, plank/side plank, hollow hold, wall sit, pike push-up, shoulder taps and prone Y-T-W.
- Do not include dead hangs as a no-equipment exercise; they require a suitable bar. Do not prescribe improvised door-frame hanging.
- Solo combat content is conditioning and movement practice: stance/guard, shadowboxing, controlled footwork, balance, distance awareness and defensive movement. Do not imply that solo drills teach reliable fighting skill.
- Self-protection content prioritizes situational awareness, boundary setting, de-escalation, creating distance, escape and seeking help. Recommend qualified supervised instruction for contact techniques.
- Visual exercise cards should be original or licensed assets; no external image hotlinks that break offline use. If assets are not available, use clear illustrated/vector form diagrams or text instructions.

### G. Recovery and glow-up
- Integrate existing sleep logs and habits rather than creating duplicate records.
- Daily optional habits: mobility, walking, hydration check, oral hygiene, basic skin care, posture and consistent sleep routine.
- Keep nutrition guidance general and affordable; do not generate calorie/protein targets until age, height, weight and relevant restrictions are provided.
- Recovery status is informational and self-reported, not a medical diagnosis.

## Proposed data model and migration

Target schema version: 10. Schema v9 stores programme enrolments, sessions and exercise logs; schema v10 adds body measurements and dated performance benchmarks.

1. `fitness_program_enrollments`: program key/version, start date, status, created timestamp.
2. `fitness_program_sessions`: enrollment ID, week number, weekday, session key/type, planned date, status, started/completed timestamps, actual duration, effort and notes.
3. `fitness_exercise_logs`: session ID, exercise key, sequence, actual sets/reps/hold seconds/rounds/duration, effort and notes. Planned prescription remains in versioned programme content, not overwritten by actual results.
4. `fitness_measurements`: recorded date, Monday week anchor, measurement key, numeric value, unit and note. Weight is unique per calendar week; waist is unique per date, with explicit update path.
5. `fitness_benchmarks`: recorded date, metric key, numeric value, unit, notes and source marker (user baseline or retest).
6. Add nullable `fitness_session_id` to `workouts` only if linking is needed and validated.

Migration rules:
- Add tables/columns only; preserve every existing row and existing workout ID.
- Enable foreign keys and add indexes for date/session lookups.
- Add migration tests from the existing schema through v10, preserving existing workout/sleep/habit/book rows and verifying the one-time 20-rep user-provided push-up baseline.
- Add every new table to local backup required-table validation and cloud `ProgressBackup.tables` allowlist. Cloud restore remains schema-exact; old cloud snapshots are not automatically migrated.
- Update cloud snapshot compatibility/version handling deliberately. Never silently drop new tables on restore.
- Update schema documentation and `docs/PROJECT_TAKEOVER.md`.

## Delivery waves and acceptance criteria

### Wave 1 — audit and architecture
- Completed repository audit and this plan.
- Confirm backup/sync constraints and existing data compatibility.

### Wave 2 — programme engine and exercise catalogue
- Add versioned 12-week programme definitions and exercise metadata.
- Render day/session details and prescriptions.
- Tests for week/phase calculation, rest days, prescription selection and invalid programme dates.

### Wave 3 — session execution
- Add planned session lifecycle and actual exercise logs.
- Tests for start/pause/resume/complete/skip, duplicate completion, actual-versus-target values and linkage to legacy workout history.

### Wave 4 — measurements and benchmarks
- Add weekly weight (one entry per local calendar week) and optional waist entries.
- Add dated push-up, plank, 60-second squat and conditioning-round tests; seed only the user-provided 20-rep push-up baseline once.
- Validate plausible ranges, units, duplicate week/date handling, editing/deletion and chronological ordering. No fabricated measurements or performance series.

### Wave 5 — dashboard and charts
- Add measurement/performance trends and adherence calculations.
- Test chart data transformations, gaps, date boundaries and empty states.

### Wave 6 — defence and learning content
- Add safe solo conditioning and practical self-protection guidance.
- Review all drills for equipment requirements, space constraints and safety language.

### Wave 7 — recovery and habits integration
- Reuse sleep and habit records; add only missing fitness-specific habit definitions.
- Avoid duplicate sleep/habit tables.

### Wave 8 — QA and release
- Run formatter, analyzer, unit/widget tests and Android debug build in CI.
- Verify migration from v8, offline persistence, cloud sync/restore, backup/restore, narrow-screen UI and data export.
- Device validation is required before publishing a signed release. Preserve the existing production signing key and increment version code.
- Update release notes and takeover instructions.


### Wave 4 implementation checkpoint (2027-01-02)
- Current branch advances SQLite to schema v10. New tables: `fitness_measurements` and `fitness_benchmarks`.
- Weight: kg, one record per Monday-anchored local calendar week. Waist: optional cm, one per date. Existing entries can be edited; explicit delete remains available.
- Benchmarks: clean consecutive push-ups, plank seconds, 60-second squat reps and completed conditioning rounds. Only the user-provided 20 push-up baseline is seeded; all other tests start empty.
- Fitness screen uses the existing page and programme, removes the former top banner and adds a compact measurements/benchmarks card.
- CI review found and fixed a stale v9 schema assertion. Cloud restore table order was also corrected so programme enrolments and sessions are inserted before legacy workouts that may reference them.
- The implementation is still awaiting green CI on the latest branch head and device-level verification. Do not merge or publish before the latest workflows pass.

## Non-goals and guardrails

- No equipment purchases or paid subscriptions required.
- No automated body-fat estimates from weight alone.
- No fabricated body photos, progress values or guaranteed physique outcomes.
- No diagnosis or injury rehabilitation claims.
- No unsafe improvised hanging/door-frame exercises.
- No destructive database reset, reinstall instruction or data-clearing workaround.
- Do not publish a release until CI and device checks are complete.
