# Architecture

## Constraints
- Android standalone APK; no mandatory server or subscription.
- Flutter/Dart UI, SQLite structured data, app-private files for documents.
- Offline operation by default; user-initiated backup and restore.
- Feature modules depend on shared core, not on each other's UI.

## Proposed structure
```
lib/
  main.dart
  app/             # navigation, theme, bootstrap
  core/            # database, files, notifications, shared utilities
  features/
    dashboard/
    study/
    library/
    habits/
    fitness/
    projects/
    goals/
    journal/
    analytics/
    backup/
test/
docs/
```

## Data
Use versioned SQLite migrations, foreign keys and transactions. Store document paths relative to app storage. Keep backups versioned and validate before restoring. Define data models and migrations before implementing screens.

## UI
Navy and red WilK Tech branding. Adapt licensed open-source templates where suitable; record attribution and license obligations. Support small Android screens and accessible text.

## Build
GitHub Actions will build and test the APK. Do not commit signing keys or personal data. Release signing and backup format require separate implementation.
