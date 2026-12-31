# Phase 10 — Local notifications and reminders

## Implemented
- Local notifications are initialized at app startup; reminder preferences remain in the SQLite settings table.
- Android 13+ notification permission is requested only when the user enables a reminder or sends a test notification.
- Study reminders fire approximately 10 minutes before upcoming planned sessions.
- Project task reminders fire around 9:00 AM on the due date for unfinished tasks.
- Daily habit reminders recur at a user-selected local time.
- Changing, completing, reopening or deleting a study session refreshes scheduled study alerts.
- Creating, editing or changing a project task refreshes deadline alerts.
- Reminder settings can be enabled or disabled independently, and a test notification is available.
- Scheduled notifications are configured to be re-established by Android after device reboot or app update.

## Delivery and platform constraints
- The app uses Android inexact scheduling (inexactAllowWhileIdle) to avoid requiring special exact-alarm access.
- Android may delay inexact alerts while idle or under battery restrictions. This is not a precise alarm clock.
- Future study and deadline reminders are bounded to a 45-day scheduling window and a maximum of 140 scheduled entries per category to avoid excessive alarm registration.
- No push service, server, network connection or account is required.
- The app does not request exact-alarm, full-screen-intent or Do Not Disturb bypass permissions.

## Android build configuration
The CI-generated Android scaffold is configured for compile SDK 37, Java 17, Android Gradle Plugin 9.1.1, core-library desugaring and multidex. The manifest includes the boot-completed permission and notification scheduling receivers. These changes are generated in the workflow because the repository intentionally does not commit the Android scaffold.

## Acceptance checks
1. Install the APK on Android 13+ and allow notification permission when enabling reminders.
2. Deny permission and verify reminders stay disabled with a clear explanation.
3. Enable a study reminder and verify a planned session receives a scheduled notification.
4. Complete, edit, reopen and delete a session; verify old reminders are cancelled or rescheduled.
5. Enable task reminders and verify only unfinished tasks with a future due date are scheduled.
6. Complete a task or change its due date; verify its reminder is cancelled or moved.
7. Enable the daily habit reminder, change its time and verify the recurring reminder uses device-local time.
8. Restart the app and reboot the phone; verify scheduled reminders are restored.
9. Send a test notification and verify Android displays it.
10. Test with battery saver and app background restrictions enabled; document any delivery delay.
11. Run Flutter analysis, tests and Android APK build.

## Remaining device checks
Notification delivery timing and permission prompts must be verified on the target Samsung Android phone. Inexact alarms may be delayed; users requiring strict, exact timing would need a separate product and permission decision.
