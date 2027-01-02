# Self Impromptu — project takeover

## Start here
Read this document, README.md, pubspec.yaml, lib/main.dart, lib/app/shell.dart, lib/core/database/app_database.dart and lib/core/firebase/ before changing code. Inspect the current branch, open PR and latest Actions results; this is a dated handover, not proof of a deployed release.

## Product
Self Impromptu by WilK Tech is an offline-first Flutter Android productivity app. The owner works primarily from an Android phone and mobile data. Prefer simple, robust, low-cost solutions, GitHub Actions builds and clear step-by-step instructions. Preserve navy/red branding and existing modules. Complete planned features before adding new modules.

## Repository and delivery
- Repository: https://github.com/emmanuelcalistoh850/Self-impromptu
- Working branch: feature/reading-timetable; PR #15: https://github.com/emmanuelcalistoh850/Self-impromptu/pull/15
- Check PR head and CI afresh. Do not assume a green check means a signed release or device test passed.
- Do not uninstall the user's existing app or clear its data. Android updates require the same application ID and signing certificate and a higher version code. Verify signing secrets and release workflow before promising in-place updates.
- Release workflow requires ANDROID_KEYSTORE_BASE64, ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS, ANDROID_KEY_PASSWORD. Never commit private keys or passwords. Debug-to-release signing may require a backup and migration; do not instruct uninstall without a verified export and user approval.

## Existing architecture
Flutter/Dart, SQLite via sqflite, app documents library for imported books. Main entry initializes Firebase and notifications with local fallback. AppShell provides navigation. AppDatabase schema version 7; migrations in app_database.dart. BackupService creates validated local ZIP backups containing database and library files; restore creates a safety backup. Do not break existing schema migrations or local backups.

## Features and decisions
Study, library, fitness, habits, sleep, projects, goals, journal, analytics and reminders. Library supports internal PDF/EPUB reading and saved progress. Eight default categories: Quant, Civil Engineering, Language, Religious Books, Science, History, Geography, Sexuality. Only nonempty categories enter the rotating 10-page/day timetable. EPUB locations are text chunks, not publisher page numbers.

## Firebase and cloud status
Project self-impromptu-wilktech; Android package com.wilktech.self_impromptu. Client options are in lib/core/firebase/firebase_options.dart. User enabled email/password Auth and Firestore and reported publishing account-scoped rules; rules are also tracked in firestore.rules (repository file is not a deployment). Account UI is in lib/features/account/account_page.dart. ProgressBackup in lib/core/firebase/progress_backup.dart implements manual snapshot upload and restore of SQLite tables. Imported book binaries are NOT included. Snapshot restore replaces local tables after confirmation and a local safety backup. Verify book references on another device; do not claim book files are restored. Foreground automatic backup foundation has now been added (see below); full bidirectional synchronization is not implemented.

## Next work
1. Inspect current code and CI. Foreground automatic backup checks every minute and on resume, after a manual backup or restore establishes a local baseline. It compares snapshot hashes and checks the cloud revision in a transaction. A changed cloud revision blocks automatic upload. Verify this implementation on device; no guaranteed background execution. Keep manual restore explicit.
2. Add per-account ownership and revision/conflict detection; do not silently overwrite divergent device changes. Test offline edits, reconnect, concurrent devices, sign-out and account switching. Snapshot uploads must not claim success before server acknowledgement.
3. Decide book binary backup separately with the owner; Firebase Storage may require billing. Keep local export available; do not enable paid services without approval.
4. Verify Flutter analyze/tests and Android build; test on device with a noncritical account and a verified local backup. Configure permanent signing, verify release workflow and update compatibility before merging/publishing.
5. Update this handover with actual commits, tests, known limitations and next steps after each phase.

## Operating instructions for a new chat
Read this file and inspect PR #15 and its latest CI. Ask for missing access or user action only when necessary. Work progressively on the existing branch; do not claim untested features work. Never expose credentials or request private signing keys in chat. Preserve local data and ask before destructive operations or paid changes.

