# Changelog

## Next release

- Added DESIGN.md, which describes the design system (principles, colors, typography, spacing, motion, icons, the signature look, every reusable widget, screen patterns, accessibility rules and a checklist for new widgets), and pointed AGENTS.md, ARCHITECTURE.md, the PRD and the Widgetbook README to it.
- Moved the design system into `zen_ui`, a local package in `packages/zen_ui` with design tokens, a theme that also styles the app bars, snack bars, menus and time picker, `Zen*` components on which every screen is now built, golden tests, an agent skill and a Proposed review folder in Widgetbook, and gave the play buttons on Home and in the session, the back buttons and the avatar picker screen-reader labels.
- Added disabled, pressed, keyboard-focus and error states to the zen_ui controls, made the chips easier to tap and the name hint easier to read, fixed the time picker in Widgetbook, and made agents propose a new component in Widgetbook and wait for approval before building it.
- Made keyboard focus visible on a selected chip or a switched-on toggle by always drawing the focus border in lavender.

## 0.5.0+7

- Gave the home screen an app bar for the menu, stand-up alert and water intake icons, so the content no longer slides under them, and added the missing gap between the avatar and the controls in landscape.
- Added a water alert, opened from the bell icon on the Water intake screen, that reminds you to drink water with a water-drop sound during the hours you choose and stops once today's goal is reached; it shares its code with the stand-up alert.
- Added a small red dot to the stand-up alert and water intake icons on Home while the stand-up or water alert is on.

## 0.4.0+6

- Fixed the selected badge on the Pick an avatar screen not moving to a newly tapped avatar.
- Refactored the Home and meditation session code to follow the architecture conventions.
- Added a stand-up alert that sends a notification to stand up at a chosen interval during a chosen time window.

## 0.3.0+5

- Added a water intake tracker, opened from the drop icon on the home screen, that shows today's progress toward the daily goal set in User settings and resets automatically every day.
- Migrated to material_ui