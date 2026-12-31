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