## Latest implementation checkpoint
- Account screen exposes manual backup/restore and foreground automatic backup status. Automatic backup requires an initial manual backup or restore; it is not a bidirectional merge. On sign-out the local automatic baseline is removed.
- Cloud snapshots are limited to 6 MB of serialized records. Book binaries are excluded. Automatic backup only runs while the app is active; Android may suspend it. A conflict requires an explicit user decision; manual upload can replace the latest cloud pointer.
- Pending: review account switching, restore concurrency, local backup retention and conflict UX; test offline/reconnect and two-device cases. No device validation or signed release yet. Check latest Actions for the current head, not an earlier commit.
- Keep this file current with the exact head, test results and next task before handing over.

## Recovery verification checkpoint
- Added a guard to prevent overlapping cloud upload and restore, and an account identity check before local replacement. Account screen now displays StateError messages. These changes are not device-tested.
- The local safety backup closes SQLite and may take time for large libraries; test concurrent local writes and recovery before release. Restore replaces records, not book binaries. Do not test against the only copy of valuable data.
- Latest inspected CI run at the time of this note: https://github.com/emmanuelcalistoh850/Self-impromptu/actions/runs/53114770336 (in progress for commit 4b139251; later commits require their own checks).
- Next: inspect latest CI, fix failures, validate backup/restore on a test account and device, then address book recovery and signed release. Automatic backup is foreground only and requires a manual baseline.

## Device test build checkpoint
- CI run 53114812793 passed analysis and tests at cb7777e5. This is not an Android build or device test.
- build-apk.yml now also triggers on PRs to main, producing a debug APK artifact if successful. Check latest run for the current head. Debug APKs from different runners may have different signing keys; do not assume they can update the installed app. Do not uninstall or clear data to bypass a signature error.
- Next: verify Android build, download artifact on phone, confirm signing compatibility and backup before installation; test account and cloud restore using noncritical data. Production signing and book-file recovery remain pending.

## Update delivery phase
- Existing UpdateService checks the public GitHub latest release at app startup and via the home toolbar. It opens the release APK in the external browser after confirmation; it is not silent installation or background updating. Version comparison uses the three numeric version components, so increment the version in pubspec.yaml for each release.
- Added .github/workflows/publish-release.yml: manually dispatched signed APK build and GitHub Release publication. It requires repository secrets ANDROID_KEYSTORE_BASE64, ANDROID_STORE_PASSWORD, ANDROID_KEY_ALIAS, ANDROID_KEY_PASSWORD. The version input must match pubspec.yaml and the tag must not already exist. Workflow needs to be on the default branch before dispatch from GitHub UI. The release build includes Internet permission.
- Before first release, establish and securely back up a persistent Android signing keystore; configure the four secrets privately. Never commit the keystore or passwords. Keep the same application ID and signing key for all future releases. The current debug APK may have a different signing key, so it cannot be assumed to update in place. Back up data before any migration; do not uninstall to bypass a conflict.
- Release workflow is not yet validated on a device or with signing secrets. Next: merge reviewed changes, configure signing, run first signed release, test install and subsequent higher-version update on a test device, verify data retention and cloud recovery. No automatic release is published on every commit; release publication is an explicit action. Android requires user approval for sideloaded updates.

## Study screening phase (branch study/reading-rotation, PR #16)
- Reading timetable rotates unfinished books on successive category visits, one category per day; EPUB units are reflowed sections, not print pages. Future targets reflect current progress and are not a prediction of future completion.
- Study planner shows weekly completed sessions and actual minutes, based on local completion date. Lifetime actual minutes exclude planned/reopened sessions.
- Library preserves current page when total is unknown; new imports start uncategorised until assigned. EPUB labels distinguish sections.
- Pending: CI on latest head, device testing, study outcomes/revision and mastery tracking, book binary recovery, curated catalogue. No release or device validation for this phase yet. Preserve existing user data and signing identity. Review PR #16 before merge.

