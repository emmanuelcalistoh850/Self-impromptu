# Self Impromptu — delivery roles, UI audit and remediation

## Delivery model

Use specialist responsibilities with one accountable owner for each workstream. These are work roles, not a claim that separate people or autonomous agents have completed independent reviews. The repository owner retains product decisions, production credentials and release approval.

| Role | Accountable work | Required evidence |
|---|---|---|
| Product owner / delivery lead | Requirements, priorities, scope control and acceptance decisions | Ordered backlog, acceptance criteria, release decision |
| UX researcher / interaction designer | Information architecture, user journeys, task flows, low-fidelity screen plans and usability review | Screen-flow map, interaction notes and device review findings |
| Visual / design-system engineer | WilK Tech design tokens, typography, spacing, reusable Flutter components and theme parity | Shared widget library, component tests and design-system rules |
| Feature UI engineer | Implement module screens and interaction states without changing domain behaviour unintentionally | Reviewed Dart changes and workflow tests |
| Domain / database engineer | SQLite contracts, migrations, persistence, repository correctness and data recovery | Migration tests, integrity checks and preservation tests |
| Accessibility / responsive QA | Narrow-screen layout, text scaling, touch targets, contrast, semantics and dark-mode review | 360 px / 400 px checks, 1.3–1.5 text scale and defect list |
| Functional QA engineer | Positive, negative, regression and offline acceptance across every module | Completed test matrix with reproducible results |
| Security / recovery reviewer | Backup validation, restore safety, permissions and local-data handling | Backup/restore round-trip evidence and security checklist |
| Release / CI engineer | Reproducible debug/release builds, signing, versioning and release artifacts | Green CI run, artifact checksum and signed-release record |

### Working agreement

- Product owner approves scope and acceptance criteria before implementation.
- UX and design-system responsibilities agree the interaction and component pattern before module refactoring.
- Feature UI changes must preserve existing repository calls and database semantics unless the domain/database role approves a change.
- QA writes or updates tests in the same pull request as the feature.
- CI must pass before merge; visual approval additionally requires inspection on the physical phone.
- Release engineering does not call a debug APK a production release.
- Work is merged in small pull requests. Do not stack unverified changes on a failing branch.

## Source-based UI audit

The audit reviewed the current source structure, not just the screenshots or the design description.

### Findings

1. **The previous redesign was narrow.** The merged redesign primarily upgraded Home, More, navigation and the theme. Most feature screens still used standalone layouts.
2. **The design tokens were not enough.** A theme existed, but there was no shared workspace component layer. Feature screens independently assembled their page headings, metric summaries, cards and empty states.
3. **Several empty states were not actionable.** Study, fitness and library previously returned plain text when empty; some pages did not tell the user what to do next.
4. **Information hierarchy was weak.** Multiple modules presented a generic summary ListTile followed by dense record ListTiles. Important data, progress and contextual actions competed for the same visual weight.
5. **Module navigation and headers were inconsistent.** Some destinations relied on the shell AppBar; others created their own Scaffold/AppBar. This made pages feel like separate applications.
6. **The widget test surface was too small.** The shell test checked the Home message and one navigation destination. There were no direct tests for shared UI components or narrow-screen text scaling.
7. **Physical-device evidence was missing.** CI analysis, tests and APK compilation cannot prove the UI looks correct or is comfortable to use on the Samsung phone.

### Remediation started

The UI remediation branch introduces `lib/core/widgets/app_widgets.dart` with:
- reusable module page headers and section headings;
- compact metric cards and semantic status chips;
- explicit loading and recoverable error states;
- empty states with a primary action.

The shared pattern has been applied to Study, Habits, Fitness, Reading Library, Projects (overview, board, time, notes and task detail), Goals (overview and milestone detail), Journal, Analytics, Reminders, and Backup/Restore. The screen work preserves existing database/repository operations and existing edit, complete, delete, timer and navigation actions. Responsive component widget tests were added for 360 px width and larger text.

## Remaining weaknesses and next work

| Priority | Gap | Required improvement | Acceptance evidence |
|---|---|---|---|
| P0 | Physical UI appearance remains unverified | Install a fresh build and inspect Home plus every module on the actual phone | Screenshots / walkthrough at normal and enlarged text |
| P0 | Deeper Projects flows need runtime verification | UI refreshed for board, time tab, notes and task detail; verify end-to-end on phone | Create/edit/status/time/subtask workflows pass on device |
| P0 | Goal milestone detail needs runtime verification | Milestone checklist, completion and progress layout refreshed | Goal and milestone lifecycle persists on device |
| P1 | Journal entry editor needs visual review | Review field grouping, rating controls, save feedback and delete confirmation | Create/edit/delete and rating reset pass |
| P1 | Analytics still needs narrow-screen visual review | Shared header/state and more generous metric card sizing added; verify chart labels, date controls and CSV action | Totals reconcile and no horizontal overflow |
| P1 | Reminders and backup device tests remain | Shared layouts now distinguish permission state and explain unencrypted backup risk | Scheduling and backup/restore device tests pass |
| P1 | Accessibility not yet device-verified | Check 1.3–1.5 text scale, contrast, semantics, touch targets and dark mode | No clipped controls or inaccessible actions |
| P1 | Visual regression coverage is limited | Expand widget tests for empty/error/data states and critical actions; add goldens only where deterministic | Automated tests plus deliberate golden review |
| P0 | Production acceptance is incomplete | Verify backup round trip, notification delivery/reboot and signed release | Signed APK/AAB and completed acceptance matrix |

## Definition of done

A module is complete only when:
- the data workflow works and records persist after app restart;
- loading, error, populated and empty states are handled;
- the main action is discoverable and contextual actions are reachable;
- layout works at 360–400 px and enlarged text;
- light and dark themes retain readable contrast;
- Flutter analysis and relevant automated tests pass;
- the new APK is tested on the physical phone.

The application is production-ready only after the full Android device acceptance matrix, verified backup/restore round trip and signed release checklist in `docs/phase-12-qa-release.md` pass.
