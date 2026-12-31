# Android build and release process

## Package and build model
The package ID is `com.wilktech.self_impromptu`. The Android scaffold is generated in GitHub Actions rather than committed to the repository. The workflows use Flutter stable and Java 17, configure Android notification receivers and dependencies, run analysis/tests, then produce APK artifacts.

## Debug APK for device testing
The **Build Android APK** workflow runs on changes to app source, tests, dependencies and its workflow file.

1. Open https://github.com/emmanuelcalistoh850/Self-impromptu/actions
2. Select the latest successful **Build Android APK** run.
3. Download `self-impromptu-android-debug`.
4. Extract the ZIP and open `app-debug.apk` on Android.
5. If prompted, allow the Android Files/browser app to install unknown apps for this operation.
6. Disable that temporary permission afterwards.

The debug APK is for testing, not production. Cloud runners can generate different debug signing keys on different builds; Android may reject a debug update. Uninstalling can remove local data. Export a verified backup before reinstalling or clearing application storage.

## Production-signed APK and App Bundle
The production workflow is `.github/workflows/release-android.yml`. It expects a private Android keystore and four GitHub Actions repository secrets:
- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

See [release signing runbook](release-signing.md) for Termux keystore creation, secret configuration and release procedures. The keystore and passwords must never be committed to the public repository. The signed release workflow has not been run until secrets have been configured and a version tag is pushed or the manual workflow is dispatched.

Successful release runs upload `self-impromptu-android-release`, containing `app-release.apk` and `app-release.aab`.

## Verification gates
A successful Flutter checks run means dependency resolution, static analysis and automated tests passed. A successful debug build means an installable APK compiled and was uploaded. Neither result substitutes for physical-device acceptance.

Before production release:
1. Complete the Phase 12 Android acceptance matrix.
2. Verify backup → reinstall → restore on the target phone.
3. Configure and back up the permanent production keystore.
4. Build and test the signed APK and AAB.
5. Verify a signed upgrade over the previous signed version without uninstalling.

## Data safety
Do not install an update by uninstalling the existing app when it contains records that have not been backed up. Android app-private files and SQLite data can be removed on uninstall. Debug and production signing keys differ, so plan the transition before storing important personal data in a release install.