## Catalogue expansion checkpoint
- Added Electrical Engineering to readingCategories (nine default categories); existing subject values and progress are unchanged. Library and timetable share this list. Empty categories do not enter the rotation.
- Resource sourcing and level taxonomy are documented in docs/STUDY_CATALOGUE.md. This is a partial research inventory, not downloaded or imported books.
- User wants a large free, legally accessible collection across all nine categories, classified from beginner to proficiency. Civil engineering remains beginner-focused; quant should emphasize market inefficiencies and strategy development, not ML. Sexuality should include medically accurate illustrated anatomy for both sexes, sexual response, sensation, stamina, control, communication and consent.
- Next: complete title-by-title sourcing and license verification, implement a user-controlled downloadable catalogue with offline PDF/EPUB import and level metadata, then objectives and revision scheduling. Do not treat remote catalogue entries as active books before download/import. No paid services or large binary commits without approval.
- Latest category change and catalogue notes are on PR #16; build and device validation still required. Check current head and Actions before release.

## Archive / Study separation checkpoint
- Database v8 adds books.in_study (0/1). Migration defaults existing books to 1 to preserve their current timetable membership; new imports explicitly start at 0. No book files are deleted by membership changes.
- Library page is the archive, grouped by subject. Book actions add/remove from Study. Study planner has a Study books panel with an add-from-archive picker and reversible removal. The timetable filters on membership and excludes completed books. Study removal preserves the archive file and progress.
- Progress shown as percentage and page X of Y when total is known; EPUB uses reflowed sections. Unknown totals cannot show an accurate page count until opened or entered.
- Local archive backup includes the database and library files; cloud snapshots include membership metadata but not book files. Cloud restore currently requires exact schema version, so old v7 cloud snapshots cannot be restored by v8 without a migration. Local backup supports older SQLite schema upgrades. Do not claim cloud book recovery.
- Remaining: in-app licensed download catalogue with level metadata, download validation and storage controls; extensive verified titles; objectives and spaced revision; tests for migration, membership, progress, timetable and backup. No actual free books downloaded yet. Downloaded files must enter archive only, never Study automatically.
- PR #16 remains the working branch. Verify CI and device behavior before release; do not uninstall or clear data. Check current head and release version before publishing.

## Catalogue discovery phase
- Added lib/features/study/study_catalogue.dart and a Browse free study catalogue button in the archive. Search and category/level filters expose 12 curated source links across nine categories. Levels are preliminary, not a certification of content.
- This is discovery only: external browser links, not direct downloads, licence verification, offline files or automatic import. Some links are directories/reviews; users must verify access and licence and manually import PDF/EPUB. Archive imports remain outside Study until explicitly added.
- Daily study target remains 10 pages (EPUB: 10 reflowed sections). This is a conservative planning target, not an observed adult average. Technical reading may require fewer pages. At 10 pages/day, 30 days = 300 pages if reading daily.
- Next: verify title-level licensing and direct file URLs; implement opt-in validated downloads into archive with progress, cancellation, size limits and error handling; add level metadata and migration, then revision and mastery. Do not automatically enrol downloaded books in Study.
- Build, analyzer and device testing are pending for this phase. Check latest head and CI before release; no APK published by these changes.

## Adjustable reading target checkpoint
- Reading timetable defaults to 15 pages per day. The Adjust daily target dialog offers 5, 10, 15, 20, 25. EPUB uses reflowed sections, not print pages. Setting is stored in SQLite settings and included in snapshot backups.
- The target is a planning heuristic, not a population average or a guarantee of competence or trading profits. Suggested routine: 15 pages on five days per week, review and application separately; reduce to 5–10 for dense technical work.
- Commit d61fe94e implements the target; build and device validation pending. Existing settings are retained; no database migration required.
- Next phase: implement opt-in verified book downloads to the archive, with size limits, cancellation, source/licence attribution and validation. Then learning objectives, review scheduling and mastery tracking. No automatic enrolment into Study.

## Study waves checkpoint
Wave 1 (partial screening): catalogue now labels book pages, directories and review pages and filters by destination type (commit 481f36d4). Classification is not a licence verification or a guarantee of a downloadable file. No new downloads or books installed. Existing 12 entries remain; source availability and rights need individual verification. Classification currently uses title matching; replace with explicit metadata when expanding catalogue. No device test performed.
Next: inspect CI for current head; test filters and navigation on device. Wave 2: design bounded, cancellable PDF/EPUB download with explicit licence/source review, safe temporary files, validation and archive import; no automatic downloads. Later waves: objectives and chapter tracking, active recall, spaced repetition, mastery assessment, practical projects, analytics. Preserve archive/Study separation and existing progress. Update this handover after each wave.

