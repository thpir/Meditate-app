# Product Requirements Document: Meditate App

| | |
|---|---|
| **Product** | Meditate App |
| **Product version** | 0.6.0+8 |
| **Last updated** | 2026-12-11 |
| **Owner** | thpir |
| **Related documents** | [ARCHITECTURE.md](ARCHITECTURE.md) (code structure, conventions) · [DESIGN.md](DESIGN.md) (design system) · [README.md](README.md) (overview, screens) · [CHANGELOG.md](CHANGELOG.md) (release history) |

## 1. About this document

This PRD records what the Meditate App does today and why. It is the reference for the product's behaviour: if the app and this document disagree, one of them is wrong.

- **Readers:** the owner, and AI coding agents working on the codebase.
- **Scope:** current behaviour only. Requirements describe the app *as it behaves*, rough edges included. Gaps are listed separately under [Known limitations](#10-known-limitations).
- **IDs:** every item has a stable ID: `FR-<AREA>-<NN>` for functional requirements, `NFR-<CATEGORY>-<NN>` for non-functional requirements and `KL-<NN>` for known limitations. IDs are never renumbered or reused. A dropped requirement keeps its ID and is marked *Removed*.
- **Out of scope:** code structure (MVVM, layers, naming) is documented in [ARCHITECTURE.md](ARCHITECTURE.md), and the design system in [DESIGN.md](DESIGN.md).
- **Keeping it current:** whenever app behaviour changes, update the affected requirements, the known limitations and the header above (see `CLAUDE.md`).

## 2. Product overview

### Vision

> A calm, private home for healthy daily habits and mindfulness, starting with meditation, hydration and regular movement.

Meditation, water intake and standing up regularly are the app's first three habits and are equal pillars. The product is meant to grow into a broader healthy-habits app, and every habit it adds should follow the same calm, private and simple approach.

### Problem

Many meditation and habit apps ask for an account, push subscriptions and bury the basics under content libraries and notifications. Someone who just wants a few quiet minutes, a nudge to drink enough water or a reminder to stand up now and then has to wade through all of that.

### Solution today

A free Android app that does a few things well:

- Start an unguided meditation with a calming background sound in a single tap.
- See how many minutes you meditated on each day of the week, also in earlier weeks.
- Log water in one tap and watch progress toward a personal daily goal, and look back at how much you drank on each day of earlier weeks.
- Get a reminder, with a soft water-drop sound, to drink water during the hours you choose, until the daily goal is reached.
- Get a reminder to stand up at a chosen interval, only during the hours you choose.
- Add a personal touch with a display name and an avatar.
- Keep everything on the device: no account, no network, no tracking.

### Product principles

1. **Calm:** soft colours, rounded shapes and gentle animations. Nothing urgent or noisy.
2. **Simple:** every feature works in as few taps as possible, and nothing has to be set up before first use.
3. **Private:** all data stays on the device.
4. **Free:** every feature is available to everyone. Support comes only through optional donations.
5. **Offline:** the app never needs a connection.

## 3. Target users

| User group | What they need | How the app serves them today |
|---|---|---|
| Meditation beginners | An easy, non-intimidating way to start | Pick a duration and a sound, tap play. No courses or jargon. |
| Experienced meditators | A distraction-free timer for unguided practice | Minimal session screen, a looping sound or silence, vibration and a short completion view at the end |
| Wellness / habit seekers | Simple tools to build healthy daily routines | Meditation and daily water tracking side by side |
| Busy professionals | Short sessions that fit into a workday, and a reminder to get up from the desk | Sessions from 5 minutes, one-tap water logging, stand-up reminders during working hours |

## 4. Goals and non-goals

### Goals

- **G-1** Start an unguided meditation session with a single tap from Home, with the last-used duration and sound preselected.
- **G-2** Make logging water quick and satisfying, with clear progress toward a personal daily goal.
- **G-3** Feel personal and calm (name, avatar, soft visual style).
- **G-4** Work fully offline and privately, without an account.
- **G-5** Stay free for everyone.
- **G-6** Remind the user to stand up regularly during the hours they choose, turned on with a single tap.
- **G-7** Remind the user to drink water regularly during the hours they choose, turned on with a single tap, and stop reminding once the daily goal is reached.

### Non-goals

These are deliberate product decisions, not missing features:

- **NG-1 No accounts or cloud sync.** No sign-up, login, backend or sync between devices.
- **NG-2 No ads, analytics or tracking.** No advertising, analytics, crash reporting or other third-party tracking SDKs.
- **NG-3 No paid features.** No in-app purchases, subscriptions or paywalls. Donations (Buy Me a Coffee) stay optional and outside the app.

## 5. Platform and distribution

| | |
|---|---|
| **Supported platform** | Android |
| **Distribution** | APK on [GitHub Releases](https://github.com/thpir/Meditate-app/releases) |
| **Application ID** | `com.thpir.meditate_app` |
| **Minimum Android version** | Flutter's default `minSdkVersion` |
| **Orientation** | Portrait and landscape |
| **Language** | English |
| **Theme** | Light only |
| **Licence** | MIT |

The repository also contains an iOS project, but iOS isn't supported or distributed (see KL-15).

## 6. Screens and navigation

```
Loading ──▶ Home ──┬─▶ Meditation session    (play button)
                   ├─▶ Stand-up alert        (standing-person icon, top right)
                   ├─▶ Water intake          (drop icon, top right) ──▶ Water alert (bell icon, top right)
                   └─▶ Menu (top left) ──┬─▶ History (meditation or hydration)
                                         ├─▶ User settings
                                         └─▶ Pick an avatar
```

Every screen except Home has a back arrow in the top-left corner that returns to the screen it was opened from: Water alert returns to Water intake, every other screen to Home. The system back gesture does the same.

## 7. Functional requirements

### 7.1 App start (FR-APP)

*Source: `lib/main.dart`, `lib/data/repositories/user_preferences.dart`*

**FR-APP-01 · Loading screen**
While the stored preferences load, the app shows a loading screen.
- The loading screen shows a spinner on the lavender background.
- Once the preferences have loaded (or failed to load, see NFR-REL-01), Home replaces the loading screen.

**FR-APP-02 · First-launch defaults**
On first launch (nothing stored yet) the app uses these values:

| Setting | Default |
|---|---|
| Display name | empty |
| Avatar | Sofie (the first avatar) |
| Meditation duration | 5 minutes |
| Background sound | None |
| Daily water goal | 2.00 L |
| Selected water volume | 200 ml |
| Today's water intake | 0 ml |
| Stand-up alert | Off |
| Stand-up interval | 15 minutes |
| Stand-up active window | 08:00 to 17:00 |
| Water alert | Off |
| Water alert interval | 1 hour |
| Water alert active window | 08:00 to 20:00 |

- No onboarding or setup step is shown: Home opens directly.

**FR-APP-03 · Choices persist**
Every user choice is stored on the device right away and restored on the next launch.
- After changing any setting from sections 7.2 to 7.7 and restarting the app, the changed value is shown.
- Recorded meditation sessions and the water intake of every day are kept as well (FR-HIS-01, FR-WAT-09).
- Exceptions: a session in progress can't be resumed, only its time is recorded (FR-SES-08), the water counter starts again at 0 every day (FR-WAT-08), and whether the stand-up and water alerts are on is kept by Android's task scheduler rather than by the app (FR-STA-07, FR-WAL-09).

**FR-APP-04 · Settings that couldn't be loaded**
When a stored user preference (name, avatar, duration, sound or water goal) can't be read, or matches no option, only that preference uses its default (FR-APP-02), and the user is told once.
- After loading, a snack bar reads "Some of your settings couldn't be loaded, so their defaults are used." It appears once per launch, also when a notification opened Water intake on top of Home.
- The other preferences keep their stored values.
- On first launch (nothing stored yet) no message appears.

**FR-APP-05 · Changes that couldn't be saved**
When a change the user makes can't be stored on the device, the change still applies while the app runs, and a snack bar tells the user.
- This covers every setting saved right away: the name, avatar, duration, sound and water goal (FR-HOME-02, FR-HOME-03, FR-PRO-02 to FR-PRO-04), the selected water volume and every + or − (FR-WAT-04 to FR-WAT-06), and the interval and active window of both alerts (FR-STA-04, FR-STA-05, FR-WAL-04, FR-WAL-05). The snack bar reads "Your change couldn't be saved, so it will be lost when the app closes."
- When a meditation session can't be recorded (FR-HIS-01), the snack bar reads "This session couldn't be saved in your history." It also appears when the session screen has already closed.
- At most one of these messages shows at a time: while one is on screen, further failures (such as every keystroke in the name field) add no new message. After it has gone, the next failure shows it again.
- Saves the app makes by itself, such as switching the water intake to a new day (FR-WAT-08), show no message.

### 7.2 Home (FR-HOME)

*Source: `lib/ui/home/`*

**FR-HOME-01 · Greeting**
- Home shows the selected avatar in a large ringed circle, with the text "Welcome {name}" below it.
- A changed name or avatar shows on Home as soon as the user returns to it.
- With an empty name, the text reads "Welcome " (see KL-10).

**FR-HOME-02 · Duration picker**
- A dropdown with a timer icon offers 12 durations, from 5 to 60 minutes in 5-minute steps, labelled "5 minutes" to "60 minutes".
- The dropdown shows the current selection. Picking an option saves it right away.

**FR-HOME-03 · Sound picker**
- A dropdown with a music-note icon offers "None" plus 13 background sounds: Ambient, Bell, Birds, Campfire, Kerri Catalpa, Meditation Bowls, Metronome, Ocean, Pad Sound, Pure, River, Tibetan Bells and Uplifting.
- Picking an option saves it right away.
- Choosing a sound doesn't play a preview.

**FR-HOME-04 · Start a session**
- A round play button opens the Meditation session screen with the selected duration and sound.
- In portrait, the avatar animates from Home into the session screen (hero transition).

**FR-HOME-05 · Menu**
- A menu icon (top left) opens a popup with "History", "User settings" and "Pick an avatar". Each item opens its screen.
- The menu icon and the shortcut icons (FR-HOME-06, FR-HOME-07) sit in an app bar without a title, above the content, so the avatar, pickers and play button never slide under them.

**FR-HOME-06 · Water intake shortcut**
- A drop icon (top right, tooltip "Water intake") opens the Water intake screen.
- While the water alert is on (FR-WAL), the icon shows the alert badge (FR-HOME-08) and its tooltip reads "Water intake (water alert on)".

**FR-HOME-07 · Stand-up alert shortcut**
- A standing-person icon (top right, just left of the drop icon, tooltip "Stand-up alert") opens the Stand-up alert screen.
- While the stand-up alert is on (FR-STA), the icon shows the alert badge (FR-HOME-08) and its tooltip reads "Stand-up alert (on)".

**FR-HOME-08 · Alert badge**
- The alert badge is a small red dot inside the top-right corner of a shortcut icon. It is small enough not to cover the icon.
- It appears and disappears as soon as the user turns the alert on or off and returns to Home, and it is shown right away when Home opens with an alert that is already on.
- An alert that is off shows no badge, so with both alerts off the icons look as they always did.

### 7.3 Meditation session (FR-SES)

*Source: `lib/ui/meditation_session/`, `lib/data/repositories/meditation_session_repository.dart`, `lib/data/services/audio_service.dart`, `lib/data/services/media_session_service.dart`, `lib/data/services/audio_focus_service.dart`*

**FR-SES-01 · Automatic start**
- When the session screen opens, the timer starts and the selected sound (if any) starts playing, with no extra tap.

**FR-SES-02 · Timer display**
- A circular control shows a play/pause icon, the elapsed time as `mm:ss` (large) and the total duration as `mm:ss` (small, e.g. `15:00`).
- The elapsed time counts **up** from `00:00`, one step per second while the session runs.
- The elapsed time is measured, not counted, so it doesn't drift: when the app is busy and an update comes late, the display catches up to the real time that went by. Time in pause isn't counted, and the part of a second that went by before a pause is kept. Changing the device's clock doesn't affect it.
- It keeps being measured, on time, while the app is in the background or the screen is locked (FR-SES-11).
- The session ends when the measured time reaches the total duration, also when that moment was missed because the app was busy (FR-SES-07).
- The avatar is shown above the control in portrait and to its left in landscape.

**FR-SES-03 · Progress ring**
- A ring inside the control fills clockwise in proportion to elapsed time over total duration, and is full at the end.

**FR-SES-04 · Pause and resume**
- Tapping the icon while running pauses the timer and the sound, and the icon changes to play.
- Tapping it while paused resumes both from where they stopped, and the icon changes to pause.

**FR-SES-05 · Background sound**
- The selected sound loops without a break until the session ends or the user leaves, also while the app is in the background or the screen is locked (FR-SES-11).
- While a sound plays, the app holds the audio focus, so other apps' audio stops, and a phone call or unplugged headphones pause the session (FR-SES-13).
- With "None", the session is silent and leaves the audio focus alone: music that another app plays keeps playing.
- If the sound can't be loaded or played, the session carries on silently (NFR-REL-02).

**FR-SES-06 · Screen stays on**
- The screen doesn't turn off while the session screen is open, whether the session is running or paused.
- Leaving the session screen restores the normal screen timeout.

**FR-SES-07 · End of session**
When the elapsed time reaches the total duration:
- The timer and the sound stop.
- The circular control gives way to the completion view (FR-SES-09), and a burst of confetti falls over the screen (FR-SES-10).
- A gong (about 1.5 seconds, bundled with the app) sounds once and fades out smoothly to silence, also when the background sound is "None". It plays at the media volume. Starting again and reaching the end once more sounds it again. Leaving the session screen while it sounds stops it.
- At the same moment, if the device has a vibrator, it vibrates with the pattern 400 ms on, 200 ms off, 400 ms on, 200 ms off, 800 ms on.
- This also happens on time while the app is in the background or the screen is locked (FR-SES-11). The gong doesn't take the audio focus, so with "None" it sounds over the user's own music.
- Right after the gong starts, the session's notification goes away (FR-SES-12).
- The user stays on the session screen.
- The completed session is recorded in the meditation history with its full duration (FR-HIS-01).

**FR-SES-08 · Leaving a session**
- The back arrow (top left) or the system back gesture first asks for confirmation (FR-SES-14), until the session has run to its end. "Leave" returns to Home; "Keep meditating" stays in the session.
- From the completion view (FR-SES-09), the back arrow and the back gesture return to Home without asking: the session was already recorded, so nothing is lost.
- Tapping a water reminder during a session asks the same question first (FR-WAL-06).
- Stop in the session's notification leaves without asking, and so does swiping the app away from the recent apps while the session is paused (FR-SES-12). Then the session stops right away, also while the app is in the background, and the screen returns to Home. A confirmation dialog that is open closes with it.
- Leaving stops the timer and the sound immediately, and the session can't be resumed: a new session starts from `00:00`.
- The time that went by, without the time it was paused, is recorded in the meditation history when it is at least 1 minute (FR-HIS-01).

**FR-SES-09 · Completion view**
- At the end of a session (FR-SES-07), the circular control cross-fades in half a second into a completion view. In portrait it sits under the avatar, in landscape to the right of it. The avatar stays where it is.
- The view reads "Well done, {name}" (or "Well done" with an empty name) and "You meditated for {N} minutes", the session's duration, e.g. "You meditated for 15 minutes".
- A round button with a replay icon starts a new run with the same duration and sound: the timer starts again at `00:00`, the sound plays, and the circular control comes back.
- The back arrow returns to Home without asking (FR-SES-08). The session was already recorded at its end, so leaving from the completion view records nothing more.
- With large text, the view's content shrinks to fit the space it has.

**FR-SES-10 · Confetti**
- When the completion view appears, one burst of colourful, oval confetti starts at the top of the screen and drifts down over it for a few seconds. It doesn't repeat, and it doesn't block taps.
- Starting again and reaching the end once more gives a new burst.
- With the system setting to remove animations, there is no confetti, and the completion view appears without the cross-fade.

**FR-SES-11 · Background and locked screen**
- While the session screen is open, the session keeps running when the user switches to another app, goes to the home screen or locks the screen. The timer keeps measuring, the sound keeps playing, and the end of the session (gong, vibration, completion view) comes on time, also with "None".
- The app runs a media playback service for this while the session screen is open, and keeps the device's processor awake while the session runs or is paused, so it can't fall asleep and stop the timer (NFR-PWR-04).
- Coming back to the app shows the session as it is now: still running, paused, or in the completion view.
- Swiping the app away from the recent apps doesn't stop a running session: it keeps going, with its notification. A paused session ends (FR-SES-08).

**FR-SES-12 · Session notification and media controls**
- While the session screen is open, a notification shows the session: the title "Meditation", the duration and the sound, e.g. "15 minutes · Rain" ("15 minutes" with "None"), and a progress bar of the elapsed time over the duration.
- It has two buttons: Play or Pause, which pauses and resumes the session as the play/pause button does (FR-SES-04), and Stop, which leaves the session (FR-SES-08). After the end, Play starts the session again, as the replay button does (FR-SES-09).
- Android also shows it as a media player on the lock screen and in Quick Settings, with the same buttons. The play/pause button of a headset or a Bluetooth device pauses and resumes the session.
- Tapping the notification opens the app on the session screen.
- The notification goes away at the end of the session (FR-SES-07) and when the user leaves the session screen. Swiping it away doesn't affect the session.
- It's a media notification, so Android shows it also when the user refused notifications for the reminders (FR-STA-03). It's on its own channel, "Meditation session", and uses the launcher icon as its small icon (KL-23).

**FR-SES-13 · Interruptions**
These apply only when a sound plays. With "None", the session runs on through calls and other apps' audio.
- When a phone call or another app takes the audio, the session pauses: the timer and the sound together, and the play/pause button shows play.
- When the audio comes back after a temporary interruption, such as the end of a phone call, the session resumes by itself, but only if the interruption paused it. When another app keeps the audio (for example when the user starts music in another app), the session stays paused.
- When the user presses play or pause during an interruption, in the app or in the notification, the session no longer resumes by itself.
- When the audio output goes away (headphones unplugged, Bluetooth device disconnected), the session pauses and stays paused, so the sound never suddenly plays from the phone's speaker.
- When another app only speaks briefly over the sound, such as a navigation prompt, the session keeps running and Android lowers its volume.

**FR-SES-14 · Confirm leaving**
- Before a session is left with the back arrow, the back gesture or a tapped water reminder (FR-SES-08, FR-WAL-06), a dialog asks "Leave this session?".
- Its message says that the session stops and can't be continued, and what is kept: "The 7 minutes so far are saved in your history." (whole minutes, "The 1 minute so far is saved" for one), or "It's too short to be saved in your history." under 1 minute (FR-HIS-01).
- "Leave" leaves the session. "Keep meditating", tapping beside the dialog or going back closes the dialog, and the user stays in the session.
- The session keeps running, or stays paused, while the dialog is open. When it reaches its end meanwhile, the completion view appears behind the dialog, and "Leave" still returns to Home.
- The dialog has the white surface and round corners of the menus and the time picker, its title and message in ink, and two text buttons: "Keep meditating" and "Leave".

### 7.4 Water intake (FR-WAT)

*Source: `lib/ui/water_intake/`, `lib/ui/core/ui/water_intake_view.dart`, `lib/ui/core/ui/water_painter.dart`, `lib/data/repositories/water_intake_repository.dart`*

**FR-WAT-01 · Screen**
- Opened from the drop icon on Home (FR-HOME-06), or by tapping a water reminder (FR-WAL-06). The screen is titled "Water intake" and has a back arrow, which always returns to Home.
- A spinner is shown while today's intake and the daily goal load.

**FR-WAT-02 · Progress visual**
- A ringed circle shows animated water. Its level is today's intake divided by the daily goal.
- A percentage label inside the circle shows the progress rounded down, so it only reads 100% once the goal has actually been reached.
- Above 100%, the circle stays full and the label keeps counting (e.g. 120%).
- At 0%, the drop icon inside the circle pulses gently.
- When the screen opens, the water rises from empty to the current level. Every later change animates from the old level to the new one.
- When the system setting to remove animations is on, the level is shown without animation (NFR-A11Y-02).

**FR-WAT-03 · Amount label**
- Below the circle, a label shows today's intake and the goal in litres with two decimals, e.g. `1.20 L / 2.00 L`.

**FR-WAT-04 · Volume presets**
- Five chips offer 50 ml, 100 ml, 200 ml, 300 ml and 500 ml. Exactly one is selected (shown dark). The default is 200 ml.
- Tapping a chip selects it. The selection is stored and restored on the next launch.

**FR-WAT-05 · Add water**
- Tapping **+** adds the selected volume to today's intake and stores the new total right away.
- There is no upper limit.

**FR-WAT-06 · Remove water**
- Tapping **−** subtracts the selected volume and stores the new total right away.
- The intake never goes below 0 ml (e.g. 150 ml − 200 ml = 0 ml).

**FR-WAT-07 · Goal follows settings**
- The goal is the daily water goal from User settings (FR-PRO-03). Changing it updates the label and the visual.

**FR-WAT-08 · Daily reset**
- Today's intake belongs to the device's local calendar date.
- When the stored intake belongs to any other date, the intake becomes the total already saved for the current date (FR-WAT-09), or 0 ml when that date has none. On an ordinary new day this starts at 0 ml; when the clock or time zone moves to a day that already has water (for example back to yesterday), that day's total continues. The app checks this at app start, when the Water intake screen opens, when the app returns to the foreground while that screen is open, and before every + or −.
- A + or − tapped while the switch to the current date is still loading is applied after it, to the current date's total.
- The selected volume is kept across days.

**FR-WAT-09 · Daily history**
- Every change to the intake (+, −, and the daily reset) is also saved as that day's total, so earlier days are kept after the reset and shown in the History (FR-HIS-07).
- Switching to another date never overwrites a saved day, so moving the clock or time zone back and forth loses no water.
- At app start, the stored intake is saved as its day's total before a reset replaces it, so the last day logged before this history existed is kept as well.
- Days are kept on the device (section 8) until the app's data is cleared or the app is uninstalled.

**FR-WAT-10 · Water alert shortcut**
- A bell icon (top right of the app bar, tooltip "Water alert") opens the Water alert screen (FR-WAL-01).
- The icon looks the same whether the alert is on or off.

**FR-WAT-11 · Water that couldn't be loaded**
- When the water already logged today can't be read, the intake starts at 0 ml, and under the amount label a note reads "The water you logged earlier today couldn't be loaded."
- When only the stored intake can't be read, today's total is taken from the history (FR-WAT-09) instead, and no note appears.
- The note stays while the screen shows that intake, also after a + or −. It goes once a later switch to a new day (FR-WAT-08) reads that day's total.

### 7.5 Profile and settings (FR-PRO)

*Source: `lib/ui/user_settings/`, `lib/ui/pick_avatar/`*

**FR-PRO-01 · User settings screen**
- Opened from the Home menu ("User settings"). The screen is titled "User settings" and has a back arrow.

**FR-PRO-02 · Display name**
- A text field (hint "Enter your name") is prefilled with the current name.
- Every keystroke is saved right away. There is no save button.
- There is no validation: any text is accepted, including an empty name, and there is no length limit.

**FR-PRO-03 · Daily water goal**
- A dropdown with a drop icon offers 13 goals, from "1.00 L per day" to "4.00 L per day" in 0.25 L steps. The default is 2.00 L.
- Picking a goal saves it right away.

**FR-PRO-04 · Pick an avatar**
- Opened from the Home menu ("Pick an avatar"). The screen is titled "Pick an avatar" and has a back arrow.
- It shows all 12 illustrated avatars as circles in a scrollable grid. The selected avatar has a badge. (The avatars have internal names: Sofie, Luna, Maya, Zara, Leo, Kai, Ava, Ezra, Jax, Nova, Milo and Sage. These names aren't shown in the UI, but a screen reader reads them, see NFR-A11Y-05.)
- Tapping an avatar selects it and saves it right away. The badge moves to the tapped avatar immediately. The user stays on the screen.
- The selected avatar is shown on Home and in the session screen.

### 7.6 Stand-up alert (FR-STA)

*Source: `lib/ui/stand_up_alert/`, `lib/data/repositories/stand_up_alert_repository.dart`, `lib/background_task_handler.dart`, `lib/data/services/notification_service.dart`, `lib/data/services/background_task_service.dart`*

**FR-STA-01 · Screen**
- Opened from the standing-person icon on Home (FR-HOME-07). The screen is titled "Stand-up alert" and has a back arrow.
- A spinner is shown while the settings load.

**FR-STA-02 · On/off toggle**
- A large ringed circle shows a standing-person icon and "Off" or "On". When off, its inside has the light gradient; when on, it's navy with light content.
- Below it, a hint reads "Tap to turn stand-up alerts on" or "Tap to turn stand-up alerts off".
- Tapping the circle turns the alert on or off. Taps while a permission dialog is open are ignored.

**FR-STA-03 · Notification permission**
- Turning the alert on first asks for permission to show notifications. On Android 13 and later the system dialog appears (unless the user already answered it); on older versions the app only checks whether its notifications are turned on.
- If notifications aren't allowed, the alert stays off and the screen shows "Notifications are blocked. Allow them for this app in your phone's settings." until the alert is turned on.

**FR-STA-04 · Active window**
- Under "Active between", two fields show the window's start ("From", default 08:00) and end ("Until", default 17:00) as `HH:mm`, always in 24-hour format (the time picker follows the phone's 12- or 24-hour setting).
- Tapping a field opens the system time picker. The new time is saved right away.
- The start must be before the end. A time that would break this is rejected with the message "The start time must be before the end time.", and both times stay as they were. A window therefore can't span midnight.
- Changing the window doesn't reschedule anything: it applies from the next check (FR-STA-06).

**FR-STA-05 · Interval**
- Under "Remind me every", five chips offer 15 min, 20 min, 30 min, 45 min and 1 hour. Exactly one is selected (shown dark). The default is 15 min.
- Tapping a chip selects it and saves it right away.
- While the alert is on, a new interval restarts the schedule: the next check comes one new interval later.

**FR-STA-06 · Reminder**
- While the alert is on, Android runs a check about once per interval, starting one interval after the alert was turned on. Android decides the exact moment (KL-16).
- If the device's local time is inside the active window (from the start, included, up to the end, excluded), the check shows a notification titled "Time to stand up!" with the text "You have been sitting for a while. Stand up and move around." Outside the window it shows nothing.
- The notification uses the "Stand-up alerts" channel at high importance, so it can appear as a pop-up. A new reminder replaces the previous one. Tapping it opens the app.

**FR-STA-07 · Keeps running**
- The alert keeps running while the app is closed and after the device restarts, until the user turns it off.
- Whether the alert is on isn't stored by the app: the screen shows "On" when Android still has the check scheduled.
- No check runs while the battery is low (NFR-PWR-02).

**FR-STA-08 · Settings that couldn't be loaded**
- When the stored interval and window can't be read, the screen shows the defaults (FR-APP-02), and under the interval chips a note reads "Your saved times and interval couldn't be loaded, so check them."
- The settings are read once per launch, so the note stays until the app restarts, also after the user changes them.
- A stored value that is invalid (not a listed interval, not a valid time, or a start that isn't before the end) still falls back to its default without a note (section 8).

### 7.7 Water alert (FR-WAL)

*Source: `lib/ui/water_alert/`, `lib/ui/periodic_alert/`, `lib/data/repositories/water_alert_repository.dart`, `lib/data/repositories/periodic_alert_repository.dart`, `lib/data/services/notification_service.dart`, `lib/background_task_handler.dart`, `lib/main.dart` (tapping a reminder), `android/app/src/main/res/raw/water_drop.mp3`*

The water alert works like the stand-up alert (FR-STA), with its own settings, its own sound, and a check on today's water goal. The two alerts are independent: either can be on without the other.

**FR-WAL-01 · Screen**
- Opened from the bell icon on the Water intake screen (FR-WAT-10). The screen is titled "Water alert" and has a back arrow that returns to Water intake.
- A spinner is shown while the settings load.

**FR-WAL-02 · On/off toggle**
- A large ringed circle shows a glass icon and "Off" or "On". When off, its inside has the light gradient; when on, it's navy with light content.
- Below it, a hint reads "Tap to turn water alerts on" or "Tap to turn water alerts off".
- Tapping the circle turns the alert on or off. Taps while a permission dialog is open are ignored.

**FR-WAL-03 · Notification permission**
- As FR-STA-03: turning the alert on first asks for permission to show notifications. If notifications aren't allowed, the alert stays off and the screen shows "Notifications are blocked. Allow them for this app in your phone's settings." until the alert is turned on.

**FR-WAL-04 · Active window**
- As FR-STA-04, with its own window: "From" (default 08:00) and "Until" (default 20:00), shown as `HH:mm` in 24-hour format, picked with the system time picker and saved right away.
- The start must be before the end; a time that would break this is rejected with the message "The start time must be before the end time.", and both times stay as they were.
- Changing the window doesn't reschedule anything: it applies from the next check (FR-WAL-06).

**FR-WAL-05 · Interval**
- Under "Remind me every", five chips offer 30 min, 45 min, 1 hour, 1.5 hours and 2 hours. Exactly one is selected (shown dark). The default is 1 hour.
- Tapping a chip selects it and saves it right away.
- While the alert is on, a new interval restarts the schedule: the next check comes one new interval later.

**FR-WAL-06 · Reminder**
- While the alert is on, Android runs a check about once per interval, starting one interval after the alert was turned on. Android decides the exact moment (KL-16).
- If the device's local time is inside the active window (from the start, included, up to the end, excluded) and today's goal hasn't been reached (FR-WAL-07), the check shows a notification titled "Time for some water!" with the text "Have a glass of water to stay hydrated." Otherwise it shows nothing.
- The notification uses the "Water alerts" channel at high importance, so it can appear as a pop-up. A new reminder replaces the previous water reminder, and doesn't replace a stand-up reminder.
- Tapping the reminder opens the Water intake screen (FR-WAT-01), with Home below it. When the app was closed, it starts on Water intake. When the app is already open, in the foreground or in the background, every screen above Home is closed first.
- During a meditation session that hasn't ended, the app opens on the session and first asks to leave it (FR-SES-14). "Leave" ends the session (FR-SES-08) and opens Water intake with Home below it; "Keep meditating" stays in the session, which keeps running, and Water intake doesn't open. After the end of a session, Water intake opens without asking.

**FR-WAL-07 · Water-drop sound**
- The notification plays a short water-drop sound instead of the phone's default notification sound. The sound is bundled with the app (NFR-OFF-01).
- The phone's sound and Do Not Disturb settings apply: on silent or vibrate, no sound plays. The user can change or mute the sound for the "Water alerts" channel in the phone's notification settings.

**FR-WAL-08 · Stops once the goal is reached**
- Each check reads today's intake and the daily goal (FR-PRO-03). When the intake stored for today's local date is at least the goal, the check shows nothing.
- An intake stored for another day counts as 0 ml (as after the daily reset, FR-WAT-08), so reminders start again the next day without opening the app. The check only reads the stored intake, not the history: after the clock is set back to a day whose goal was already reached, reminders can show until Water intake is opened (KL-08).
- If the intake or goal can't be read, the check shows the reminder anyway.

**FR-WAL-09 · Keeps running**
- As FR-STA-07: the alert keeps running while the app is closed and after the device restarts, until the user turns it off. Whether it is on isn't stored by the app: the screen shows "On" when Android still has the check scheduled. No check runs while the battery is low (NFR-PWR-03).

**FR-WAL-10 · Settings that couldn't be loaded**
- As FR-STA-08: when the stored interval and window can't be read, the screen shows the defaults with the note "Your saved times and interval couldn't be loaded, so check them." until the app restarts.

### 7.8 History (FR-HIS)

*Source: `lib/ui/history/`, `lib/domain/models/history_category.dart`, `lib/data/repositories/meditation_history_repository.dart`, `lib/data/repositories/water_intake_repository.dart` (the water days), `lib/data/services/database_service.dart`, `lib/ui/meditation_session/view_model/meditation_session_view_model.dart` (recording)*

The History screen shows one habit at a time, meditation or hydration (FR-HIS-07). Unless a requirement names one habit, it applies to both: the "amount" of a day is its minutes for meditation and its ml for hydration.

**FR-HIS-01 · Recording sessions**
- A run of a session starts when its timer starts at `00:00` and ends when the session ends (FR-SES-07) or the user leaves the session screen (FR-SES-08, after confirming, also from a tapped water reminder, FR-WAL-06). Pausing and resuming stays within the same run. After the end, the replay button in the completion view (FR-SES-09) starts a new run, which is recorded on its own.
- When a run ends, the app records when it started (local date and time), how long it ran without the time it was paused, and the duration the user chose. A completed run is recorded with its full duration.
- A run shorter than 1 minute isn't recorded, so opening and closing a session by accident adds nothing.
- A run that can't be recorded is left out of the history, and a snack bar tells the user (FR-APP-05).
- Recorded sessions are kept on the device (section 8) until the app's data is cleared or the app is uninstalled.

**FR-HIS-02 · Screen**
- Opened from "History" in the Home menu (FR-HOME-05). The screen is titled after the chosen habit, "Meditation history" or "Hydration history", and has a back arrow that returns to Home.
- It opens on meditation and on the current week each time. A spinner is shown while the week loads.

**FR-HIS-03 · Weekly chart**
- A bar chart shows one bar per day, Monday to Sunday, labelled "Mon" to "Sun". The vertical axis shows the unit, minutes ("min") or millilitres ("ml"), in round steps (such as 5, 10, 15, 20, or 500, 1000, 1500), with at most five gridlines.
- Meditation: a day's minutes are the recorded time of the sessions that started on that local date, rounded to whole minutes. A session counts on the day it started, also when it runs past midnight.
- Hydration: a day's ml are the water intake saved for that local date (FR-WAT-09). The day of the current intake always shows the intake of the Water intake screen.
- The amount is written above each bar, in the axis' unit ("15", "1250"). A day without an amount shows no bar and no number. A short day next to a long one still shows a small rounded top.
- The bars rise from the bottom when the week appears or changes; with the system setting to remove animations, they appear at once.

**FR-HIS-04 · Today**
- In the current week, today's bar is navy instead of light, once today has an amount. Without one, nothing marks today.

**FR-HIS-05 · Week switcher**
- Above the chart, the week is shown as e.g. "30 Nov – 6 Dec". For a week that isn't in the current year, the year is added: "1 Dec – 7 Dec 2025", or "29 Dec 2025 – 4 Jan 2026" for a week across New Year.
- The ‹ button (tooltip "Previous week") shows the week before. It is disabled and dimmed at the week of the chosen habit's first recorded day (the first session, or the first day with water), and when nothing is recorded for it yet.
- The › button (tooltip "Next week") shows the week after. It is disabled and dimmed at the current week.

**FR-HIS-06 · Week total**
- Under the chart, the week's total reads e.g. "47 minutes in total", "1 minute in total" or "0 minutes in total" for meditation, and in litres with two decimals, e.g. "8.40 L in total", for hydration. It is the sum of the day values, so it always matches the bars.

**FR-HIS-07 · Habit choice**
- A dropdown above the week switcher offers "Meditation" and "Hydration". Choosing one changes the title right away, and the chart, axis and total once the week has loaded.
- The week shown stays the same when switching, also when it is before the other habit's first recorded day.
- The choice isn't stored: the screen opens on meditation each time.

**FR-HIS-08 · A week that couldn't be loaded**
- When the chosen habit's days of the week shown can't be read, every day shows 0 and the total reads 0 (FR-HIS-06), and under the total a note reads "This week couldn't be loaded."
- The note belongs to the week and habit shown: it goes when another week or habit loads, or when the history changes and the week reloads.

## 8. Data and persistence

All data is stored on the device: the settings and today's values with `shared_preferences`, the meditation and water history in a SQLite database (`sqflite`). A choice is stored as its option's stable `id` or as its value in ml, never as its position in the list (see [ARCHITECTURE.md › Domain models](ARCHITECTURE.md#domain-models)).

| Key | Stores | Value when missing or unknown |
|---|---|---|
| `name` | Display name (text) | `""` |
| `avatar` | `Avatar` id | `0` → Sofie |
| `duration` | `MeditationDuration` id | `0` → 5 minutes |
| `sound` | `MeditationSound` id | `0` → None |
| `water_goal_ml` | Daily goal in ml | Any value that isn't a listed goal → 2000 ml |
| `water_volume_ml` | Selected volume in ml | Any value that isn't a listed volume → 200 ml |
| `water_intake_ml` | Today's total in ml | `0` |
| `water_intake_date` | Date of that total (`yyyy-MM-dd`) | `""` → treated as another day, so the intake becomes today's saved total (0 when none) |
| `stand_up_interval_minutes` | Stand-up interval in minutes | Any value that isn't a listed interval → 15 minutes |
| `stand_up_start_time` | Start of the stand-up window (`HH:mm`) | `""` or not a valid time → 08:00 |
| `stand_up_end_time` | End of the stand-up window (`HH:mm`) | `""` or not a valid time → 17:00 |
| `water_alert_interval_minutes` | Water alert interval in minutes | Any value that isn't a listed interval → 1 hour |
| `water_alert_start_time` | Start of the water alert window (`HH:mm`) | `""` or not a valid time → 08:00 |
| `water_alert_end_time` | End of the water alert window (`HH:mm`) | `""` or not a valid time → 20:00 |

The meditation history is the `meditation_sessions` table in the database `meditate.db`, one row per recorded session (FR-HIS-01):

| Column | Stores |
|---|---|
| `id` | A number that identifies the row |
| `started_at` | When the session started, as local date and time without a time zone (`2026-12-06T08:30:00.000`) |
| `duration_seconds` | How long it ran, without the time it was paused, in seconds (at least 60) |
| `planned_seconds` | The duration the user chose, in seconds |

The water history is the `water_intake_days` table in the same database, one row per day (FR-WAT-09). It was added in database version 2; an existing database gets the table on upgrade:

| Column | Stores |
|---|---|
| `date` | The local date (`yyyy-MM-dd`), one row per day |
| `intake_ml` | The water intake of that day in ml (0 after a reset or when everything was removed) |

Whether the stand-up and water alerts are on isn't one of these keys: Android's WorkManager keeps the scheduled checks in its own on-device storage, and the app asks it whether each check is scheduled.

Fallback behaviour:

- Each user preference (name, avatar, duration, sound and water goal) loads on its own. If reading it fails, or its stored id or amount matches no option, only that preference falls back to its default of FR-APP-02 for that launch, and the user sees a snack bar once (FR-APP-04). The stored value isn't overwritten until the user changes that setting.
- If reading the water data fails, the date is empty and the selected volume is 200 ml. The intake becomes today's total from the water history (0 when it has none); when that can't be read either, it is 0 ml and Water intake shows a note (FR-WAT-11).
- If reading the stand-up settings fails, the interval is 15 minutes and the window is 08:00 to 17:00, and the screen shows a note (FR-STA-08). If the stored window's start isn't before its end, the same defaults apply without a note.
- If reading the water alert settings fails, the interval is 1 hour and the window is 08:00 to 20:00, and the screen shows a note (FR-WAL-10). If the stored window's start isn't before its end, the same defaults apply without a note.
- Save failures are logged. The change still applies in memory while the app runs, and the user sees a snack bar for a change they made (FR-APP-05). A save the app makes by itself (the day switch of the water intake, or saving the stored day at start) is only logged.
- If the meditation history can't be read, the chart shows 0 minutes for every day with a note (FR-HIS-08). If the first session can't be read, ‹ is disabled. If a session can't be recorded, the error is logged, the session is left out of the history and the user sees a snack bar (FR-APP-05).
- If the water history can't be read, the chart shows 0 ml for every day with a note (FR-HIS-08). If the first day with water can't be read, ‹ goes back only as far as the day of the current intake. If a day can't be saved, the error is logged and the user sees a snack bar (FR-APP-05); the intake itself is still stored in `shared_preferences` when that works.

## 9. Non-functional requirements

### Privacy (NFR-PRIV)

- **NFR-PRIV-01** All data stays on the device. The app has no account, backend, analytics, ads or crash reporting, and sends no data anywhere.
- **NFR-PRIV-02** The release build requests `VIBRATE`, `POST_NOTIFICATIONS` (stand-up and water reminders; asked at runtime on Android 13 and later), `WAKE_LOCK`, `FOREGROUND_SERVICE` and `FOREGROUND_SERVICE_MEDIA_PLAYBACK` (a meditation session in the background, FR-SES-11), and the other permissions Android WorkManager adds for the reminder checks: `RECEIVE_BOOT_COMPLETED` (resume after a restart), `FOREGROUND_SERVICE_SHORT_SERVICE` and `ACCESS_NETWORK_STATE`. It doesn't request `INTERNET`: only the debug and profile builds do, for development tooling.

### Offline (NFR-OFF)

- **NFR-OFF-01** Every feature works without a network connection. All sounds (including the water alert's notification sound), images and fonts are bundled with the app.

### Reliability (NFR-REL)

- **NFR-REL-01** A storage failure never blocks the app. On a read error the app falls back to defaults (section 8) and stays usable. Errors are logged through `LoggingService`. The user is told when the shown data is a fallback: once with a snack bar for the user preferences (FR-APP-04), and with a note on the screen for today's water, the alert settings and the history (FR-WAT-11, FR-STA-08, FR-WAL-10, FR-HIS-08). A change or session that can't be saved is reported with a snack bar (FR-APP-05).
- **NFR-REL-02** An audio failure never blocks a session. If a sound can't be loaded or played, the session runs silently. If the session's notification or the audio focus fails, the session runs without them. Errors are logged.
- **NFR-REL-03** Water intake is saved right after every + or −, so it survives the app being closed.
- **NFR-REL-04** A notification or background-task failure never blocks the app. Errors are logged through `LoggingService`, and the app stays usable.
- **NFR-REL-05** A database failure never blocks the app or a session: a session that can't be recorded ends and closes as usual, and a history that can't be read shows 0 minutes or 0 ml with a note (section 8). Water logging never waits for the database. Errors are logged through `LoggingService`.

### Responsiveness (NFR-PERF)

- **NFR-PERF-01** User actions update the UI immediately. Saving happens in the background and doesn't hold up the UI.
- **NFR-PERF-02** Start-up doesn't depend on the network: the loading screen only waits for local storage.

### Accessibility (NFR-A11Y)

- **NFR-A11Y-01** The Water intake screen has screen-reader labels: the circle reads "Water intake N% of daily goal", the buttons read "Add {volume}" and "Remove {volume}", and the chips announce their selected state. The drop icon on Home has the tooltip "Water intake", or "Water intake (water alert on)" while the water alert is on.
- **NFR-A11Y-02** The water animation respects the system setting to remove animations.
- **NFR-A11Y-03** The Stand-up alert screen has screen-reader labels: the circle is announced as the toggle button "Stand-up alert" with its on/off state, the time fields read e.g. "From 08:00", and the interval chips announce their selected state. The standing-person icon on Home has the tooltip "Stand-up alert", or "Stand-up alert (on)" while the alert is on. The alert badge (FR-HOME-08) isn't announced separately: the tooltip carries the on state.
- **NFR-A11Y-04** The Water alert screen has the same screen-reader labels as the Stand-up alert screen: the circle is announced as the toggle button "Water alert" with its on/off state, the time fields read e.g. "From 08:00", and the interval chips announce their selected state. The bell icon on Water intake has the tooltip "Water alert".
- **NFR-A11Y-05** Home, the session, Pick an avatar and the back buttons have screen-reader labels: the play button on Home reads "Start meditation"; the play/pause button in the session reads "Pause" while the session runs and "Play" while it is paused (also shown as a tooltip on long press); at the end of a session, the completion view's text is announced ("Well done, {name}" and "You meditated for {N} minutes"), its replay button reads "Start again", and the confetti isn't read; the dialog that confirms leaving a session (FR-SES-14) is announced by its title, "Leave this session?", and its buttons read "Keep meditating" and "Leave"; every back arrow reads "Back"; on Pick an avatar, each avatar is a button named after the avatar (e.g. "Luna") that announces whether it is selected.
- **NFR-A11Y-06** The app can be used with a keyboard or switch access: the chips, the round buttons, the alert toggles, the time fields and the avatars on Pick an avatar can be reached with Tab and activated with Enter or Space, next to the text field, dropdowns and icon buttons. The focused control shows a thicker, lavender inner border, also when it is selected or switched on.
- **NFR-A11Y-07** The chips react to taps in an area 48 pixels tall, the minimum touch target size, while they look 45 pixels tall. The hint text in the name field has a contrast of at least 4.5:1 against the field.
- **NFR-A11Y-08** The History screen has screen-reader labels: each day of the chart is one item that reads e.g. "Monday 30 November: 15 minutes" or "Monday 30 November: 1250 millilitres", with "today" for today ("Thursday 3 December, today: 12 minutes"), and the axis isn't read. The habit dropdown reads only the chosen habit (KL-13). The ‹ and › buttons read "Previous week" and "Next week" and are announced as disabled at the limits (FR-HIS-05). The new week is announced after switching.
- **NFR-A11Y-09** The session's confetti and the cross-fade into its completion view respect the system setting to remove animations (FR-SES-10).

### Layout (NFR-LAY)

- **NFR-LAY-01** Home, Meditation session, Water intake, Stand-up alert, Water alert and History adapt to orientation: content is stacked in portrait and side by side in landscape. Circular elements scale to the available space. In landscape, the Stand-up alert and Water alert settings scroll when they don't fit. The session's completion view sits under the avatar in portrait and beside it in landscape, and its content shrinks when large text doesn't fit. On History, the chart fills the height between the habit dropdown and week switcher above it and the total below it in portrait, but stays at least 240 pixels tall: when large text leaves less, the screen scrolls. In landscape, the chart keeps the full height on the left, and the dropdown, week switcher and total sit on the right and scroll when they don't fit.
- **NFR-LAY-02** User settings and Pick an avatar scroll when their content doesn't fit.

### Power (NFR-PWR)

- **NFR-PWR-01** The screen is kept awake only while the session screen is open (FR-SES-06).
- **NFR-PWR-02** The stand-up check runs only while the alert is on, about once per interval, and never while the battery is low. Each check only reads two settings and, inside the window, shows one notification.
- **NFR-PWR-03** The water check runs only while the water alert is on, about once per interval (at most every 30 minutes), and never while the battery is low. Each check only reads its window, today's intake and the goal, and shows at most one notification.
- **NFR-PWR-04** The session's media service, and the wake lock that keeps the processor awake, run only while the session screen is open and the session hasn't ended: they stop at the end of the session (FR-SES-07) and when the user leaves it (FR-SES-08). A paused session keeps them, so it can resume after a phone call (KL-23).

## 10. Known limitations

These are gaps in the current behaviour. They're listed here so the requirements above can stay accurate, and they aren't commitments to change anything.

| ID | Limitation | Affects |
|---|---|---|
| KL-01 | ~~Completed sessions aren't recorded: there is no history, statistics or streaks.~~ *Implemented* 2026-12-06: sessions are recorded and shown per week in the Meditation history (FR-HIS). Streaks and other statistics aren't part of it. | FR-SES-07, FR-HIS |
| KL-02 | ~~A session ends without a completion screen or message: the timer silently resets to `00:00`.~~ *Implemented* 2026-12-07: a session ends in a completion view with a burst of confetti and a button to start again (FR-SES-09, FR-SES-10). | FR-SES-07, FR-SES-09 |
| KL-03 | ~~There's no end sound. On devices without a vibrator or with vibration turned off, only the completion view (FR-SES-09) shows that the session ended, which the user doesn't notice with closed eyes.~~ *Implemented* 2026-12-07: a gong sounds once at the end of every session (FR-SES-07). | FR-SES-07 |
| KL-04 | ~~The timer counts one-second delays instead of measuring real elapsed time, so it can drift during long sessions.~~ *Implemented* 2026-12-08: the timer measures the elapsed time with a monotonic stopwatch and catches up when an update comes late (FR-SES-02). | FR-SES-02 |
| KL-05 | ~~Sessions don't handle the app lifecycle: there's no background audio service and no lock-screen or notification controls, and nothing defines what happens while the app is in the background or the screen is locked.~~ *Implemented* 2026-12-08: sessions keep running in the background and with the screen locked, show a media notification with lock-screen and headset controls, and pause on interruptions (FR-SES-11, FR-SES-12, FR-SES-13). | FR-SES-01, FR-SES-05 |
| KL-06 | ~~Leaving a session, also by tapping a water reminder, asks for no confirmation, and the session can't be resumed (only its time so far is recorded, FR-HIS-01).~~ *Implemented* 2026-12-09: leaving with the back arrow, the back gesture or a tapped water reminder asks for confirmation first (FR-SES-14). A session that is left still can't be resumed, by choice. Stop in the notification and swiping a paused session away still leave without asking. | FR-SES-08, FR-SES-14, FR-WAL-06 |
| KL-07 | ~~Water intake keeps only today's total: there's no history.~~ *Implemented* 2026-12-09: every day's total is saved and shown per week in the History, under Hydration (FR-WAT-09, FR-HIS-07). Days before this version aren't known, except the last day logged before updating. | FR-WAT-09, FR-HIS-07 |
| KL-08 | ~~The daily reset uses the device's local date, so changing the clock or time zone can trigger or skip a reset, and put water on another day in the History.~~ *Implemented* 2026-12-09: changing the date no longer loses water. The intake continues the total already saved for the new date, and saved days are never overwritten (FR-WAT-08, FR-WAT-09). Still, by choice: "today" is the date the device shows, as for sessions (FR-HIS-03), so water added while the clock is wrong goes on that wrong day. A water reminder can show for a day whose goal was already reached after the clock is set back, until Water intake is opened (FR-WAL-08). | FR-WAT-08, FR-WAT-09, FR-WAL-08 |
| KL-09 | ~~One invalid stored preference resets all user preferences, including the name, to defaults for that launch. Storage errors are only logged, and the user isn't told.~~ *Implemented* 2026-12-11: each preference falls back on its own and the user is told once (FR-APP-04). A change or session that can't be saved shows a snack bar (FR-APP-05), and water, alert settings or a history week that can't be read show a note (FR-WAT-11, FR-STA-08, FR-WAL-10, FR-HIS-08). Still only logged: invalid stored alert values, a first session or first day with water that can't be read (‹ is then disabled sooner), saves the app makes by itself, and every failure in the background checks of the alerts. | Section 8, NFR-REL-01, FR-APP-04, FR-APP-05 |
| KL-10 | No onboarding asks for a name, so with an empty name Home reads "Welcome ". | FR-APP-02, FR-HOME-01 |
| KL-11 | Durations are fixed (5–60 minutes in 5-minute steps): there's no custom duration and no interval bells. | FR-HOME-02 |
| KL-12 | There are no reminders or notifications for meditating (only for standing up, FR-STA, and drinking water, FR-WAL). | FR-SES |
| KL-13 | The dropdowns (duration and sound on Home, water goal in User settings, the habit in History) have no screen-reader label of their own: a screen reader reads only the selected value, not what the choice is for. | NFR-A11Y-01, NFR-A11Y-05 |
| KL-14 | The app is English only and has a light theme only (no dark mode). | Section 5 |
| KL-15 | Android only: the repository contains an iOS project, but iOS isn't supported or distributed. The stand-up and water alerts aren't set up for iOS at all (no background fetch, notification permission or notification sound). | Section 5, FR-STA, FR-WAL |
| KL-16 | Stand-up and water reminders aren't exact. Android's WorkManager runs the check at most once per interval (never more often than every 15 minutes), and Android can delay it (Doze, battery optimisation, app standby), skips it while the battery is low, and stops it when the user force-stops the app, until the app is opened again. | FR-STA-06, FR-STA-07, FR-WAL-06, FR-WAL-09 |
| KL-17 | The active window can't span midnight, and there's no choice of weekdays: reminders also come at weekends. | FR-STA-04, FR-WAL-04 |
| KL-18 | When notifications are refused, the screen only shows a hint, with no button to open the system settings. When notifications are turned off later in the system settings, the screen still shows "On", and Home still shows the alert badge, while no reminder appears. Scheduling errors are only logged. | FR-STA-03, FR-STA-07, FR-WAL-03, FR-WAL-09, FR-HOME-08 |
| KL-19 | The reminders use the app's launcher icon as their small notification icon, which Android shows as a plain circle in the status bar and notification. | FR-STA-06, FR-WAL-06 |
| KL-20 | A water reminder that is already showing isn't withdrawn when the goal is reached afterwards, and logging water doesn't move the next check. The sound can't be chosen in the app, only changed per channel in the phone's settings. | FR-WAL-06, FR-WAL-07, FR-WAL-08 |
| KL-21 | A session is recorded only when it ends or the user leaves it (FR-SES-08): a session that is running when Android closes the app or the app crashes isn't recorded. A session that runs past midnight counts entirely on the day it started, and the history follows the device's local clock, so changing the clock or time zone can put sessions on another day. | FR-HIS-01, FR-HIS-03 |
| KL-22 | The end-of-session gong can't be turned off. | FR-SES-07 |
| KL-23 | A paused session that is left in the background keeps the media service and the wake lock (NFR-PWR-04) until the user leaves it, which costs battery. The session's notification has no artwork (such as the avatar), and like the reminders (KL-19) it uses the launcher icon as its small icon. Because the app keeps its Flutter engine alive for the media service, reopening the app after leaving it with the back gesture shows the screen it was on instead of starting fresh, as long as Android hasn't closed the app. | FR-SES-11, FR-SES-12, NFR-PWR-04 |
