# Changelog

All notable changes to Meditate app, per release. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

Every change that users notice gets a short note under
**Next release**, in the same change as the code, under one of these headings:
Added, Changed, Deprecated, Removed, Fixed, Security. When a release is made,
the maintainer renames **Next release** to its version and date
(`## [1.0.0] - 2027-01-15`) and starts a new, empty **Next release** above it.

## Next release

- Fixed one unreadable or outdated setting resetting all your settings, including your name: now only that setting goes back to its default, and a message tells you once when the app starts.
- Added messages when storage fails: a short message when a change or a session can't be saved, and a note on Water intake, the alert screens and the History when the water, the alert settings or a week can't be read, instead of silently showing defaults.
- Fixed water going missing when the phone's clock or time zone changes: switching to another date now continues the water already saved for that day instead of overwriting it with 0.
- Added a water history: every day's intake is now kept, and the Meditation history became a History screen with a dropdown to switch between Meditation and Hydration, its title following the choice.
- Added a confirmation before leaving a meditation session with the back arrow, the back gesture or a tapped water reminder, so a session is never ended by accident; leaving from the completion view, or with Stop in the notification, still doesn't ask.
- Made meditation sessions keep running, on time, in the background and with the screen locked, with a media notification and lock-screen player (play/pause, stop and progress), headset buttons, and a pause when a phone call or unplugged headphones interrupt the sound, resuming by itself after a call.
- Made the meditation timer measure the real elapsed time instead of counting one-second delays, so it no longer drifts during long sessions and no longer counts twice after a quick pause and play.
- Added a gong that sounds once at the end of every meditation session, also with the "None" background sound, so the end can be heard with closed eyes; it fades out smoothly instead of stopping abruptly.

## 0.6.0+8

- Added DESIGN.md.
- Moved the design system into `zen_ui`, a local package in `packages/zen_ui` with design tokens, a theme that also styles the app bars, snack bars, menus and time picker.
- Made keyboard focus visible on a selected chip or a switched-on toggle by always drawing the focus border in lavender.
- Made tapping a water reminder open the Water intake screen, with Home below it, whether the app was closed or already open.
- Added a Meditation history screen, opened from the Home menu, that records every meditation session of at least a minute in a SQLite database and shows the minutes per day of a week in a bar chart (the new `ZenBarChart`), with a week total and arrows to earlier weeks.
- Added a completion view at the end of a meditation session, instead of the timer silently resetting to 00:00.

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