## Wave 2 — publisher PDF acquisition (2027-01-02)
- Added BookDownloader and catalogue download dialog. Initial candidates: OpenStax Principles of Economics 3e and Principles of Finance. Publisher PDF URLs are allowlisted; actual HTTP availability and edition must be tested on device. No automatic download or bulk import.
- User explicitly starts download; 100 MB cap, PDF header and length checks, temporary .part file, cancellation, cleanup, and archive-only insertion. No new schema. Existing books remain untouched. Downloaded books are not automatically added to Study.
- Publisher licensing can differ by edition; retain publisher attribution and original PDF. Source pages: https://openstax.org/books/principles-economics-3e/pages/preface and https://openstax.org/books/principles-finance/pages/preface . Publisher terms may change; no blanket rights to redistribute.
- Commits 10ed1495, da7489fb, 8ed889ca. Not built or device-tested. PDF signature check is not full integrity validation. Redirects rejected; test endpoint availability, cancellation, low storage, offline, repeated downloads and restore. Duplicate downloads currently allowed. No EPUB direct downloads yet. Book binaries remain excluded from cloud snapshots.
- Next: inspect CI for latest head; test download and reading on Android, add duplicate prevention and expand verified catalogue. Then wave 3 objectives and chapter tracking. Release only after validation and version bump.

## Wave 2b — quantitative catalogue expansion
- Added Introductory Statistics 2e, Introductory Business Statistics 2e and Principles of Microeconomics 3e to the catalogue and publisher PDF download list. Total: 15 resources, 5 direct PDF candidates. Sources: OpenStax publisher PDFs; see edition terms and retain attribution. Download endpoints have not been tested on device.
- Downloads go to Archive only, not Study. No book binaries were downloaded or bundled by this commit. No build/device validation yet. Existing 100 MB cap, duplicate limitation and publisher-only allowlist remain.
- Next: expand engineering and market-behaviour titles; implement duplicate prevention and validate actual downloads before release.


## Archive categorisation and timetable reset checkpoint (2027-01-02)
- Archive import now asks the user to choose a category before selecting a PDF/EPUB. The chosen category is saved to `books.subject`; book metadata remains editable afterward.
- Archive book cards now expose an explicit **Add to Study & reset timetable** action. Enrolling a book updates `books.in_study` and stores today's local date under `settings.study_rotation_start` in one SQLite transaction.
- ReadingTimetable loads this rotation anchor and uses it as day zero, so the category rotation restarts when a book is added to Study. Existing progress, files and daily page target are preserved. Downloaded books remain Archive-only until the user explicitly enrols them.
- Categories in the app currently include the original eight (Quant, Civil Engineering, Language, Religious Books, Science, History, Geography, Sexuality), plus Electrical Engineering and the later Life Skills and Manual Labour additions. Do not remove or silently rename categories without user approval.
- Commits: a92125d (archive category selection + membership reset), 3e0f61e (timetable anchor), 98ed884 (visible enrolment action).
- Validation: GitHub combined status currently reports no status checks for the latest commit; no Flutter build, analyzer run or Android device test has been completed. Test: import each file type, cancel category picker, verify category persisted, enrol/remove book, verify rotation restarts, preserve reading progress, and verify backups/sync.
- Book collection: no actual PDF/EPUB binaries have yet been retrieved into this workspace or bundled. Search results and source URLs are not book files. A direct HTTP download attempt from this environment failed at DNS resolution; retry retrieval from a network-enabled environment before claiming books are collected. Do not package placeholder files or metadata as books.


## Archive-only user import workflow (2027-01-02)
- Removed the external Browse free study catalogue entry point from the Archive screen. The app no longer presents source links as if they were offline books.
- Archive now presents **Add your own PDF / EPUB book**. Import flow: choose an existing reading category, select a local PDF/EPUB with Android file picker, copy it into the app's private library directory, create a local database record, then open metadata editing. Files remain available offline.
- Category selection is explicit (cancel exits without importing); users can later edit title, author, category and progress. Users can add books of their own choice; no book binaries were retrieved or bundled by this change.
- Existing Archive-to-Study action and rotation-anchor reset remain in place. Enrolling a book does not delete or reset its reading progress.
- Commit a6edf5b removes the online catalogue UI; commit 63bd9ea adds explicit category choice.
- Testing remains outstanding: Flutter format/analyze/build and Android device import/open/offline/restart tests. No release APK has been published.


