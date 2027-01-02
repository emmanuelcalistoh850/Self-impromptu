# Final functional audit

## Implemented
- Correct EPUB word splitting to use whitespace, with tests for empty input and 350/351-word boundaries. EPUB units are reflowed sections, not printed pages.
- Existing imported EPUBs retain their previously calculated totals. Review and correct totals using the library editor where necessary; no automatic destructive rewrite is performed.

## Release gates and follow-ups
- Integrate fitness PRs #22–24 and run the full test and Android build workflows on the integrated commit. Branch checks alone do not validate the combined application.
- Verify reading import, progress, study rotation and re-enrolment on a physical Android device.
- Verify local backup and restore with a disposable copy, including library files and rollback; verify cloud restore separately. Cloud snapshots exclude book files and require compatible schema versions.
- Review the two signed-release workflows before publishing: the older workflow automatically changes the version on main pushes; the other publishes only when explicitly dispatched. Avoid duplicate or downgraded releases and choose a single release procedure.
- Verify the application ID and signing certificate match the installed release before attempting an in-place update. Do not uninstall or clear app data to work around a signature mismatch.
- Record device results and unresolved defects before release. Automated checks do not substitute for physical-device acceptance.
