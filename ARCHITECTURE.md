# Architecture

How the Meditate App's code is organised, and the conventions to follow when changing it. For *what* the app does, see [PRD.md](PRD.md). For what it looks like and how to design widgets and screens, see [DESIGN.md](DESIGN.md). For the screens and how to download the app, see [README.md](README.md).

## Overview

The app follows the **MVVM** pattern with [Provider](https://pub.dev/packages/provider) for state management, split into three layers: **UI**, **domain** and **data**. Every screen talks to a view model, view models get their data from repositories, and repositories use services to reach the plugins.

```
Widget  ──▶  ViewModel  ──▶  Repository  ──▶  Service  ──▶  plugin (shared_preferences, just_audio, …)
   ▲             │               │
   └── rebuilds ─┴── notifies ───┘   (ChangeNotifier)
```

## Tech stack

| Concern | Package |
|---|---|
| UI framework | Flutter (Dart SDK `^3.7.2`; the `zen_ui` package needs `^3.13.0`) with [`material_ui`](https://pub.dev/packages/material_ui) instead of `package:flutter/material.dart` |
| Design system | `zen_ui`, a local package in `packages/zen_ui` (see [Design system](#design-system)) |
| State management | `provider` |
| Persistence | `shared_preferences` for settings and today's values; `sqflite` (SQLite, wrapped in `DatabaseService`) for the meditation and water history, with `path` to build the database's file path |
| Audio playback | `just_audio` |
| A meditation session in the background: foreground service, wake lock, media notification, lock-screen and headset controls | `audio_service` (wrapped in `MediaSessionService`) |
| Audio focus and interruptions (phone calls, unplugged headphones) | `audio_session` (wrapped in `AudioFocusService`); also used by `just_audio` |
| Keep the screen awake during a session | `keep_screen_on` (wrapped in `ScreenWakeService`) |
| End-of-session vibration | `vibration` (wrapped in `VibrationService`); the end-of-session gong plays through `AudioService` |
| End-of-session confetti | `confetti`, a dependency of `zen_ui` only, wrapped in its `ZenConfetti` component |
| Stand-up and water alert notifications | `flutter_local_notifications` (wrapped in `NotificationService`) |
| Periodic background tasks | `workmanager`, i.e. Android WorkManager (wrapped in `BackgroundTaskService`) |
| Logging | `logger` (wrapped in `LoggingService`) |
| Auto-sizing text | `auto_size_text` (declared in `pubspec.yaml`, not used in `lib/` yet) |
| Launcher icons | `flutter_launcher_icons` |
| Linting | `flutter_lints` plus extra rules in `analysis_options.yaml` |
| Testing | `flutter_test` |

Import widgets from `package:material_ui/material_ui.dart`, never from `package:flutter/material.dart`: `material_ui` has its own `ThemeData`, `Theme` and `MaterialApp` classes, and mixing the two breaks theming.

## Project structure

```
lib/
├── main.dart                  # Background-task and media-session setup, providers, theme, named routes and notification taps (MainApp.openFromNotification)
├── background_task_handler.dart # callbackDispatcher: entry point of the background isolate
├── data/
│   ├── services/              # Thin wrappers around plugins (SharedPrefsService, DatabaseService, AudioService, NotificationService, …)
│   └── repositories/          # State + persistence (UserPreferences, WaterIntakeRepository, PeriodicAlertRepository and its subclasses, MeditationSessionRepository, MeditationHistoryRepository), and the SaveFailureReporter mixin
├── domain/
│   └── models/                # Enums describing the app's options (Avatar, MeditationDuration, WaterGoal, …)
└── ui/
    ├── <feature>/             # One folder per screen: home, water_intake, user_settings, …
    │   ├── view_model/        # <feature>_view_model.dart
    │   └── widgets/           # <feature>_screen.dart (+ the screen's private sub-widgets)
    └── periodic_alert/        # Shared view model and screen of the stand-up and water alerts (no route)
test/                          # Mirrors lib/
packages/
└── zen_ui/                    # Local package: the design system (tokens, theme, components, the Nunito font; see DESIGN.md)
widgetbook/                    # Separate Flutter project: Widgetbook catalogue of the design system
assets/                        # Bundled with the app: audio/, images/, launcher_icons/
source_images/, source_sounds/ # Design sources (moodboard, mock-ups, SVGs, WAVs; gong.mp3 is the original of the faded assets/audio/gong.wav). Not bundled.
screenshots/                   # Images used in the README. Not bundled.
```

### Features

| Folder (`lib/ui/…`) | Screen | Route | View model | Uses |
|---|---|---|---|---|
| `home/` | `HomeScreen` | `/home` (also `home:`) | `HomeViewModel` | `UserPreferences`, `StandUpAlertRepository`, `WaterAlertRepository` |
| `meditation_session/` | `MeditationSessionScreen` | `/meditation-session` | `MeditationSessionViewModel` | `UserPreferences`, `MeditationSessionRepository`, `MeditationHistoryRepository` (records the session) |
| `history/` | `HistoryScreen` (opened from the Home menu; meditation or hydration) | `/history` | `HistoryViewModel` | `MeditationHistoryRepository`, `WaterIntakeRepository` |
| `water_intake/` | `WaterIntakeScreen` | `/water-intake` | `WaterIntakeViewModel` | `UserPreferences`, `WaterIntakeRepository` |
| `stand_up_alert/` | `StandUpAlertScreen` | `/stand-up-alert` | `PeriodicAlertViewModel` (from `periodic_alert/`) | `StandUpAlertRepository` |
| `water_alert/` | `WaterAlertScreen` (opened from Water intake) | `/water-alert` | `PeriodicAlertViewModel` (from `periodic_alert/`) | `WaterAlertRepository` |
| `user_settings/` | `UserSettingsScreen` | `/user-settings` | `UserSettingsViewModel` | `UserPreferences` |
| `pick_avatar/` | `PickAvatarScreen` | `/pick-avatar` | `PickAvatarViewModel` | `UserPreferences` |

When several screens differ only in their data and texts, they share one view model and one screen widget in a folder without a route of their own. `periodic_alert/` holds `PeriodicAlertViewModel` and `PeriodicAlertScreen`. `StandUpAlertScreen` and `WaterAlertScreen` keep their own folder and `routeName`, and only return a `PeriodicAlertScreen` with their repository, title, icon and alert name.

## Layers

### Services

**Services** (`lib/data/services`) wrap a plugin and nothing more: no state, no business rules. Every call is wrapped in a `try`/`catch` that logs through `LoggingService`. `SharedPrefsService` and `DatabaseService` then rethrow, so the repository can fall back to defaults. The device services (`AudioService`, `ScreenWakeService`, `VibrationService`, `NotificationService`, `BackgroundTaskService`, `MediaSessionService` and `AudioFocusService`) carry on silently instead, so a device feature that fails never blocks a session or the app. Storage keys live in `SharedPrefsService`, and table and column names in `DatabaseService`, as `static const` strings in `UPPER_SNAKE_CASE`.

| Service | Wraps | Notes |
|---|---|---|
| `SharedPrefsService` | `shared_preferences` | `getString` returns `''` and `getInt` returns `0` for a missing key. `setString` and `setInt` also throw when the plugin reports that it didn't save. Holds all storage keys. |
| `DatabaseService` | `sqflite` | The app's SQLite database, `meditate.db`, opened on first use (`DATABASE_VERSION` 2: every table is made in `onCreate`, and `onUpgrade` adds the tables of later versions to an existing database; a new table needs a version bump and a step in both). `meditation_sessions` (`id`, `started_at`, `duration_seconds`, `planned_seconds`, since version 1): `started_at` is the local start time as an ISO-8601 string without a time zone, so a date range is a string comparison; `insertMeditationSession(...)`, `meditationSessionsBetween(from, to)` (as `MeditationSessionRow` records, oldest first) and `firstMeditationSessionStart()`. `water_intake_days` (`date` as `yyyy-MM-dd`, the primary key, and `intake_ml`, since version 2): `saveWaterIntakeDay(date:, intakeMl:)` (replaces the day's row), `waterIntakeDaysBetween(from, to)` (as `WaterIntakeDayRow` records) and `firstWaterIntakeDay()` (the oldest day with more than 0 ml). |
| `AudioService` | `just_audio` | Loads a bundled asset and loops it (`LoopMode.all`), or plays it once with `initiateAudio(path, loop: false)`; `playAudioFromStart()` rewinds before playing, so a sound that played to its end plays again. One instance per sound, per session. Its player has `handleInterruptions` and `handleAudioSessionActivation` off: the audio focus and interruptions are handled by `MeditationSessionRepository` through `AudioFocusService`, so the timer pauses with the sound and the gong never takes the focus. |
| `MediaSessionService` | `audio_service` | Shows the running session to Android (see [Session in the background](#session-in-the-background)). `static initialize()` once in `main()`; `show(title, subtitle, duration)`, `setPlaying(playing, position:)` (Play or Pause and Stop buttons, Android moves the progress bar on by itself) and `hide()` (stops the service and releases the wake lock). The buttons come back on the static broadcast stream `commands` as a `MediaCommand` (`play`, `pause`, `stop`, `taskRemoved`), the same pattern as `NotificationService.taps`. Its private `_SessionAudioHandler` only passes them on, and ignores a swiped-away notification. Import the plugin with a prefix (`as media`): its `AudioService` class clashes with ours. Every call does nothing when `initialize` failed. |
| `AudioFocusService` | `audio_session` | `activate()` takes the audio focus for music (`AudioSessionConfiguration.music()`), `deactivate()` gives it back. `events` reports an `AudioFocusEvent`: `lost` (an interruption begins, such as a phone call), `regained` (a temporary interruption ended) and `outputLost` (becoming noisy: headphones unplugged). Ducking and a permanent loss's end aren't reported. |
| `ScreenWakeService` | `keep_screen_on` | `turnOn()` keeps the screen awake, `turnOff()` restores the normal timeout. |
| `VibrationService` | `vibration` | `vibrate(pattern)` does nothing on a device without a vibrator. |
| `NotificationService` | `flutter_local_notifications` | Initializes the plugin on first use; `main()` calls `launchPayload()` first, which returns the payload of the notification that launched the app (or null) and starts reporting the payloads of notifications tapped while the app runs on `taps`. The plugin is one instance per isolate and each initialize replaces its tap callback, so every instance registers the same static callback, which feeds a static broadcast stream. `requestPermission()` asks for `POST_NOTIFICATIONS` (Android 13+) and returns `false` on refusal or error; only call it from the foreground. `show(...)` creates the channel on first use and takes an optional `payload`, which a tap reports back. Its optional `sound` is the name of an Android raw resource in `android/app/src/main/res/raw/` (without extension); a channel keeps the sound it was created with, so a new sound needs a new channel id. |
| `BackgroundTaskService` | `workmanager` | `initialize(callbackDispatcher)`, `executeTask(handler)` (inside the background isolate), `registerPeriodicTask(name, frequency)` (only while the battery isn't low), `cancel(name)` and `isScheduled(name)`. |
| `LoggingService` | `logger` | `t`/`d`/`i`/`w`/`e`/`f` levels. Logs nothing in release builds (`kReleaseMode`). |

### Repositories

**Repositories** (`lib/data/repositories`) own the app's state and decide what gets stored. They extend `ChangeNotifier`, load their values from a service in the constructor, and expose a "loaded" flag (`prefsLoaded`, `loaded`) so the UI can show `WaitingScreen` until the data is there. Setters and methods update the in-memory value, persist it, and call `notifyListeners()`. App-wide repositories are created once, at the root of the app in `main.dart`:

```dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => UserPreferences()),
    ChangeNotifierProvider(create: (_) => WaterIntakeRepository()),
    ChangeNotifierProvider(create: (_) => StandUpAlertRepository()),
    ChangeNotifierProvider(create: (_) => WaterAlertRepository()),
    ChangeNotifierProvider(create: (_) => MeditationHistoryRepository()),
  ],
  child: MaterialApp(...),
)
```

| Repository | Owns | Storage keys |
|---|---|---|
| `UserPreferences` | Name, avatar, meditation duration and sound, daily water goal. Each preference loads on its own: a failed read, or a stored id or amount that matches no option, keeps only that preference at its default and sets `hasLoadProblem` (a missing key doesn't count), which `AppHome` reports once and clears with `loadProblemShown()`. Loading never writes back. The setters save without waiting, and a failed save is reported on `saveFailures`. | `NAME_KEY`, `AVATAR_KEY`, `DURATION_KEY`, `SOUND_KEY`, `WATER_GOAL_KEY` |
| `WaterIntakeRepository` | Today's intake, the date it belongs to, the selected volume, and the water history. When the date is no longer today, `refreshDay()` switches the intake to the total already saved for today (0 when none), so a clock or time-zone change never overwrites a saved day; overlapping calls share one in-flight switch, so a + or − always lands after it. Every change is also saved as its day's total in the database, and at start the stored day is saved before a reset replaces it. `dailyTotals(weekStart)` gives the ml of the 7 days of a week, with the in-memory intake for its own day (so it always matches the Water intake screen, also when a save failed); `firstDay()` the first day with water. The static `isGoalReached(prefsService, now)` reads the stored intake and goal for the background isolate, which never touches the database. A + or − whose intake or day can't be saved, or a volume that can't be saved, is reported on `saveFailures`; the day switch and the start only log a failed save. When the stored intake can't be read, the switch to today takes today's total from the database; `loadFailed` is set when that read fails too, and cleared by the next switch that reads. `dailyTotals` returns null when the week can't be read. | `WATER_INTAKE_KEY`, `WATER_INTAKE_DATE_KEY`, `WATER_VOLUME_KEY`; the `water_intake_days` table, through `DatabaseService` |
| `PeriodicAlertRepository` (abstract) | The behaviour of a periodic alert, described by a `PeriodicAlertConfig` (task name, notification and channel, sound, storage keys, intervals and defaults): interval, active time window (stored as `HH:mm`) and whether it is on. "On" isn't stored: it is whether the background task is scheduled (`isScheduled`). `enable()` asks for notification permission and schedules the periodic task, `disable()` cancels it, and changing the interval while on schedules it again. Holds the static helpers `timeKey()`, `parseTime()`, `isWithinWindow()` and `runBackgroundCheck(config, skipWhen:)`, which the subclasses' `handleBackgroundTask()` call (see [Background tasks](#background-tasks)). The notification's payload is the config's `taskName` (see [Navigation](#navigation)). `loadFailed` is set when the stored settings can't be read (not for an invalid value), and an interval or window that can't be saved is reported on `saveFailures`. | The keys in the config |
| `StandUpAlertRepository` | The stand-up alert: a `PeriodicAlertRepository` with its `static const config` (default notification sound) and `taskName`. | `STAND_UP_INTERVAL_KEY`, `STAND_UP_START_KEY`, `STAND_UP_END_KEY` |
| `WaterAlertRepository` | The water alert: a `PeriodicAlertRepository` with the `water_drop` sound. Its `handleBackgroundTask()` skips the reminder once today's goal is reached (`skipWhen: WaterIntakeRepository.isGoalReached`). | `WATER_ALERT_INTERVAL_KEY`, `WATER_ALERT_START_KEY`, `WATER_ALERT_END_KEY` |
| `MeditationHistoryRepository` | The recorded meditation sessions. `recordSession(...)` stores a session of at least `minimumDuration` (1 minute) and notifies; `dailyTotals(weekStart)` adds up the time per day of a week, counting a session on the local date it started; `firstSessionStart()`. The static `weekStart(day)` and `addDays(day, n)` step through local dates without drifting across a daylight-saving change. It keeps nothing in memory and loads nothing at start, so it has no "loaded" flag: it answers queries. A session that can't be recorded is reported on `saveFailures`; `dailyTotals` returns null when the week can't be read, and `firstSessionStart()` null (as without sessions). | The `meditation_sessions` table, through `DatabaseService` |
| `MeditationSessionRepository` | The device side of one session: plays its sound, keeps the screen awake, sounds the gong (`endSoundPath`, `assets/audio/gong.wav`, on its own `AudioService`) and vibrates at the end, and shows the session as a media session (`open(title:, subtitle:, duration:)`, `play(position:)`, `pause(position:)`, `stop()`, `signalEnd()`, which hides the notification after the gong starts, and `close()`). Reports what comes from outside the screen on `commands` as a `SessionCommand`: the notification's buttons (`play`, `pause`, `stop`), `appRemoved`, and for a sound with audio `interruptionBegan`, `interruptionEnded` and `outputLost`. Nothing is reported after `close()`. Skips the background audio and the audio focus for the "None" sound, but not the gong. | None |

`MeditationSessionRepository` is **session-scoped**: `MeditationSessionScreen` creates one per session and passes it to the view model, which closes it in `dispose()`. That way a session that is still closing can never stop the next one's sound. It holds no state the UI watches, so it isn't a `ChangeNotifier`.

Every repository takes its dependencies as optional constructor parameters, so tests can inject fakes: `UserPreferences` and `WaterIntakeRepository` take a `prefsService` (and `WaterIntakeRepository` a `databaseService` and a `now` clock), the alert repositories (`StandUpAlertRepository`, `WaterAlertRepository`) take a `prefsService`, `notificationService` and `backgroundTaskService`, `MeditationSessionRepository` takes its six services (`audioService` and `endSoundService` for the background sound and the gong, plus `screenWakeService`, `vibrationService`, `mediaSessionService` and `audioFocusService`), and `MeditationHistoryRepository` a `databaseService`. A repository can also expose a `ready` future that completes once loading is done (see `WaterIntakeRepository`).

**Storage problems.** A repository never throws a storage error at its caller: it logs it and falls back. What the user should hear about, it exposes:
- **A change that couldn't be saved.** The app-wide repositories mix in `SaveFailureReporter` (`lib/data/repositories/save_failure_reporter.dart`), which gives them a broadcast `saveFailures` stream and a protected `reportSaveFailure()`. Report only a save the user caused (a setter, a + or −, a recorded session), never the repository's own bookkeeping. `SaveFailureMessenger` in `main.dart` turns the events into a snack bar (see [Navigation](#navigation)).
- **Data that couldn't be read.** A flag that says the loaded value is a fallback (`hasLoadProblem` for the user preferences, `loadFailed` for the water intake and the alerts), or `null` from a query (`dailyTotals`). The view model turns it into a note (see [View models](#view-models)).

Two features with the same behaviour share an abstract base repository, and each feature gets a subclass with its own `static const` config (see `PeriodicAlertRepository`). Each subclass stays its own type, because Provider finds a repository by its type. Static members aren't inherited in Dart, so call the base's static helpers on the base class (`PeriodicAlertRepository.timeKey()`).

### Domain models

**Domain models** (`lib/domain/models`) are enums with a `const` constructor and a stable `id` (plus whatever the UI needs, such as `name`, `imagePath` or `ml`). Store the `id` (or a value like `ml`), never the index. `SharedPrefsService.getInt` returns `0` for a missing key, so either make `id: 0` the default option or add a lookup with a fallback, like `WaterGoal.fromMl()`.

| Model | Stored as | Default |
|---|---|---|
| `Avatar` | `id` | `id: 0` (Sofie) |
| `MeditationDuration` | `id` | `id: 0` (5 minutes) |
| `MeditationSound` | `id` | `id: 0` (None, `audioPath: null`) |
| `WaterGoal` | `ml` | `WaterGoal.defaultGoal` (2000 ml) via `fromMl()` |
| `WaterVolume` | `ml` | `WaterVolume.defaultVolume` (200 ml) via `fromMl()` |
| `StandUpInterval` | `minutes` | `StandUpInterval.defaultInterval` (15 minutes) via `PeriodicAlertConfig.intervalFromMinutes()` |
| `WaterAlertInterval` | `minutes` | `WaterAlertInterval.defaultInterval` (1 hour) via `PeriodicAlertConfig.intervalFromMinutes()` |
| `HistoryCategory` | Not stored: the History screen opens on its default each time | `meditation` |

Both interval enums implement the `AlertInterval` interface (`id`, `label`, `minutes`, `duration`), so the shared alert code can work with either. Look values up in such a list with a loop, not `firstWhere(orElse:)`: at runtime the list is a `List<StandUpInterval>` (for example), and an `orElse` that returns an `AlertInterval` throws a `TypeError`.

A time of day is stored as an `HH:mm` string (see `PeriodicAlertRepository.timeKey()`), not as minutes: `0` would be both "missing" and midnight, while `''` can only mean "missing".

### View models

**View models** (`lib/ui/<feature>/view_model`) extend `ChangeNotifier` and are created **per screen**. They receive the repositories they need through their constructor and expose:
- getters with display-ready values (e.g. `amountLabel`, `progress`)
- setters or methods for user actions, named after the event (e.g. `addButtonPressed()`, `nameTextFieldOnChanged()`)
- UI-only objects such as a `TextEditingController`, which they dispose in `dispose()`

View models never receive a `BuildContext` and never navigate. When a user action opens another screen, the screen calls `Navigator` and takes the arguments from its view model (see `HomeViewModel.sessionArguments`). When something outside the screen should close it, the view model sets a flag the screen listens to, and the screen pops itself (see `MeditationSessionViewModel.closeRequested` and `_LeaveGuard`). When leaving a screen must be confirmed, the view model says whether to ask and supplies the texts (`MeditationSessionViewModel.confirmsLeaving` and `leaveDialog…`), and the screen asks from a `PopScope` with `ZenConfirmDialog` (see [Navigation](#navigation)). Work that must not wait for the screen to close, such as recording the session, the view model does right away: Flutter draws no frames in the background, so a popped route only goes away, and its view model is only disposed, once the app is back in the foreground.

When repository data can change while the screen is open, the view model listens to the repository and re-notifies, so the screen updates (see `WaterIntakeViewModel`, and `HomeViewModel`, which stays open below User settings, Pick an avatar and the alert screens). Remove those listeners in `dispose()`. When a setter changes repository data that the screen reads through the view model, the view model calls `notifyListeners()` itself (see `PickAvatarViewModel`). App-lifecycle hooks belong in the view model too, e.g. `WaterIntakeViewModel` uses an `AppLifecycleListener` to call `refreshDay()` on resume.

When the data shown is a fallback because it couldn't be read, the view model exposes the note's text as a nullable `loadProblemNote` (null when there's no problem), and the screen shows it as a `note` under the element it concerns (see `WaterIntakeViewModel`, `PeriodicAlertViewModel` and `HistoryViewModel`).

A view model may write to an app-wide repository while its screen closes: `MeditationSessionViewModel` records the session in `MeditationHistoryRepository` at the end and from `dispose()` (leaving early). The repository outlives the screen, so the write still finishes. A view model that loads data for a choice the user can change quickly (the habit and the week in `HistoryViewModel`) numbers its loads and applies only the last one. A view model that listens to several repositories but shows one at a time reloads only for the one it shows (`HistoryViewModel`).

### Screens

**Screens** (`lib/ui/<feature>/widgets`) are `StatelessWidget`s that create their view model and split the layout into small widgets in the same file:

```dart
class WaterIntakeScreen extends StatelessWidget {
  static const String routeName = '/water-intake';
  const WaterIntakeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userPrefs = Provider.of<UserPreferences>(context, listen: false);
    final waterIntake = Provider.of<WaterIntakeRepository>(context, listen: false);
    return ChangeNotifierProvider(
      create: (_) => WaterIntakeViewModel(userPrefs, waterIntake),
      child: Scaffold(...),
    );
  }
}
```

Always get repositories with `listen: false`: the view model listens to them, so the screen itself never needs to rebuild. Inside the widgets, read data only through the view model, never from a repository directly. Use `context.watch<MyViewModel>()` to read values (the widget rebuilds when they change) and `context.read<MyViewModel>()` in callbacks. Use `context.select` when a widget only needs one value (see `WaterIntakeBody`). When the app bar's title comes from the view model, the screen's `appBar` is a small `PreferredSizeWidget` in the same file that selects it and returns a `ZenAppBar` (see `HistoryAppBar`). Screens adapt to the device with `OrientationBuilder` (a `Column` in portrait, a `Row` in landscape) and size circular elements with `LayoutBuilder`.

## Navigation

Navigation uses **named routes**. Each screen has a `static const String routeName`, every route is registered in `routes` in `main.dart`, and screens are opened with `Navigator.pushNamed(context, SomeScreen.routeName)`. Data that a screen needs at start is passed as a `Map` in `arguments` and read with `ModalRoute.of(context)!.settings.arguments` (see `MeditationSessionScreen`). Never write a route as a string literal. A menu uses the `routeName` constants as its item values (see the Home menu).

The app's `home` is `AppHome` (in `main.dart`), which watches `UserPreferences` and shows `ZenLoadingScreen` until `prefsLoaded` is true, then `HomeScreen`. When `hasLoadProblem` is set, it shows a `SnackBar` once through the app's root `ScaffoldMessenger`, so the message also appears when a notification opened a screen on top of Home.

`MaterialApp.builder` wraps the navigator in `SaveFailureMessenger` (in `main.dart`), which lives as long as the app. In `initState` it subscribes to the `saveFailures` of every app-wide repository (so they are all created at start) and shows a `SnackBar` through the root `ScaffoldMessenger`, also when the screen that saved has closed, as after leaving a session. It shows at most one at a time: a failure while its message is on screen is dropped. A new app-wide repository that saves user changes mixes in `SaveFailureReporter` and gets a `listen(...)` line there.

**Notification taps.** A notification's payload is the task name of the alert that showed it, and `MainApp.routeForNotification(payload)` maps it to the route of the screen the tap opens, or to null when the tap only opens the app (today only the water reminder opens a screen: Water intake). The screen always opens with only Home below it:
- When a tap launched the app, `main()` passes the route to `MainApp` as `initialRoute`. The Navigator then pushes `/` (the `home`) and the route on top of it.
- While the app runs, `main()` listens to `NotificationService.taps` and calls `MainApp.openFromNotification(navigator, routeName)` with the app's `navigatorKey`. It opens the route with `pushNamedAndRemoveUntil(routeName, (r) => r.isFirst)`, which closes every screen above Home, unless the screen on top asks before it is left (see below).

**Screens that ask before they are left.** A screen that must not be left without confirmation (the meditation session, until it has run to its end) holds a `PopScope` with `canPop: false`, and asks with a `ZenConfirmDialog` in `onPopInvokedWithResult`. The back arrow (`ZenBackButton` calls `maybePop`) and the back gesture go through it. `MainApp.openFromNotification` finds the top route (`popUntil` with a predicate that holds at once, which pops nothing) and, when its `popDisposition` is `doNotPop`, sends `maybePop(routeName)` instead of navigating: a pop request whose result is a route name means "open this route, with only Home below it, once the user agrees". The screen does that with `pushNamedAndRemoveUntil` after "Leave", and returns to Home with `pop()` for a request without a route name. `Navigator.pop` and `pushNamedAndRemoveUntil` don't ask a `PopScope`, so the screen closes itself with them once the user agreed, and when its view model asks to close (Stop in the notification), also closing a dialog that is open.

`main.dart` is the only code that navigates without a `BuildContext`: screens use `Navigator` with their own context, and view models never navigate.

## Background tasks

The stand-up and water alerts run as periodic Android WorkManager tasks, through `BackgroundTaskService`:

- `main()` calls `WidgetsFlutterBinding.ensureInitialized()` and `BackgroundTaskService().initialize(callbackDispatcher)` before `runApp`.
- `callbackDispatcher` (`lib/background_task_handler.dart`) is a top-level function marked `@pragma('vm:entry-point')`. It runs in a **separate isolate that doesn't run `main()`**: there are no providers, no repository instances and no UI. It may only use services and static repository code, and it dispatches on the task name to the repository that owns the task (`StandUpAlertRepository.taskName` → `StandUpAlertRepository.handleBackgroundTask()`, `WaterAlertRepository.taskName` → `WaterAlertRepository.handleBackgroundTask()`). Each `handleBackgroundTask()` calls `PeriodicAlertRepository.runBackgroundCheck()` with its config, plus an optional `skipWhen` check (the water alert passes `WaterIntakeRepository.isGoalReached`). When `skipWhen` throws, the reminder is shown anyway.
- **Never request a permission in the background isolate**: it has no activity, and the request throws. Ask from the foreground, as `PeriodicAlertRepository.enable()` does.
- Whatever the task needs is read from `shared_preferences` when it fires, so a setting it reads (such as the active window, or the water intake and goal) changes without rescheduling. Settings that change the schedule itself (the interval) cancel the task and register it again.
- WorkManager decides when a periodic task runs: at least 15 minutes apart, delayed by Doze and battery optimisation, and (as configured) not while the battery is low.

Android build requirements: `flutter_local_notifications` needs core library desugaring and the `androidx.window` dependencies in `android/app/build.gradle.kts`. `android/gradle.properties` sets `android.builtInKotlin=false`, which needs `workmanager` 0.10.6 or later, so its Android plugin applies the Kotlin Gradle plugin itself. The build warns about that until the plugin moves to built-in Kotlin.

Custom notification sounds are Android raw resources in `android/app/src/main/res/raw/` (currently `water_drop.mp3`), not Flutter assets: the system plays them while the app may not be running. Only the plugin refers to them, by name, so release-build resource shrinking would remove them. List every sound in `res/raw/keep.xml` (`tools:keep`).

## Session in the background

A meditation session keeps running while the app is in the background or the screen is locked, through `audio_service`:

- `main()` calls `MediaSessionService.initialize()` before `runApp`. The plugin needs `MainActivity` to extend `AudioServiceActivity`, which caches the Flutter engine and shares it with the service, so the session (and the app's state) stays alive when the activity is gone.
- While a session is shown and playing, the plugin runs a `mediaPlayback` foreground service with a partial wake lock, so the CPU never sleeps and the session's timer (a `Stopwatch` on the monotonic clock, which doesn't count time asleep) and gong stay on time, also with the "None" sound. `androidStopForegroundOnPause` is false, so the service stays in the foreground while paused: Android 12+ doesn't let an app start a foreground service from the background, which an automatic resume after a phone call would need. `hide()` (end of the session, or `close()`) stops the service and releases the wake lock.
- `AndroidManifest.xml` declares the permissions `WAKE_LOCK`, `FOREGROUND_SERVICE` and `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, the plugin's `AudioService` service (with the `MediaBrowserService` intent filter) and its `MediaButtonReceiver` (for headset buttons).
- Only a session with a background sound takes the audio focus (when it plays) and listens to interruptions. The "None" sound leaves other apps' audio alone. `MeditationSessionViewModel` pauses on `interruptionBegan`, resumes on `interruptionEnded` only if the interruption paused it, and pauses for good on `outputLost`. The user pressing play or pause clears the automatic resume.
- Stop in the notification, or swiping the app away from the recent apps while paused, makes the view model leave the session at once (record the run, close the repository) and set `closeRequested`, after which the screen pops, without asking for confirmation, and closes the leave dialog if it is open.

## Design system

The design system is described in [DESIGN.md](DESIGN.md): principles, colors, typography, spacing, motion, icons, the signature look, every component and when to use it, screen patterns, accessibility rules, the checklist for a new component, proposals waiting for approval and the design's known deviations.

In code it is **`zen_ui`**, a local package in `packages/zen_ui`, in the spirit of `material_ui` and `cupertino_ui`. The app depends on it with `path: packages/zen_ui`, Widgetbook with `path: ../packages/zen_ui` (no pub workspace, so Widgetbook's plugins stay out of the app).

```
packages/zen_ui/
├── lib/zen_ui.dart            # The only import: package:zen_ui/zen_ui.dart
├── lib/src/foundation/        # ZenSpacing, ZenRadii, ZenMotion, ZenSizes, ZenOpacity (static const)
├── lib/src/theme/             # ZenColors, ZenTypography, ZenThemeData (a ThemeExtension), ZenTheme
├── lib/src/components/        # One Zen* widget per file, including the building blocks ZenRingedCircle, ZenRingedPill and ZenPressable
├── assets/fonts/              # Nunito Regular, Italic and Bold
├── skills/zen-ui-usage/       # Agent skill for apps that use zen_ui
└── test/                      # Widget tests, and golden tests in test/goldens/
```

- `main.dart` sets `theme: ZenTheme.materialTheme()`. Screens read colors and type roles with `ZenTheme.of(context)`, use the `Zen*` constants for every other value, and build their layout from the components without restyling them.
- **Boundary.** `zen_ui` depends on `flutter`, `material_ui` and `confetti` (for `ZenConfetti`) only, and never imports the app: no domain enums, repositories or English strings (labels are parameters). Widgets that belong to one feature stay in that feature's `widgets/` folder, built from `zen_ui` parts, such as `WaterIntakeView` and `WaterPainter` in `lib/ui/water_intake/widgets/`.
- **Font.** Nunito is declared in the package's pubspec, so it is registered as `packages/zen_ui/Nunito`. The type roles and the theme set `package: 'zen_ui'`, so never write `fontFamily: 'Nunito'` yourself.
- **Lints.** The package uses the app's rules plus `public_member_api_docs`: every public member has a doc comment.
- **Agent skill.** `skills/zen-ui-usage/SKILL.md` teaches agents to use the package. Install it in the app with `dart run skills@ get zen_ui` (into `.claude/skills` and `.agents/skills`, both ignored by git), and run that again after the skill changes. Check it with `dart run skills_lint@ -d packages/zen_ui/skills`.

## Widgetbook

Widgetbook shows every `zen_ui` component with live knobs, plus the colors, type roles and spacing, the feature widgets built from them, and the proposals that wait for approval. It is a separate Flutter project in `widgetbook/` that depends on `zen_ui` through `path: ../packages/zen_ui` and on the app through `path: ../` (for the domain enums, the avatar images and the feature widgets), so Widgetbook and its plugins never become part of the app. **Don't add it as a dev dependency of the app**: Android release builds fail when a dev dependency brings in a plugin.

Widgetbook itself still uses the framework's `package:flutter/material.dart`, so don't use `Widgetbook.material`, `materialAppBuilder` or `MaterialThemeAddon`: their `ThemeData` is a different class from `material_ui`'s. `widgetbook/lib/main.dart` wraps the use cases in `material_ui`'s `MaterialApp` and `Theme` instead, with `ZenTheme.materialTheme()` as the only theme. The font needs no extra setup, because it comes from `zen_ui` in the app and in Widgetbook alike. The app's avatar images are bundled under `packages/meditate_app/`, so use cases load them with `AssetImage(path, package: 'meditate_app')`.

- `widgetbook/lib/foundations.dart`: colors, type roles and spacing.
- `widgetbook/lib/components.dart`: one `WidgetbookComponent` per `zen_ui` component. Add new components here.
- `widgetbook/lib/feature_widgets.dart`: widgets that belong to one feature of the app, such as `WaterIntakeView`.
- `widgetbook/lib/proposed.dart`: mock-ups of new components and looks that DESIGN.md lists as *Proposed*, for the developer's review, built with its `ProposalPage` and `ProposalCompare` widgets. They move into `zen_ui` only after approval (see the flow in AGENTS.md and DESIGN.md › Proposed). The Proposed folder is hidden while the list is empty.

A dialog or picker in a use case must open with `useRootNavigator: false`. The root navigator is Widgetbook's own app, built on `package:flutter/material.dart`, so it has no `material_ui` localizations, and the dialog fails with "No MaterialLocalizations found". The app itself has one `material_ui` app, so it doesn't need this.

What a component's use cases must show is described in the [Widgetbook chapter of DESIGN.md](DESIGN.md#widgetbook).

Run the catalogue with:

```bash
cd widgetbook
flutter run -d chrome
```

## Testing

`test/` mirrors `lib/`. Run the tests with `flutter test`, in the app root and in `packages/zen_ui`.

| Test | Covers |
|---|---|
| `test/data/repositories/user_preferences_test.dart` | Loading and saving through the prefs service; each preference falls back to its default on its own (failed read, unknown id, unlisted water goal), `hasLoadProblem` and `loadProblemShown()`, and loading never writes back; a failed save reported on `saveFailures` while the change still applies |
| `test/data/repositories/water_intake_repository_test.dart` | Adding and subtracting, persistence across instances, daily reset, clock and time-zone changes (continuing a saved day, never overwriting one, a + during a day switch), `dateKey` format, `isGoalReached`; the history: every change saved as the day's total, the stored day saved at start before the reset, the ml per day of a week, the current intake shown when saving failed, null for a week that can't be read, the first day with water; load problems (today's total from the history when the stored intake can't be read, `loadFailed` when neither reads, cleared by a later day switch); save failures (a + or − or a volume reported, the day switch not) |
| `test/data/repositories/meditation_session_repository_test.dart` | Sound, gong, screen-awake and vibration calls, including the "None" sound (which still sounds the gong); the media session (shown on open with its texts, play and pause with the position, hidden after the gong and on close, nothing shown when closed while opening), the notification's buttons and the focus events reported as commands, nothing after close, the audio focus taken and given back only for a sound with audio |
| `test/ui/home/home_view_model_test.dart` | Values from preferences, session arguments, notifying when preferences change, the alert badges and tooltips following the stand-up and water alerts |
| `test/ui/meditation_session/meditation_session_view_model_test.dart` | Automatic start, counting, pause and resume, no drift when ticks fire late (time measured, part of a second kept over a pause, no double counting on a quick pause and play, ending on time with the full duration), the play button's label, end of session (the gong sounding only at the end, again after Start again), the completion view (only at the end, its title with and without a name and its summary, Start again starting a new run, nothing more recorded when leaving from it), leaving early, asking before leaving (`confirmsLeaving` until the end, again after Start again, and the dialog's texts: too short to be saved, "1 minute", whole minutes measured between ticks), recording the session in the history (full duration at the end, the time passed when leaving, nothing under a minute, paused time left out, once per run); outside the screen: the notification's title and subtitle (without "None"), play and pause passed on with the position, pause and play from the notification, play after the end starting again, Stop leaving the session at once (recorded once, closed once), swiping away closing only a paused session, an interruption pausing and resuming, no automatic resume after the user paused or pressed pause and play, or after the output was lost, "None" running on through an interruption, nothing starting after leaving |
| `test/ui/meditation_session/meditation_session_screen_test.dart` | The ring giving way to the completion view at the end and coming back on Start again, the confetti active only in the completion view, the end announced as a live region, no fade with animations off, the completion view fitting under the avatar in portrait and in landscape at 1× and 2× text, Stop in the notification closing the screen and recording the run; leaving: the back arrow and the back gesture asking first (with the time so far, the session running on meanwhile), Keep meditating staying, Leave returning to Home and recording the run, no question from the completion view, Stop in the notification closing the dialog and the screen, a water reminder asking first and opening Water intake with only Home below it on Leave, staying on Keep meditating, and opening at once after the end |
| `test/data/repositories/meditation_history_repository_test.dart` | `weekStart` and `addDays` (Sunday, year boundary, daylight saving), the 1-minute minimum, notifying only after a save, a failed save reported on `saveFailures` (and nothing for a saved or too short session), minutes per day grouped by start date, the week's bounds, null for a week that can't be read, `firstSessionStart` |
| `test/ui/history/history_view_model_test.dart` | Opening on meditation and the current week, minutes and total (rounded, "1 minute"), screen-reader labels with "today", today highlighted only with minutes and only in the current week, the previous and next limits, only the last requested week shown, week labels with the year, reloading on a new session, no listening after dispose, a week that can't be read (zeros with a note, which goes once a week reads); hydration: ml per day, total in litres, title and axis, labels in millilitres, the title changing before the week loads, the first day with water as the limit, the week kept when switching habits, reloading only for the habit shown |
| `test/ui/history/history_screen_test.dart` | The screen (with the habit dropdown) fits in portrait and landscape at 1× and 2× text, also with the note of a week that can't be read, the chart keeps at least its default height in portrait and fills the space otherwise, today highlighted, › and ‹ disabled, choosing Hydration changing the title, the total and the axis |
| `test/ui/water_intake/water_intake_view_model_test.dart` | Loaded only once the intake and the preferences have loaded, the note for water that couldn't be loaded, goal from preferences, progress above 1, notifications |
| `test/ui/pick_avatar/pick_avatar_view_model_test.dart` | Selecting and saving an avatar, notifying only on change |
| `test/ui/water_intake/water_intake_view_test.dart` | Rendering, semantics label, animation to a new level, `percentageFor` |
| `test/data/repositories/stand_up_alert_repository_test.dart` | The shared `PeriodicAlertRepository` behaviour, through the stand-up alert: defaults and fallbacks, `loadFailed` when the settings can't be read, a failed save of the interval or window reported on `saveFailures`, turning on and off with and without notification permission, rescheduling on an interval change, ignoring another alert's interval, window validation, `timeKey`/`parseTime`/`isWithinWindow`, the background task inside and outside the window (default sound, the task name as payload) |
| `test/data/repositories/water_alert_repository_test.dart` | What the water alert does differently: its defaults, keys and task next to the stand-up alert, the `water_drop` sound, its task name as payload, and skipping the reminder once today's goal is reached |
| `test/data/services/notification_service_test.dart` | The payload passed to the plugin, `launchPayload` (launched from a notification or not, failure), taps reported on `taps` (without payload skipped), also after another instance initialized the plugin again (with a fake plugin) |
| `test/main_test.dart` | `MainApp.routeForNotification`: the water reminder opens Water intake, other payloads only open the app; `MainApp.openFromNotification`: closing the screens above Home, and asking a screen that guards leaving with the route as the pop request's result; `AppHome`: the snack bar when a preference couldn't load, and none when all load; `SaveFailureMessenger`: one snack bar at a time for changes not saved (and again once it has gone), the session message, nothing when saving works |
| `test/ui/periodic_alert/periodic_alert_view_model_test.dart` | Labels (including the alert name), the note for settings that couldn't be loaded, toggling, refused permission, ignoring a second tap, window validation, notifying |

The `zen_ui` package has its own tests in `packages/zen_ui/test/`:

| Test | Covers |
|---|---|
| `theme/zen_theme_test.dart` | `ZenTheme.of` and its fallback, what `materialTheme` sets (canvas, Nunito, flat app bars, snack bars, menus, time picker, dialogs), type roles in ink and only Regular or Bold, `lerp` |
| `components/zen_ringed_test.dart` | Ring width rule, gradient, borders and the selected state of `ZenRingedCircle` and `ZenRingedPill` |
| `components/zen_toggle_circle_test.dart` | Label, tap, semantics (button with toggled state and tap action), small sizes |
| `components/zen_badge_test.dart` | Dot shown only while visible, its size and position inside the child's top-right corner, `attention` color |
| `components/zen_controls_test.dart` | Round button (whole circle tappable, label, size and icon caps), chip, time field, typed dropdown, avatar (plain and in a picker), progress ring |
| `components/zen_states_test.dart` | Disabled (40%, no taps, announced), pressed overlay while a finger is down, keyboard focus (doubled border without a size change, canvas also on a selected control and red in error, Enter activates, never shown after a touch), error (red inner border, green ring, error text announced), the chip's 48-tall tap area, the hint at 70% |
| `components/zen_app_bar_test.dart` | App bar title, back button that pops with the "Back" tooltip, flat on the canvas; icon button tooltip and badge, disabled at 40% without `onPressed` |
| `components/zen_bar_chart_test.dart` | Bar heights on the axis, round axis steps without 0, bars square on one baseline, the minimum bar height, bar width rule, empty bars and chart, the highlighted bar in ink, labels that shrink together, one semantics node per bar, rising and jumping without animations |
| `components/zen_confirm_dialog_test.dart` | Title, message and actions (cancel first), `show` returning true on confirm and false on cancel, beside the dialog or back, the look (menu surface, flat, canvas border, type roles, at most 400 wide), named after its title for screen readers, long labels stacking with cancel on top |
| `components/zen_confetti_test.dart` | Playing only when `active` turns true (also at the start, once while it stays true), nothing drawn and no burst saved with animations off, the burst's look (explosive, no loop, oval particles and their sizes, top centre), colourful by default and other colours passed on, taps going through, left out of semantics |
| `goldens/zen_goldens_test.dart` | Golden images of every component (the bar chart and the confirm dialog included) except `ZenConfetti`, whose particles are random and move by the wall clock, of the disabled, pressed, focus and error states, and of the type roles, with the real font (tag `golden`) |

Patterns used in the tests:
- Fake the storage with `SharedPreferences.setMockInitialValues({...})` in `setUp`, using the keys from `SharedPrefsService`, or inject a `FakeSharedPrefsService` (`test/data/services/fake_shared_prefs_service.dart`): it keeps the values in a map and throws on every read while `failReads` is true, or on the reads of the keys in `failingKeys`, and on every write while `failWrites` is true (which can change during a test).
- Fake the device services with the fakes in `test/data/services/fake_device_services.dart`. They record their calls instead of playing sound, keeping the screen on, vibrating, showing notifications (with their `sound`), showing the media session or taking the audio focus, or scheduling tasks. Add a `MediaCommand` to `FakeMediaSessionService.commandsController` to simulate a button in the notification, and an `AudioFocusEvent` to `FakeAudioFocusService.eventsController` to simulate a phone call or unplugged headphones. Set `FakeNotificationService.permissionGranted` to simulate a refused permission, `launchPayloadValue` for the notification that launched the app, and add a payload to `tapsController` to simulate a tap. Read `FakeBackgroundTaskService.scheduled` for the scheduled tasks.
- Fake the database with `FakeDatabaseService` (`test/data/services/fake_database_service.dart`): it keeps the sessions and the water days (`waterDays`, date → ml) in memory, records the queried ranges in `queries`, and throws on every call while `failing` is true, or only on writes while `failWrites` is true. Subclass it to hold results back and test the order of loads (see `GatedDatabaseService` in `history_view_model_test.dart`). Give every `WaterIntakeRepository` in a test a `FakeDatabaseService`.
- `DatabaseService` itself has no unit test: `sqflite` needs a device, and `sqflite_common_ffi` (SQLite on the desktop) isn't used, because it brings in `sqlite3` with a native build hook. Check database changes on a device.
- Wait for loading before asserting: `await repository.ready`, or loop until `userPreferences.prefsLoaded` is true.
- Count `saveFailures` events with `repository.saveFailures.listen(...)`, then `await pumpEventQueue()` before asserting: the `UserPreferences` setters save without waiting, and broadcast events arrive asynchronously.
- Inject a fixed clock (`now: () => DateTime(...)`) to test date-dependent behaviour.
- Measure elapsed time with a `Stopwatch` (monotonic), not by counting timer ticks: timers fire late and the delays add up. Inject the stopwatch so tests can drive it (`MeditationSessionViewModel` takes `stopwatch:`, defaulting to `Stopwatch.new`).
- Test timers with `testWidgets`, which runs on fake time, so `await tester.pump(const Duration(seconds: 3))` moves a timer forward without waiting (see `meditation_session_view_model_test.dart`). Pass `stopwatch: tester.binding.clock.stopwatch` so an injected stopwatch reads the same fake clock, and simulate a busy app with `(tester.binding as AutomatedTestWidgetsFlutterBinding).elapseBlocking(...)` followed by `tester.pump(Duration.zero)` (a `pump()` without a duration doesn't fire overdue timers).
- In code that a `testWidgets` test awaits without pumping (such as a view model's `dispose()`), don't `await` a `StreamSubscription.cancel()` or a broadcast `StreamController.close()`: their futures complete outside the fake-async zone, and the test hangs. Nothing needs to wait for them (see `MeditationSessionRepository.close()`).
- A screen that shows `ZenConfetti` never settles while the confetti moves (it runs on the wall clock), so don't use `pumpAndSettle` there: pump the durations you need (see `meditation_session_screen_test.dart`).
- In `zen_ui`, wrap a component in `zenHost(...)` from `test/helpers.dart` (the Zen theme on the canvas), and use `transparentImage` when a component needs an image.
- Golden tests depend on the platform's text rendering, so they are made on macOS. They load Nunito and the Material icons with `loadZenFonts()`. After an intended visual change, run `flutter test --update-goldens test/goldens` in `packages/zen_ui` and review the new images before committing them. Skip them elsewhere with `--exclude-tags golden`.

## Code style and naming

- **Lints:** `flutter_lints` plus a strict rule set in `analysis_options.yaml`, e.g. `prefer_single_quotes`, `prefer_final_locals`, `always_put_control_body_on_new_line`, `unawaited_futures`, `avoid_dynamic_calls` and `sort_pub_dependencies`. Run `flutter analyze` before committing.
- **Files:** `snake_case.dart`. Screens are `<feature>_screen.dart`, view models are `<feature>_view_model.dart`.
- **Classes:** `<Feature>Screen` and `<Feature>ViewModel`. Sub-widgets of a screen stay in the screen's file.
- **Routes:** kebab-case paths in `routeName`, e.g. `/water-intake`.
- **Storage keys:** `UPPER_SNAKE_CASE` constants in `SharedPrefsService`. The stored string is `snake_case`, with a unit suffix where it applies (e.g. `water_goal_ml`).
- **Database tables and columns:** `UPPER_SNAKE_CASE` constants in `DatabaseService` (`MEDITATION_SESSIONS_TABLE`, `DURATION_SECONDS_COLUMN`). The names are `snake_case`, tables in the plural, columns with a unit suffix where it applies (e.g. `duration_seconds`).
- **User-action handlers:** named after the control and the event, e.g. `addButtonPressed()`, `nameTextFieldOnChanged()`, `waterGoalSelected()`.

## Adding a feature

1. Add any new options as an enum in `lib/domain/models` with a stable `id` (and a fallback for missing values).
2. Add storage keys to `SharedPrefsService` (or, for a growing list of records such as a history, a table in `DatabaseService`, with a `DATABASE_VERSION` bump and an `onUpgrade` for existing databases), and the state to an existing repository or a new one. Register a new repository in the `MultiProvider` in `main.dart`.
3. Create `lib/ui/<feature>/view_model/<feature>_view_model.dart` and `lib/ui/<feature>/widgets/<feature>_screen.dart` with a `routeName`, then register the route in `main.dart`.
4. Build the layout from the `zen_ui` components, following the screen patterns in [DESIGN.md](DESIGN.md). A new reusable component goes in `packages/zen_ui` and in `widgetbook/lib/components.dart` (see "Building a new component" in DESIGN.md); a widget that only this feature uses stays in its `widgets/` folder.
5. Add tests under the mirrored path in `test/`.
6. Update [PRD.md](PRD.md), [CHANGELOG.md](CHANGELOG.md), this document if the structure or a convention changed, [DESIGN.md](DESIGN.md) if a design token, widget or screen pattern changed, and the Screens chapter in the README for a new screen.

## Known deviations

None at the moment: the code follows the conventions above.

When code has to break a convention, list it here with the reason, so it isn't copied into new code. Remove the item once the code follows the convention again.