## Release checkpoint — PR #16 merged (2027-01-02)
- PR #16 was squash-merged into `main`; merge commit: `55d55fc6197a811da022aff63d7631ce11151131`.
- The final PR head `95b3c302204cbbd72a9aa69c3e2a138d272a93a4` passed Flutter analysis, automated tests, and Android debug APK build in GitHub Actions. The schema v8 test was corrected before merge.
- Version bumped to `0.2.1+3` for the next installable update. Existing GitHub release `v0.2.0` points to the earlier main commit and does not contain PR #16.
- The signed release workflow is being run against the merged source. Use the existing persistent production signing identity; never replace or regenerate it for an update. Verify the resulting APK certificate and version code before installing over an existing copy.
- The repository had two overlapping signed-release workflows. `.github/workflows/release-android.yml` no longer starts a second release on every main-branch push; tagged builds and manual dispatch remain. `.github/workflows/publish-release.yml` is the versioned signed release path.
- UpdateService checks the public GitHub latest release and opens the release APK for user-approved installation; it is not silent installation. Android may request confirmation. A published release is required before the app can detect it.
- The latest signed APK is not available until the release workflow completes and its GitHub Release asset is verified. Do not install the PR debug artifact over the production-signed app; it may have a different certificate.
- Device checks still required: update installation over the existing app without uninstalling, preserve SQLite data, import/open PDF and EPUB offline, and verify account backup/restore. Do not clear app data.


## Study progress synchronization update (PR #17, 2027-01-02)
- Working branch: `study/progress-sync-and-carry-forward`; PR: https://github.com/emmanuelcalistoh850/Self-impromptu/pull/17.
- Import now detects and stores the PDF's actual page count immediately. EPUB import counts the same reflowed 350-word sections used by the reader; these are not printed pages. BookReader rechecks document metadata on open and persists current position and progress to the shared `books` row. EPUB swipe navigation updates the saved section position.
- Added `BookProgressEvents` as an in-process invalidation signal. Archive, Study books and ReadingTimetable reload from SQLite when reader progress or book membership changes; SQLite remains authoritative.
- Timetable ranges are computed from the latest saved position. Reading beyond the daily target therefore advances the next range rather than losing the additional pages. No database migration; existing book records and reading positions are retained.
- Initial CI run 53284619082 / Android build run 53284618995 failed analysis because the first notifier implementation called protected `notifyListeners` from a static method. Corrected by encapsulating the call in an instance method on the ChangeNotifier subclass (commit 3fa994e). Later runs were superseded by newer commits; check the latest PR head for final results.
- Remaining validation: test PDF page count detection, PDF pinch/page navigation, EPUB swipe and resume, Archive/Study/timetable refresh, read-ahead carry-forward, app restart and offline use on Android. Do not publish a release until checks pass and version code is incremented.
- Next module after Study: screen and implement the Exercise and Defence session. Audit existing fitness/session data first; avoid creating a parallel tracker if the existing workouts module can be extended.


## Fitness & Exercise/Defence expansion — Wave 1 audit (2027-01-02)
- Study PR #17 was squash-merged to main at `a69313e0bb6cfa5c25b7dcfa8d55af6eb0b7b7d6`. Latest PR head passed the GitHub Actions Android debug build. PDF/EPUB and timetable behaviour still require Android device validation.
- Fitness audit: existing implementation is `lib/features/fitness/fitness_page.dart`; it already provides an editable seven-day plan, generic workout CRUD, sleep history and intensity/volume fields. It is not yet a structured 12-week training engine and does not have dated body measurements, test history or fitness-specific trend charts.
- SQLite schema is v8. Existing workout/sleep/habit data must remain intact. Local ZIP backup archives the DB; cloud progress sync has an explicit table allowlist in `lib/core/firebase/progress_backup.dart`. Any future fitness tables must be added to cloud upload/restore and backup validation, not just SQLite.
- Home and More currently open Fitness as a standalone route; preserve that navigation pattern unless a tested navigation improvement is justified.
- Detailed requirements, proposed v9 schema, migration/sync rules, safety constraints, wave plan and acceptance criteria: `docs/fitness-module-plan.md`.
- User-provided starting benchmark is 20 consecutive clean push-ups. Weekly body weight is user-entered; no future values or sample progress are to be seeded. Other measurements/benchmarks remain empty until recorded.
- Wave 1 plan is documentation only; no Fitness application code or database schema has been changed yet. Next: implement Wave 2 versioned programme definitions and exercise catalogue, then session execution. Do not claim Android device validation until performed.


