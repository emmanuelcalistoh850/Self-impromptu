# Phase 11 — Offline backup and restore

## Implemented
- Create a single ZIP archive containing the SQLite database and the complete imported PDF/EPUB library.
- Include a versioned manifest with database schema version, creation time, file inventory, byte sizes and SHA-256 digests.
- Share the backup through Android's system share sheet so it can be saved to phone storage, cloud storage or another private destination.
- Select an existing ZIP archive through Android's file picker.
- Validate archive format, entry names, file counts, size limits, checksums, database schema and SQLite integrity before replacing current data.
- Reject traversal paths, absolute paths, unexpected archive entries, symbolic links, duplicate entries and database versions newer than the installed app.
- Create a pre-restore safety backup before a restore operation.
- Replace the database and imported library from staged files; run supported database migrations after restore.
- Attempt automatic rollback if database migration or file replacement fails.
- Keep all backup and restore processing local; no cloud account or server is required.

## Backup format
- Format name: `self-impromptu-backup`
- Format version: 1
- Database schema version: recorded in the manifest.
- ZIP entries: `manifest.json`, `database/self_impromptu.db`, and `library/<relative file path>`.
- SHA-256 digests detect damaged or altered files; they do not encrypt the archive or authenticate its creator.
- Current safety limits: 256 MB compressed archive, 512 MB expanded archive, 200 MB per file and 1,200 archive entries.

## Important security and recovery notes
Backup ZIP files are not encrypted. They contain personal journal records, goals, habits, project data and imported documents. Store backups privately and keep an independent copy outside the phone. Do not post backup files publicly.

Restoring replaces the current local dataset. The app validates the archive before starting, creates a pre-restore safety backup and attempts rollback on a failed restore. The user should not close the app or power off the phone during restore.

Older schema versions that the installed application knows how to migrate may be restored. A schema version newer than the installed app is rejected without replacing current data.

## Acceptance checks
1. Create a backup with an empty library and with multiple imported PDF/EPUB files.
2. Share the archive and save a copy to phone storage.
3. Open the ZIP on another device or file manager and confirm the manifest, database and library files are present.
4. Create new records after the backup, restore the backup and verify those later records are replaced by the backed-up state.
5. Confirm imported documents open after restore and their progress values remain correct.
6. Attempt to restore a damaged ZIP, missing database, altered checksum, duplicate file, path traversal entry and unsupported future schema; confirm each is rejected before current data is changed.
7. Restore an older supported schema and verify migrations preserve the backed-up records.
8. Simulate a restore failure and verify the previous data is recovered from the safety copy.
9. Verify that all operations work in airplane mode.
10. Run Flutter analysis, automated tests and an Android build; perform device testing on the target phone.

## Remaining device checks
- Verify large archives against the phone's available memory and free storage.
- Verify Android file-picker access from Downloads and shared-storage providers.
- Perform a full backup → fresh install/restore → record reconciliation test before release sign-off.
