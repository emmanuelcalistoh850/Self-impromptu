# Self Impromptu — installation and operation manual

WilK Tech · Offline-first personal productivity app

## 1. Purpose and operating model
Self Impromptu is a personal productivity application for study, reading, fitness, recovery, habits, project work, goals, journaling and activity analytics. Core records are stored locally in SQLite. The application is designed to operate without an account or persistent network connection after installation.

## 2. Installation
### Debug/test installation
1. Open the repository's GitHub Actions page: https://github.com/emmanuelcalistoh850/Self-impromptu/actions
2. Open the latest successful **Build Android APK** run.
3. Download the `self-impromptu-android-debug` artifact and extract the ZIP file.
4. Open `app-debug.apk` using the Android Downloads or Files app.
5. If Android requests permission, allow the Files/browser app to install unknown applications for this installation.
6. Install and launch Self Impromptu.
7. Disable the temporary unknown-app installation permission after installation.

Debug APKs are test builds. A debug signing key can change between cloud builds; Android may refuse to update an existing debug install. Never uninstall an app containing important unexported data.

### Production installation
Use only the signed release APK produced by the release workflow after the release keystore and GitHub secrets have been configured. The signed App Bundle is for a supported distribution channel.

## 3. Navigation
The bottom navigation provides:
- **Home:** local daily overview.
- **Study:** scheduled sessions, actual-duration capture and session history.
- **Projects:** project board, tasks, deadlines and time tracking.
- **Habits:** daily check-ins, weekly targets and current streaks.
- **More:** Fitness & recovery, Library, Goals, Journal, Analytics, Reminders and Backup & restore.

Use Android Back to return from a module to the previous screen.

## 4. Study workflow
1. Open Study and select **Schedule session**.
2. Enter a title, optional subject, start date/time, planned duration and notes.
3. Use the session menu to edit, mark complete, reopen or delete.
4. When completing, enter actual minutes studied. Analytics uses this value; older records without it use planned duration.
5. Keep dates and times accurate because reminders and activity attribution use the device's local timezone.

## 5. Library workflow
1. Open More → Library.
2. Import a PDF or EPUB file. Self Impromptu copies the file into its private app documents directory.
3. Edit title, author, subject, total pages and current page.
4. For books with page counts, reading percentage is derived from current page / total pages.
5. Open a book to launch an installed compatible document reader.
6. Record progress manually after reading. The external reader does not automatically synchronize its current page with Self Impromptu.

Removing a book deletes the library record and the app-private copy. Export a backup first if the document must be retained.

## 6. Fitness and recovery
1. Open More → Fitness & recovery.
2. Edit the seven-day programme to match your schedule.
3. Log workouts with duration and optional sets, repetitions, rounds and intensity.
4. Edit or delete an incorrect workout from its history menu.
5. Log sleep start/end, optional quality and notes. Overnight records are supported.
6. Edit or delete sleep records from the recovery history.
7. Use the 7-day sleep average and latest-30-record average as personal tracking summaries, not medical assessments.

The programme is a user-editable planner, not a prescribed clinical or athletic regimen. Stop activity and seek appropriate medical help for concerning symptoms.

## 7. Habit workflow
1. Open Habits.
2. Add a habit and choose a weekly target from 1 to 7 days.
3. Check it when completed. You can correct the same day's check-in by toggling it again.
4. The app displays a current streak and completed check-ins across 7 and 30 days.
5. Edit the name or target without deleting historical check-ins.
6. Archive habits that are no longer active. Their history is retained.

A missing check-in is not treated as a completed day. The weekly target is a personal target, not an automatic judgment.

## 8. Projects and programming time
1. Open Projects and create a project.
2. Add tasks with priority and optional due date.
3. Move tasks among open, doing and done. Edit task title, priority and deadline from task details.
4. Add subtasks and check them off.
5. Start the project timer from its Time tab. You can optionally associate the session with a task, choose a programming language/tool and enter a short work description. Choose the task from the current project's task list.
6. Stop the timer when work ends. Only one project timer may run at once; the active timer survives an app restart.
7. Project cards show task progress, overdue tasks and tracked time. Analytics groups stopped work logs by project, task and language where those tags were supplied.