## Fitness Wave 2 — programme engine and exercise library (in progress, 2027-01-02)
- Added `lib/features/fitness/training_program.dart`: versioned 12-week programme, phase boundaries, weekday schedule and phase-scaled exercise prescriptions. Targets are separate from actual results.
- Added `lib/features/fitness/exercise_library.dart`: offline exercise form notes, setup, common mistakes, regression, progression and safety notes for every exercise in the programme.
- Added `lib/features/fitness/training_program_card.dart` and exposed it in the existing Fitness screen. It previews the selected programme week, today's session, all seven days and exercise instructions.
- The programme includes strength, isometrics, solo movement/conditioning, mobility and rest. It deliberately excludes dead hangs and door-frame hanging because the programme is no-equipment.
- Added unit tests for phase boundaries, schedule mapping, progression and catalogue coverage.
- No schema migration or new stored progress yet. The week selector is a preview only; it does not enrol the user, auto-advance weeks or mark sessions complete. Those behaviours belong to Wave 3 and require persisted session state.
- CI is running against branch head after the first implementation commits. Do not merge until analysis, tests and Android build all pass; review any CI diagnostics and fix before proceeding.


## Fitness Wave 3 — structured workout execution (2027-01-02, implementation in progress)
- Added SQLite schema v9 tables: `fitness_program_enrollments`, `fitness_program_sessions`, and `fitness_exercise_logs`; added nullable `workouts.fitness_session_id` to link new completed sessions to the legacy workout history.
- Added `FitnessSessionRepository` for enrolment, idempotent planned-session creation, lifecycle transitions (start/pause/resume/skip/cancel/complete), actual exercise logging and legacy workout creation on completion.
- Added `FitnessSessionRunner` and connected it to today's programme card. It captures actual reps/holds, effort, notes and elapsed active duration.
- Added all three tables to `ProgressBackup.tables`; local backup validation requires them for schema v9 while retaining compatibility with older schema versions.
- Existing generic workout CRUD and all prior workout rows remain unchanged.
- Validation is pending on branch `fitness/session-execution-wave3`. Do not merge until Dart analysis, tests and Android build pass. Follow up on actual device for pause/resume timing, app interruption recovery and workout completion UX.


## Fitness Wave 3 — structured workout execution (merged 2027-01-02)
- PR #19 squash-merged to `main` at `a2f136bdd155eb98429fade39c0d742cc5156572`.
- Exact PR head `803887d1df545c177a1026012ba387fddc18a9de` passed Flutter analysis/tests and Android debug APK build in GitHub Actions.
- Schema v9 adds programme enrolments, planned/completed sessions, exercise logs and nullable workout linkage. Cloud snapshots and local backup validation include the new tables.
- Device testing remains outstanding for app interruption, pause/resume timing, repeated exercise logging and completion UX. Do not claim physical-device verification.

## Fitness Wave 4 — measurements and benchmarks (implementation in progress, 2027-01-02)
- Working branch: `fitness/measurements-benchmarks-wave4`; based on Wave 3 merge commit above.
- Specialist reviews: data architect (schema and constraints), exercise-science reviewer (benchmark definitions and safe retest framing), Flutter/SQLite engineer (forms and persistence), data-integrity reviewer (migration/backup/sync), QA (validation and regression).
- Schema v10 adds `fitness_measurements` and `fitness_benchmarks`. Body weight is stored in kg once per local calendar week; waist is optional in cm. Historical entries are retained and explicit edits are supported.
- Only seed the user-provided 20 clean push-up baseline; other benchmark metrics remain empty until recorded. Benchmarks are dated retests; programme targets never become measured results.
- Local backup validation and cloud snapshot allowlist must include both v10 tables. No chart history or fabricated sample series is added in this wave; visual trends are Wave 5.
- Remove the Fitness top banner as explicitly requested. No other existing workout/sleep data should be altered.
- Validation/device checks pending. Keep this note updated with the final PR, CI runs, limitations and next steps.

