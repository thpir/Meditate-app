# Architecture

How the Meditate App's code is organised, and the conventions to follow when changing it. For *what* the app does, see [PRD.md](PRD.md). For the screens and how to download the app, see [README.md](README.md).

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
| UI framework | Flutter (Dart SDK `^3.7.2`) with [`material_ui`](https://pub.dev/packages/material_ui) instead of `package:flutter/material.dart` |
| State management | `provider` |
| Persistence | `shared_preferences` |
| Audio playback | `just_audio` |
| Keep the screen awake during a session | `keep_screen_on` (wrapped in `ScreenWakeService`) |
| End-of-session vibration | `vibration` (wrapped in `VibrationService`) |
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
├── main.dart                  # Background-task setup, providers, theme and named routes
├── background_task_handler.dart # callbackDispatcher: entry point of the background isolate
├── data/
│   ├── services/              # Thin wrappers around plugins (SharedPrefsService, AudioService, NotificationService, …)
│   └── repositories/          # State + persistence (UserPreferences, WaterIntakeRepository, PeriodicAlertRepository and its subclasses, MeditationSessionRepository)
├── domain/
│   └── models/                # Enums describing the app's options (Avatar, MeditationDuration, WaterGoal, …)
└── ui/
    ├── core/
    │   ├── theme/             # AppColors and AppTheme
    │   └── ui/                # Reusable design-system widgets
    ├── <feature>/             # One folder per screen: home, water_intake, user_settings, …
    │   ├── view_model/        # <feature>_view_model.dart
    │   └── widgets/           # <feature>_screen.dart (+ the screen's private sub-widgets)
    └── periodic_alert/        # Shared view model and screen of the stand-up and water alerts (no route)
test/                          # Mirrors lib/
widgetbook/                    # Separate Flutter project: Widgetbook catalogue of the design system
assets/                        # Bundled with the app: audio/, images/, fonts/, launcher_icons/
source_images/, source_sounds/ # Design sources (moodboard, mock-ups, SVGs, WAVs). Not bundled.
screenshots/                   # Images used in the README. Not bundled.
```

### Features

| Folder (`lib/ui/…`) | Screen | Route | View model | Uses |
|---|---|---|---|---|
| `home/` | `HomeScreen` | `/home` (also `home:`) | `HomeViewModel` | `UserPreferences`, `StandUpAlertRepository`, `WaterAlertRepository` |
| `meditation_session/` | `MeditationSessionScreen` | `/meditation-session` | `MeditationSessionViewModel` | `UserPreferences`, `MeditationSessionRepository` |
| `water_intake/` | `WaterIntakeScreen` | `/water-intake` | `WaterIntakeViewModel` | `UserPreferences`, `WaterIntakeRepository` |
| `stand_up_alert/` | `StandUpAlertScreen` | `/stand-up-alert` | `PeriodicAlertViewModel` (from `periodic_alert/`) | `StandUpAlertRepository` |
| `water_alert/` | `WaterAlertScreen` (opened from Water intake) | `/water-alert` | `PeriodicAlertViewModel` (from `periodic_alert/`) | `WaterAlertRepository` |
| `user_settings/` | `UserSettingsScreen` | `/user-settings` | `UserSettingsViewModel` | `UserPreferences` |
| `pick_avatar/` | `PickAvatarScreen` | `/pick-avatar` | `PickAvatarViewModel` | `UserPreferences` |

When several screens differ only in their data and texts, they share one view model and one screen widget in a folder without a route of their own. `periodic_alert/` holds `PeriodicAlertViewModel` and `PeriodicAlertScreen`. `StandUpAlertScreen` and `WaterAlertScreen` keep their own folder and `routeName`, and only return a `PeriodicAlertScreen` with their repository, title, icon and alert name.

## Layers

### Services

**Services** (`lib/data/services`) wrap a plugin and nothing more: no state, no business rules. Every call is wrapped in a `try`/`catch` that logs through `LoggingService`. `SharedPrefsService` then rethrows, so the repository can fall back to defaults. The device services (`AudioService`, `ScreenWakeService`, `VibrationService`, `NotificationService` and `BackgroundTaskService`) carry on silently instead, so a device feature that fails never blocks a session or the app. Storage keys live in `SharedPrefsService` as `static const` strings in `UPPER_SNAKE_CASE`.

| Service | Wraps | Notes |
|---|---|---|
| `SharedPrefsService` | `shared_preferences` | `getString` returns `''` and `getInt` returns `0` for a missing key. Holds all storage keys. |
| `AudioService` | `just_audio` | Loads a bundled asset and loops it (`LoopMode.all`). One instance per session. |
| `ScreenWakeService` | `keep_screen_on` | `turnOn()` keeps the screen awake, `turnOff()` restores the normal timeout. |
| `VibrationService` | `vibration` | `vibrate(pattern)` does nothing on a device without a vibrator. |
| `NotificationService` | `flutter_local_notifications` | Initializes the plugin on first use. `requestPermission()` asks for `POST_NOTIFICATIONS` (Android 13+) and returns `false` on refusal or error; only call it from the foreground. `show(...)` creates the channel on first use. Its optional `sound` is the name of an Android raw resource in `android/app/src/main/res/raw/` (without extension); a channel keeps the sound it was created with, so a new sound needs a new channel id. |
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
  ],
  child: MaterialApp(...),
)
```

| Repository | Owns | Storage keys |
|---|---|---|
| `UserPreferences` | Name, avatar, meditation duration and sound, daily water goal | `NAME_KEY`, `AVATAR_KEY`, `DURATION_KEY`, `SOUND_KEY`, `WATER_GOAL_KEY` |
| `WaterIntakeRepository` | Today's intake, the date it belongs to, the selected volume. Resets the intake when the date is no longer today (`refreshDay()`). The static `isGoalReached(prefsService, now)` reads the stored intake and goal for the background isolate. | `WATER_INTAKE_KEY`, `WATER_INTAKE_DATE_KEY`, `WATER_VOLUME_KEY` |
| `PeriodicAlertRepository` (abstract) | The behaviour of a periodic alert, described by a `PeriodicAlertConfig` (task name, notification and channel, sound, storage keys, intervals and defaults): interval, active time window (stored as `HH:mm`) and whether it is on. "On" isn't stored: it is whether the background task is scheduled (`isScheduled`). `enable()` asks for notification permission and schedules the periodic task, `disable()` cancels it, and changing the interval while on schedules it again. Holds the static helpers `timeKey()`, `parseTime()`, `isWithinWindow()` and `runBackgroundCheck(config, skipWhen:)`, which the subclasses' `handleBackgroundTask()` call (see [Background tasks](#background-tasks)). | The keys in the config |
| `StandUpAlertRepository` | The stand-up alert: a `PeriodicAlertRepository` with its `static const config` (default notification sound) and `taskName`. | `STAND_UP_INTERVAL_KEY`, `STAND_UP_START_KEY`, `STAND_UP_END_KEY` |
| `WaterAlertRepository` | The water alert: a `PeriodicAlertRepository` with the `water_drop` sound. Its `handleBackgroundTask()` skips the reminder once today's goal is reached (`skipWhen: WaterIntakeRepository.isGoalReached`). | `WATER_ALERT_INTERVAL_KEY`, `WATER_ALERT_START_KEY`, `WATER_ALERT_END_KEY` |
| `MeditationSessionRepository` | The device side of one session: plays its sound, keeps the screen awake and vibrates at the end (`open()`, `play()`, `pause()`, `stop()`, `signalEnd()`, `close()`). Skips the audio for the "None" sound. | None |

`MeditationSessionRepository` is **session-scoped**: `MeditationSessionScreen` creates one per session and passes it to the view model, which closes it in `dispose()`. That way a session that is still closing can never stop the next one's sound. It holds no state the UI watches, so it isn't a `ChangeNotifier`.

Every repository takes its dependencies as optional constructor parameters, so tests can inject fakes: `UserPreferences` and `WaterIntakeRepository` take a `prefsService` (and `WaterIntakeRepository` a `now` clock), the alert repositories (`StandUpAlertRepository`, `WaterAlertRepository`) take a `prefsService`, `notificationService` and `backgroundTaskService`, and `MeditationSessionRepository` takes its three services. A repository can also expose a `ready` future that completes once loading is done (see `WaterIntakeRepository`).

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

Both interval enums implement the `AlertInterval` interface (`id`, `label`, `minutes`, `duration`), so the shared alert code can work with either. Look values up in such a list with a loop, not `firstWhere(orElse:)`: at runtime the list is a `List<StandUpInterval>` (for example), and an `orElse` that returns an `AlertInterval` throws a `TypeError`.

A time of day is stored as an `HH:mm` string (see `PeriodicAlertRepository.timeKey()`), not as minutes: `0` would be both "missing" and midnight, while `''` can only mean "missing".

### View models

**View models** (`lib/ui/<feature>/view_model`) extend `ChangeNotifier` and are created **per screen**. They receive the repositories they need through their constructor and expose:
- getters with display-ready values (e.g. `amountLabel`, `progress`)
- setters or methods for user actions, named after the event (e.g. `addButtonPressed()`, `nameTextFieldOnChanged()`)
- UI-only objects such as a `TextEditingController`, which they dispose in `dispose()`

View models never receive a `BuildContext` and never navigate. When a user action opens another screen, the screen calls `Navigator` and takes the arguments from its view model (see `HomeViewModel.sessionArguments`).

When repository data can change while the screen is open, the view model listens to the repository and re-notifies, so the screen updates (see `WaterIntakeViewModel`, and `HomeViewModel`, which stays open below User settings, Pick an avatar and the alert screens). Remove those listeners in `dispose()`. When a setter changes repository data that the screen reads through the view model, the view model calls `notifyListeners()` itself (see `PickAvatarViewModel`). App-lifecycle hooks belong in the view model too, e.g. `WaterIntakeViewModel` uses an `AppLifecycleListener` to call `refreshDay()` on resume.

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

Always get repositories with `listen: false`: the view model listens to them, so the screen itself never needs to rebuild. Inside the widgets, read data only through the view model, never from a repository directly. Use `context.watch<MyViewModel>()` to read values (the widget rebuilds when they change) and `context.read<MyViewModel>()` in callbacks. Use `context.select` when a widget only needs one value (see `WaterIntakeBody`). Screens adapt to the device with `OrientationBuilder` (a `Column` in portrait, a `Row` in landscape) and size circular elements with `LayoutBuilder`.

## Navigation

Navigation uses **named routes**. Each screen has a `static const String routeName`, every route is registered in `routes` in `main.dart`, and screens are opened with `Navigator.pushNamed(context, SomeScreen.routeName)`. Data that a screen needs at start is passed as a `Map` in `arguments` and read with `ModalRoute.of(context)!.settings.arguments` (see `MeditationSessionScreen`). Never write a route as a string literal. A menu uses the `routeName` constants as its item values (see the Home menu).

The app's `home` is a `Consumer<UserPreferences>` that shows `WaitingScreen` until `prefsLoaded` is true, then `HomeScreen`.

## Background tasks

The stand-up and water alerts run as periodic Android WorkManager tasks, through `BackgroundTaskService`:

- `main()` calls `WidgetsFlutterBinding.ensureInitialized()` and `BackgroundTaskService().initialize(callbackDispatcher)` before `runApp`.
- `callbackDispatcher` (`lib/background_task_handler.dart`) is a top-level function marked `@pragma('vm:entry-point')`. It runs in a **separate isolate that doesn't run `main()`**: there are no providers, no repository instances and no UI. It may only use services and static repository code, and it dispatches on the task name to the repository that owns the task (`StandUpAlertRepository.taskName` → `StandUpAlertRepository.handleBackgroundTask()`, `WaterAlertRepository.taskName` → `WaterAlertRepository.handleBackgroundTask()`). Each `handleBackgroundTask()` calls `PeriodicAlertRepository.runBackgroundCheck()` with its config, plus an optional `skipWhen` check (the water alert passes `WaterIntakeRepository.isGoalReached`). When `skipWhen` throws, the reminder is shown anyway.
- **Never request a permission in the background isolate**: it has no activity, and the request throws. Ask from the foreground, as `PeriodicAlertRepository.enable()` does.
- Whatever the task needs is read from `shared_preferences` when it fires, so a setting it reads (such as the active window, or the water intake and goal) changes without rescheduling. Settings that change the schedule itself (the interval) cancel the task and register it again.
- WorkManager decides when a periodic task runs: at least 15 minutes apart, delayed by Doze and battery optimisation, and (as configured) not while the battery is low.

Android build requirements: `flutter_local_notifications` needs core library desugaring and the `androidx.window` dependencies in `android/app/build.gradle.kts`. `android/gradle.properties` sets `android.builtInKotlin=false`, which needs `workmanager` 0.10.6 or later, so its Android plugin applies the Kotlin Gradle plugin itself. The build warns about that until the plugin moves to built-in Kotlin.

Custom notification sounds are Android raw resources in `android/app/src/main/res/raw/` (currently `water_drop.mp3`), not Flutter assets: the system plays them while the app may not be running. Only the plugin refers to them, by name, so release-build resource shrinking would remove them. List every sound in `res/raw/keep.xml` (`tools:keep`).

## Design system

- **Colors** come only from `AppColors` (`lib/ui/core/theme/app_colors.dart`). The font is **Nunito**, set in `AppTheme`.
- **Reusable widgets** live in `lib/ui/core/ui`: `RoundedButton`, `CustomDropdownMenu`, `CustomTextField`, `AvatarView`, `SelectedBadge`, `NotificationBadge` (small red dot inside the top-right corner of an icon, where it doesn't cover the icon, while something runs in the background, e.g. an alert that is on), `WaterIntakeView` (drawn by `WaterPainter`), `SelectableChip` (water volumes, alert intervals), `ToggleCircleButton` (large on/off circle; navy inside when on), `TimeField` (pill showing a time; the screen opens the time picker) and `WaitingScreen`. Reuse them before creating something new.
- **The signature look** is a light green (`tertiary`) outer ring or pill around an inner shape with a 1 px `primary` border and a `quaternary` → `tertiary` → `primary` gradient. Navy (`onPrimary`) is used for text and icons on the lavender (`primary`) background.

| `AppColors` | Hex | Used for |
|---|---|---|
| `primary` | `#ADB2D4` | Lavender screen background, inner borders |
| `secondary` | `#C7D9DD` | Wave crest line in `WaterPainter` |
| `tertiary` | `#D5E5D5` | Light green outer rings and pills |
| `quaternary` | `#EEF1DA` | Start of the gradient |
| `onPrimary` | `#24263D` | Navy text and icons |
| `menuBackground` | `#FFFFFF` | Popup menu on Home |
| `error` | `#FFDAD6` | Light background of things that need attention (not used yet) |
| `onError` | `#93000A` | Red for things that need attention, e.g. the `NotificationBadge` dot; text and icons on `error` |

## Widgetbook

Widgetbook shows every reusable widget with live knobs, plus the colors and typography. It is a separate Flutter project in `widgetbook/` that depends on the app through `path: ../`, so Widgetbook and its plugins never become part of the app. **Don't add it as a dev dependency of the app**: Android release builds fail when a dev dependency brings in a plugin.

Widgetbook itself still uses the framework's `package:flutter/material.dart`, so don't use `Widgetbook.material`, `materialAppBuilder` or `MaterialThemeAddon`: their `ThemeData` is a different class from `material_ui`'s. `widgetbook/lib/main.dart` wraps the use cases in `material_ui`'s `MaterialApp` and `Theme` instead. It also re-registers the Nunito font and remaps `assets/…` paths, because a dependency's assets are bundled under `packages/meditate_app/`.

- `widgetbook/lib/foundations.dart`: colors and typography.
- `widgetbook/lib/components.dart`: one `WidgetbookComponent` per design-system widget. Add new widgets here.

Run the catalogue with:

```bash
cd widgetbook
flutter run -d chrome
```

## Testing

`test/` mirrors `lib/`. Run the tests with `flutter test`.

| Test | Covers |
|---|---|
| `test/data/repositories/user_preferences_test.dart` | Loading and saving through the prefs service, fallback to defaults |
| `test/data/repositories/water_intake_repository_test.dart` | Adding and subtracting, persistence across instances, daily reset, `dateKey` format, `isGoalReached` |
| `test/data/repositories/meditation_session_repository_test.dart` | Sound, screen-awake and vibration calls, including the "None" sound |
| `test/ui/home/home_view_model_test.dart` | Values from preferences, session arguments, notifying when preferences change, the alert badges and tooltips following the stand-up and water alerts |
| `test/ui/meditation_session/meditation_session_view_model_test.dart` | Automatic start, counting, pause and resume, end of session, leaving early |
| `test/ui/water_intake/water_intake_view_model_test.dart` | Goal from preferences, progress above 1, notifications |
| `test/ui/pick_avatar/pick_avatar_view_model_test.dart` | Selecting and saving an avatar, notifying only on change |
| `test/ui/core/water_intake_view_test.dart` | Rendering, semantics label, animation to a new level, `percentageFor` |
| `test/data/repositories/stand_up_alert_repository_test.dart` | The shared `PeriodicAlertRepository` behaviour, through the stand-up alert: defaults and fallbacks, turning on and off with and without notification permission, rescheduling on an interval change, ignoring another alert's interval, window validation, `timeKey`/`parseTime`/`isWithinWindow`, the background task inside and outside the window (default sound) |
| `test/data/repositories/water_alert_repository_test.dart` | What the water alert does differently: its defaults, keys and task next to the stand-up alert, the `water_drop` sound, and skipping the reminder once today's goal is reached |
| `test/ui/periodic_alert/periodic_alert_view_model_test.dart` | Labels (including the alert name), toggling, refused permission, ignoring a second tap, window validation, notifying |
| `test/ui/core/toggle_circle_button_test.dart` | Label, tap, semantics (button with toggled state), small sizes |
| `test/ui/core/notification_badge_test.dart` | Dot shown only while visible, its size and position inside the child's top-right corner, `onError` color |

Patterns used in the tests:
- Fake the storage with `SharedPreferences.setMockInitialValues({...})` in `setUp`, using the keys from `SharedPrefsService`, or inject a fake `prefsService` (see `user_preferences_test.dart`).
- Fake the device services with the fakes in `test/data/services/fake_device_services.dart`. They record their calls instead of playing sound, keeping the screen on, vibrating, showing notifications (with their `sound`) or scheduling tasks. Set `FakeNotificationService.permissionGranted` to simulate a refused permission, and read `FakeBackgroundTaskService.scheduled` for the scheduled tasks.
- Wait for loading before asserting: `await repository.ready`, or loop until `userPreferences.prefsLoaded` is true.
- Inject a fixed clock (`now: () => DateTime(...)`) to test date-dependent behaviour.
- Test timers with `testWidgets`, which runs on fake time, so `await tester.pump(const Duration(seconds: 3))` moves a timer forward without waiting (see `meditation_session_view_model_test.dart`).

## Code style and naming

- **Lints:** `flutter_lints` plus a strict rule set in `analysis_options.yaml`, e.g. `prefer_single_quotes`, `prefer_final_locals`, `always_put_control_body_on_new_line`, `unawaited_futures`, `avoid_dynamic_calls` and `sort_pub_dependencies`. Run `flutter analyze` before committing.
- **Files:** `snake_case.dart`. Screens are `<feature>_screen.dart`, view models are `<feature>_view_model.dart`.
- **Classes:** `<Feature>Screen` and `<Feature>ViewModel`. Sub-widgets of a screen stay in the screen's file.
- **Routes:** kebab-case paths in `routeName`, e.g. `/water-intake`.
- **Storage keys:** `UPPER_SNAKE_CASE` constants in `SharedPrefsService`. The stored string is `snake_case`, with a unit suffix where it applies (e.g. `water_goal_ml`).
- **User-action handlers:** named after the control and the event, e.g. `addButtonPressed()`, `nameTextFieldOnChanged()`, `waterGoalSelected()`.

## Adding a feature

1. Add any new options as an enum in `lib/domain/models` with a stable `id` (and a fallback for missing values).
2. Add storage keys to `SharedPrefsService`, and the state to an existing repository or a new one. Register a new repository in the `MultiProvider` in `main.dart`.
3. Create `lib/ui/<feature>/view_model/<feature>_view_model.dart` and `lib/ui/<feature>/widgets/<feature>_screen.dart` with a `routeName`, then register the route in `main.dart`.
4. Build the layout from the widgets in `lib/ui/core/ui`. A new reusable widget goes in that folder and in `widgetbook/lib/components.dart`.
5. Add tests under the mirrored path in `test/`.
6. Update [PRD.md](PRD.md), [CHANGELOG.md](CHANGELOG.md), this document if the structure or a convention changed, and the Screens chapter in the README for a new screen.

## Known deviations

None at the moment: the code follows the conventions above.

When code has to break a convention, list it here with the reason, so it isn't copied into new code. Remove the item once the code follows the convention again.
