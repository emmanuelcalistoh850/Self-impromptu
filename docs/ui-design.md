# UI design system — Self Impromptu

## Brand
- Product: Self Impromptu
- Studio: WilK Tech
- Primary navy: #102A56
- Accent red: #D62839
- Light canvas: #F4F6FA
- Surface: white
- Use navy for primary navigation and actions; reserve red for emphasis, alerts and progress accents.

## Design principles
- Mobile-first layouts for narrow Android screens.
- Clear hierarchy: page title, section title, supporting text, then actions/data.
- 16 px page gutters, consistent 10–12 px component gaps, rounded 18 px cards.
- Avoid dense rows, unnecessary decoration, excessive shadows and full-width action bars.
- Every empty state explains the next useful action.
- Loading and error states must not resemble empty data.
- Preserve accessible contrast, scalable text and minimum touch targets.

## Navigation
- Persistent bottom navigation: Home, Study, Projects, Habits, More.
- Keep tab state while switching sections; lazily initialise secondary tabs.
- More is a clear directory for Fitness & recovery, Reading library, Goals, Journal, Analytics, Reminders, and Backup & restore.
- Secondary module routes must have a visible page title and back navigation.

## Home dashboard
- Branded navy welcome panel with current date and a direct study action.
- Four compact status metrics: planned study sessions, active projects, active habits and active goals.
- Quick access to Study, Projects, Fitness, Library, Habits and Analytics.
- Direct access to backup and restore.
- Pull to refresh; show a retry state when local data cannot load.

## Shared components
- Material 3 with a consistent light/dark palette.
- White/surface cards with subtle borders, no heavy shadows and consistent vertical spacing.
- Rounded buttons and input fields.
- Consistent icon sizing and restrained use of color.
- Avoid module-specific hard-coded typography where shared theme styles are appropriate.

## Quality checks
- Review at 360–400 px screen width and larger text scale.
- Verify bottom navigation does not obscure content.
- Test every route, back action, quick action, empty state, loading state and error state.
- Confirm the visual hierarchy and navy/red identity on Home and all module screens.
- UI acceptance is not complete until inspected on a physical Android device.

## Shared workspace components

Screen-level consistency is implemented in `lib/core/widgets/app_widgets.dart`:
- `AppPageHeader`: module identity, short purpose statement and icon.
- `AppSectionHeader`: consistent section titles and optional actions.
- `AppMetricCard`: compact summary metric with semantic icon and accent.
- `AppStatusChip`: compact status indicator with semantic colours.
- `AppEmptyState`: explains what is missing and offers the next useful action.
- `AppLoadingState` and `AppErrorState`: keep loading, failure and empty data visually distinct.

Use the shared components rather than re-creating module-specific headers, metric tiles, empty states or retry buttons. A module must not use a blank message where a useful action is available.

## Workspace page pattern

1. Shared page header with the module purpose.
2. One or two compact metrics that answer the most useful question for that module.
3. A clearly titled primary work area with its main action.
4. Readable content cards with a stable title, supporting metadata and contextual actions.
5. Purposeful empty, loading and retry states.
6. Preserve the existing data workflow and offline persistence. UI refactoring must not change repository or database semantics without a separate migration review.

## Responsive and accessibility rules

- Design around a 360 px logical width first; verify 400 px and larger screens.
- At text scaling of 1.3–1.5, titles and actions must wrap or scroll rather than overflow.
- Never put a long title, status chip and action menu in an unconstrained row.
- Keep primary touch targets close to or above 48 logical pixels.
- Use Wrap or flexible layout for status metadata that can grow.
- Ensure progress is accompanied by readable numeric context.
- Maintain semantic colour meaning in both light and dark themes; never communicate status by colour alone.

## Current UI delivery note

The shared-workspace pattern now applies to Study, Habits, Fitness, Reading Library, Projects (including board, time, notes and task detail), Goals (including milestone detail), Journal, Analytics, Reminders, and Backup/Restore. Edit dialogs and end-to-end device workflows still require a separate usability pass. Physical-device review remains mandatory; automated widget tests do not replace visual inspection on the target Android phone.