- Wave 4 implementation now adds `FitnessProgressRepository` and `FitnessProgressCard`: weekly weight in kg, optional waist in cm, dated benchmark entry/edit/delete, per-week weight uniqueness, date-level duplicate protection and range validation. The Fitness page top header banner has been removed.
- Schema v10 baseline is seeded once during migration: 20 clean consecutive push-ups, source `user_baseline`, with explicit user-provided note. No other benchmark or body-measurement values are seeded.
- Schema v10 migration is applied in both fresh database creation and upgrade paths. Local backup validation requires the v10 tables; cloud snapshot upload/restore table allowlist includes them. Cloud restore remains exact-schema only; v9 snapshots are not auto-upgraded.
- Added unit tests for measurement ranges, benchmark ranges and Monday-based weekly weight anchoring, plus schema assertions. PR #20: https://github.com/emmanuelcalistoh850/Self-impromptu/pull/20. Latest head at initial CI submission: `5678b392c32b2fefe1117f49eeb9fb6663d85a73`; Flutter checks and Android debug build were queued/running. Do not merge until both finish successfully on the latest PR head.
- Wave 4 follow-up: verify upgrade from a populated v9 database and fresh install; confirm baseline is inserted once; verify same-week weight duplicate rejection and edits; test waist and benchmark history; create/inspect local backup and restore; verify cloud upload/restore under schema v10; check narrow Android layouts. No physical-device validation has been performed in this implementation session.


## Wave 4 review correction — cloud restore ordering
- Code review identified a foreign-key ordering issue in the cloud restore table list: completed legacy workout rows can reference structured fitness sessions, so enrolments and sessions must be restored before workouts.
- Reordered `ProgressBackup.tables` to insert parent rows before dependent rows; reverse-order deletion now removes dependent exercise logs/workouts before their session/enrolment parents.
- CI initially caught a stale schema test expecting version 9 after the v10 migration. Updated the test to assert schema version 10 and fixed the migration SQL assertion separator.
- Latest candidate commit: `325b72aa021c46e74012b78744f20a4c0c318210`. Validation is running against this exact head; do not merge until both workflows complete successfully.


## Fitness Wave 5 — progress dashboard and charts
- Added an offline-first progress dashboard using the existing SQLite records: weekly body-weight history, maximum clean push-ups, plank hold, and workout consistency (distinct logged workout days per Monday-based week, last eight weeks).
- Charts use a lightweight Flutter CustomPainter; no chart dependency or network calls were added. Missing data is shown as an empty state; no synthetic progress values are generated.
- Each chart shows its recorded values, dates, record count and change from first to latest where applicable. One-record series are explicitly identified as insufficient for a trend.
- Dashboard is placed directly below the measurements/benchmarks card on Fitness. Existing records remain the source of truth; no duplicate tracking tables were added.
- Added a unit test for Monday-based week grouping. CI must validate analyzer, all tests and Android debug build before merge.
- Wave 5 specialist review roles: Flutter data-visualization engineer (chart legibility/responsiveness), SQLite/data analyst (query correctness and truthful aggregation), accessibility reviewer (textual values/empty states), QA engineer (empty/single/multiple data cases), release engineer (dependency and build impact).
- Follow-up: test on narrow Android screen; verify chart rendering with zero, one and multiple records; verify weight unit/precision and benchmark units; verify weekly consistency excludes unlogged days and groups across year boundaries; compare chart points with raw SQLite rows; perform on-device visual and performance check. No physical-device testing claimed.


## Wave 6 implementation notes

Offline movement sequences integrated into exercise guide; schematic illustrations for squat, push-up and forearm plank only. Other exercises retain text cues. Illustrations are schematic, not a substitute for technique guidance. Follow-up: validate visual legibility and accuracy on device; expand remaining poses. Roles: biomechanics reviewer, visual learning designer, Flutter engineer, QA.

CI validation and integration pending. Physical-device validation pending.
