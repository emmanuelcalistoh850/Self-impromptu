# Final audit follow-up

## Implemented on this branch
- Correct EPUB whitespace tokenization in import and reader using one shared helper; add a unit test.
- Existing imported EPUB totals may need a controlled recalculation; do not silently overwrite user progress.

## Release gates
- Integrate phases 6–8 and this correction; run Flutter analysis, tests and Android build on the combined commit.
- Reconcile the two signed-release workflows before publishing. The legacy release workflow uses a different version scheme and secret names; verify the selected workflow against the existing signing key and application ID.
- Confirm update over the installed app without uninstalling; back up first and verify retained data.
- Test local full backup and restore on a device. Cloud snapshots contain records, not imported book files; retain local full backups.
- Verify notification permissions, scheduled reminders, PDF/EPUB import and reading, study rotation, fitness and recovery, and offline operation on Android.
- Record actual test evidence and outstanding limitations in the final manual. Do not mark device tests passed without evidence.

## Future risks
- Large libraries and cloud snapshots: monitor storage, memory and snapshot size limits.
- Multi-device cloud conflicts require explicit resolution; cloud backup is not bidirectional synchronization.
- Android and Flutter dependency changes require periodic release regression checks.
- Update checking compares semantic version components, not build number; publish a higher version and preserve signing identity.

## Release preparation: 0.3.0+4
- Waves 6 and 8 merged; wave 7 recovery guide integrated through PR 27.
- Signed publishing is now manual via Publish signed Android release; the competing automatic workflow was removed. Supply version 0.3.0 matching pubspec. The workflow requires ANDROID_KEYSTORE_BASE64, ANDROID_STORE_PASSWORD, ANDROID_KEY_PASSWORD and ANDROID_KEY_ALIAS. Use the original signing key and verify the certificate against the installed release before distribution.
- Run Flutter checks and a signed build on the final commit. A successful build is not a physical-device acceptance test.
- Before updating, export a full local backup (including book files). Install over the existing app; do not uninstall or clear storage. Verify data, reading progress, reminders, fitness recovery, backup/restore and offline operation.
- Cloud snapshots exclude book files; retain local backups. Existing EPUB totals may require a controlled recalculation; do not overwrite progress.
- Release approval remains conditional on successful CI, signing identity verification and device acceptance.