General project sessions remain valid and can be started without a task or programming language.

## 9. Goals and journal
Goals can have a category, priority, period, target date, notes and milestones. Update goal status and milestone completion as progress changes.

Journal entries can include reflections, achievements, lessons learned and tomorrow's priorities. Mood and productivity are optional ratings from 1 to 5. Entries can be edited or deleted.

## 10. Analytics and CSV export
Analytics offers preset 7-, 30-, 90- and 365-day periods and a custom date range of up to 366 days for activity reporting. It also includes all-time progress summaries for books, goals, milestones, projects and tasks.

Use **Export CSV report** to open Android's share sheet and choose a spreadsheet or file-storage destination. CSV export is user-initiated; the app does not upload the report to WilK Tech or another server.

Read metric descriptions in the app and Phase 9 documentation. In particular, reading-page totals are current page positions, and sleep averages are calculated from valid recorded sleep entries.

## 11. Reminders
Open More → Reminders:
- Enable study reminders to be notified approximately 10 minutes before a planned session.
- Enable project deadline reminders for unfinished tasks on active projects.
- Enable the daily habit reminder and select a local reminder time.
- Use **Send test notification** to verify Android notification access.

Android may delay inexact reminders during idle or battery-saving periods. On Android 13 and later, allow notification permission. Check Android Settings → Apps → Self Impromptu → Notifications if alerts are blocked. Battery optimization settings can also affect delivery. The app does not request exact-alarm access.

## 12. Backup and restore
Open More → Backup & restore.

### Create a backup
1. Select **Create and share backup**.
2. In the Android share sheet, choose a private destination such as Downloads, a private cloud-drive folder or another storage location.
3. Confirm that the ZIP archive was saved and keep at least one independent copy outside the phone.

The archive includes the SQLite database, app settings and imported PDF/EPUB files. Backup files are not encrypted. They contain private journal records and other personal information; protect them accordingly.

### Restore a backup
1. Choose the backup ZIP file.
2. Review its date, database version, document count and uncompressed size.
3. Confirm only when you intend to replace the current local dataset.
4. Keep Self Impromptu open until restore completes.
5. Close and reopen the app so all screens refresh from the restored database.

The app validates the archive before replacement and creates a pre-restore safety backup. A newer unsupported database version or invalid archive is rejected. Always keep a copy of the backup outside the app and phone.

## 13. Offline use
Study, library metadata, fitness, sleep, habits, projects, goals, journal and analytics are local. Imported documents can be opened offline after the file is imported and a compatible reader is installed. Sharing a backup or CSV may open another application and can require the destination app's own connectivity.

## 14. Troubleshooting
| Problem | Action |
| --- | --- |
| App fails to install an update | Confirm whether the APK is a debug or production build. Debug signing keys can differ; do not uninstall before exporting a backup. |
| Imported book will not open | Confirm the file exists in the library and install a compatible PDF/EPUB reader. Re-import from the original if missing. |
| Reminder not shown | Check Android notification permission, app notification channel, battery restrictions and whether the reminder is scheduled in the future. Inexact delivery can be delayed. |
| Analytics appears empty | Confirm that records fall inside the selected date period; some progress metrics are all-time while activity metrics are period-based. |
| CSV not saved | Choose a destination in the Android share sheet; verify the receiving app has storage access. |
| Restore rejects a backup | Confirm the file is a Self Impromptu backup ZIP, not an extracted folder or an unsupported newer backup. Keep the current data unchanged and retain the source ZIP. |
| App data is missing after reinstall | Android private data is removed on uninstall. Restore from a backup created before uninstalling. |

## 15. Data and privacy
The application is local-first. Do not share screenshots, CSVs or backup ZIPs containing personal records publicly. Protect Android device access. Keep backups outside the phone and test restore before relying on them as the only recovery method.
