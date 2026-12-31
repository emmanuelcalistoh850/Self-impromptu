# Phases 4–5: Study and library

## Study sessions implemented
- Create and edit a scheduled study session with title, subject, start date/time, planned duration and notes.
- Mark a session completed and record actual study minutes.
- Reopen completed sessions, edit details or delete a session.
- Preserve session history and completion measurements in local SQLite.
- No internet connection is required for creating or managing sessions.

## Library implemented
- Import PDF and EPUB files; files are copied into the app's private documents directory.
- Open imported documents using an installed Android reader.
- Edit title, author, subject/category and reading progress.
- Track current page and total pages where page counts are known; progress percentage is derived from page counts.
- Keep percentage-only progress available for EPUBs or documents without a known page count.
- Group the library by subject and remove a book together with its private file copy.

## SQLite version 5 migration
The v5 migration adds actual study minutes, completion timestamp and notes to study sessions, and author, subject, total page count and current page to books. Existing rows are preserved; newly added fields default to null/empty/zero as appropriate. Migration runs sequentially after v2, v3 and v4 when upgrading older installations.

## Acceptance checks
1. Upgrade an existing v4 database and verify prior study sessions and books remain.
2. Create, edit, complete, reopen and delete study sessions.
3. Record actual minutes different from planned duration and verify it remains after restart.
4. Import both PDF and EPUB, force-close/reopen the app and confirm files remain accessible offline.
5. Edit author, subject, total pages and current page; verify percentage and grouping.
6. Verify page validation rejects negative pages and current page greater than total pages.
7. Remove a book and confirm its local record and private file are removed.
8. Run Flutter analysis/tests and build an APK.
9. Verify the module on the target Android phone, including a narrow viewport and airplane mode.

## Remaining
- Scheduled study notifications are delivered in Phase 10.
- Reading position is recorded manually; the external PDF/EPUB reader does not automatically synchronize its current page with this app.
- Device-specific file-picker and document-reader behavior must be verified on Android.

This phase cannot be signed off until the migration, CI and target-device acceptance checks pass.
