# Phase 12 — Quality assurance, Android release and operations

## Delivery roles
| Role | Responsibility | Required evidence |
| --- | --- | --- |
| Product manager | Scope, priorities, acceptance and release approval | Phase register and defect list |
| Software architect | Offline-first design, feature boundaries and compatibility | Architecture and migration review |
| Flutter engineer | UI, workflows, accessibility and error handling | Analyze/test results and device walkthrough |
| Database engineer | SQLite integrity, migrations, indexing and restore safety | Migration tests and restore validation |
| QA engineer | Functional, regression, negative and offline testing | Completed acceptance matrix and defect references |
| UI/UX designer | WilK Tech navy/red consistency and mobile readability | Light/dark and text-scaling screen review |
| DevOps/release engineer | Reproducible builds, artifacts, signing and versioning | Build logs, hashes and release notes |
| Security reviewer | Personal-data protection, secret handling and permissions | Secret scan, permission review and backup security notes |

The repository owner retains control of the production keystore and final release approval.

## Automated CI gates
The Flutter checks workflow must pass:
1. Dependency resolution.
2. `flutter analyze --no-fatal-infos`.
3. `flutter test`.

The debug Android workflow must also pass:
1. Generate Android scaffold.
2. Apply application label, notification receivers, boot restoration and Android Gradle configuration.
3. Resolve dependencies and align Android plugin compile SDK.
4. Analyze and run tests.
5. Build `app-debug.apk` and upload `self-impromptu-android-debug`.

A successful workflow proves source analysis, automated tests and compilation. It does not prove runtime behavior on the user's phone.

## Android device acceptance matrix
Run this matrix on the target Samsung Android phone. Repeat offline cases with airplane mode enabled.

| Area | Test | Pass condition |
| --- | --- | --- |
| Install | Install current debug APK | App launches without crashing |
| Navigation | Open Home, Study, Projects, Habits and all More items | Correct page opens; Back returns correctly |
| Brand | Inspect all screens in light and dark modes | Navy/red system is consistent; no clipped content |
| Accessibility | Set font size to 130–150% | Forms/cards remain usable; content scrolls |
| Study | Create/edit/complete/reopen/delete a session | Records persist after force-stop and restart |
| Study analytics | Complete with actual minutes different from planned | Analytics and CSV use actual minutes |
| Library | Import PDF and EPUB, edit subject/page progress | Files remain accessible after restart and offline |
| Library validation | Enter invalid page numbers | Negative page and current page above total are rejected |
| Fitness | Edit weekly plan and workout metrics | Values persist after restart |
| Sleep | Create/edit/delete overnight sleep; set quality | Valid intervals persist and recovery summary recalculates |
| Habits | Create/rename/archive habit and change weekly target | History and streaks remain intact |
| Projects | Create project, add/edit tasks, change status/deadline | Board, overdue count and project tracked time update |
| Project timer | Start a timer with task/language/description tags, restart, stop | One timer survives restart and duration is correct |
| Goals | Create/edit goal and milestones | Goal metadata and progress persist |
| Journal | Create/edit/delete entry and ratings | Ratings persist or clear independently |
| Analytics | Compare preset and custom-range analytics totals with records | Period totals reconcile |
| CSV | Export and open in spreadsheet application | Headers, escaping and numeric values are correct |
| Notifications | Allow permission and send test notification | Android displays the test |
| Notification denial | Deny permission and enable a reminder | App explains permission requirement; no crash |
| Study alerts | Create/edit/complete a future session | Old alert is cancelled or rescheduled |
| Deadline alerts | Edit deadline or complete task | Only valid unfinished-task alert remains |
| Habit alert | Set daily reminder time | Alert is scheduled in device-local time |
| Reboot | Reboot phone with pending reminders | Pending reminders are restored |
| Battery saver | Restrict background activity | Any inexact delivery delay is documented |
| Backup | Create and share ZIP | Database, manifest and imported documents are included |
| Restore | Restore after creating newer test records | Dataset matches archived state |
| Restore negative | Try damaged ZIP, altered checksum, traversal path and future schema | Archive rejected before current records change |
| Recovery | Exercise restore rollback path | Previous dataset is recovered or safety archive remains available |
| Offline | Repeat core workflows in airplane mode | No core workflow requires network access |

## Release signing
The signed release workflow is stored at `.github/workflows/release-android.yml`. It expects four GitHub Actions repository secrets:
- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

Create and back up a private signing keystore before the first production build. Never commit the keystore, base64 contents, passwords or `key.properties`. Keep an offline backup of the original keystore and credentials. Losing or replacing the keystore can prevent upgrades to installed production copies.

The workflow validates the keystore and alias, builds a signed APK and App Bundle, and uploads `self-impromptu-android-release`. The workflow has not been executed until the repository secrets are configured and a tag beginning with `v` is pushed, or the manual workflow is dispatched with `build_signed_release=true`.

## Release acceptance
A production release is accepted only when:
1. Current main branch has green Flutter checks.
2. A debug APK build and artifact upload succeeded.
3. Device acceptance has been completed and defects are resolved or explicitly accepted.
4. Backup → clean install → restore round trip succeeded on Android.
5. The release keystore has been backed up securely and GitHub secrets are configured.
6. The signed APK/AAB build succeeded.
7. Package ID, version code/name, signing certificate and artifact SHA-256 are recorded.
8. Release notes, installation instructions and backup warning accompany the artifact.

Do not label a debug artifact as a production release. Do not uninstall a device with important local data until a backup has been exported and verified.
