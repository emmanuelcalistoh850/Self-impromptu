# Android build foundation

The Build Android APK workflow generates the Flutter Android scaffold in the runner using the stable Flutter SDK and package ID com.wilktech.self_impromptu. The scaffold is generated at build time, not committed to the repository. Java 17 is installed, dependencies resolved, analysis and tests run, and a debug APK built and uploaded.

## Download on Android
1. Open https://github.com/emmanuelcalistoh850/Self-impromptu/actions
2. Select Build Android APK, then the latest successful run.
3. Download the self-impromptu-android-debug artifact. Extract the ZIP and open app-debug.apk.
4. If prompted, allow installation from the app used to open the APK. Disable that permission afterwards.

## Limitations
This is a debug build for testing, not a signed production release. Cloud runners may generate different debug signing keys on each build; Android may reject an update. Uninstalling can erase local data. Do not store important records until backup and stable release signing are implemented.

## Manual build
Run the workflow from Actions > Build Android APK > Run workflow. A successful workflow and uploaded artifact are required before calling the APK ready. Physical installation and offline testing remain separate acceptance gates.
