import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meditate_app/data/repositories/meditation_history_repository.dart';
import 'package:meditate_app/data/repositories/meditation_session_repository.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/services/audio_focus_service.dart';
import 'package:meditate_app/data/services/media_session_service.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';
import 'package:meditate_app/ui/meditation_session/view_model/meditation_session_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/services/fake_database_service.dart';
import '../../data/services/fake_device_services.dart';

// testWidgets runs on fake time, so tester.pump(duration) drives the timer
// without waiting. The view model's stopwatch reads the same fake clock.
void main() {
  late FakeAudioService audio;
  late FakeAudioService endSound;
  late FakeScreenWakeService screenWake;
  late FakeVibrationService vibration;
  late FakeDatabaseService database;
  late FakeMediaSessionService mediaSession;
  late FakeAudioFocusService audioFocus;

  /// The clock the view model reads when a run starts.
  var now = DateTime(2026, 12, 6, 8, 30);

  MeditationSessionViewModel createViewModel({
    UserPreferences? userPrefs,
    MeditationSound sound = MeditationSound.birds,
    MeditationDuration duration = MeditationDuration.min5,
  }) => MeditationSessionViewModel(
    userPrefs ?? UserPreferences(),
    MeditationSessionRepository(
      sound: sound,
      audioService: audio,
      endSoundService: endSound,
      screenWakeService: screenWake,
      vibrationService: vibration,
      mediaSessionService: mediaSession,
      audioFocusService: audioFocus,
    ),
    MeditationHistoryRepository(databaseService: database),
    duration: duration,
    now: () => now,
    stopwatch: TestWidgetsFlutterBinding.instance.clock.stopwatch,
  );

  /// Disposes [viewModel] and lets its pending timer tick run out.
  Future<void> disposeViewModel(
    WidgetTester tester,
    MeditationSessionViewModel viewModel,
  ) async {
    await viewModel.dispose();
    await tester.pump(const Duration(seconds: 1));
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    audio = FakeAudioService();
    endSound = FakeAudioService();
    screenWake = FakeScreenWakeService();
    vibration = FakeVibrationService();
    database = FakeDatabaseService();
    mediaSession = FakeMediaSessionService();
    audioFocus = FakeAudioFocusService();
    now = DateTime(2026, 12, 6, 8, 30);
  });

  testWidgets('starts by itself and counts up every second', (tester) async {
    final viewModel = createViewModel();
    await tester.pump();

    expect(screenWake.isOn, isTrue);
    expect(audio.calls, ['load assets/audio/birds.mp3', 'play']);
    expect(viewModel.isPlaying, isTrue);
    expect(viewModel.durationText, '05:00');

    await tester.pump(const Duration(seconds: 3));

    expect(viewModel.timePassed, '00:03');
    expect(viewModel.progress, 3 / 300);

    await disposeViewModel(tester, viewModel);
  });

  testWidgets('the play button pauses and resumes the timer and the sound', (
    tester,
  ) async {
    final viewModel = createViewModel();
    await tester.pump(const Duration(seconds: 2));

    viewModel.playButtonPressed();
    await tester.pump(const Duration(seconds: 5));

    expect(viewModel.isPlaying, isFalse);
    expect(viewModel.timePassed, '00:02');

    viewModel.playButtonPressed();
    await tester.pump(const Duration(seconds: 1));

    expect(viewModel.isPlaying, isTrue);
    expect(viewModel.timePassed, '00:03');
    expect(audio.calls, [
      'load assets/audio/birds.mp3',
      'play',
      'pause',
      'play',
    ]);

    await disposeViewModel(tester, viewModel);
  });

  testWidgets('measures real time, so ticks that fire late do not drift', (
    tester,
  ) async {
    final binding = tester.binding as AutomatedTestWidgetsFlutterBinding;
    final viewModel = createViewModel();
    await tester.pump(const Duration(seconds: 2));

    // The app is busy for 2.5 seconds, so the next tick fires late.
    binding.elapseBlocking(const Duration(milliseconds: 2500));
    await tester.pump(Duration.zero);

    expect(viewModel.timePassed, '00:04');

    await tester.pump(const Duration(milliseconds: 500));

    expect(viewModel.timePassed, '00:05');

    await disposeViewModel(tester, viewModel);
  });

  testWidgets('pausing keeps the part of a second that went by', (
    tester,
  ) async {
    final viewModel = createViewModel();
    await tester.pump(const Duration(milliseconds: 1600));
    viewModel.playButtonPressed();
    await tester.pump(const Duration(seconds: 5));

    viewModel.playButtonPressed();
    await tester.pump(const Duration(milliseconds: 400));

    expect(viewModel.timePassed, '00:02');

    await disposeViewModel(tester, viewModel);
  });

  testWidgets('pausing and playing quickly does not count twice', (
    tester,
  ) async {
    final viewModel = createViewModel();
    await tester.pump(const Duration(milliseconds: 500));
    viewModel.playButtonPressed();
    viewModel.playButtonPressed();
    await tester.pump(const Duration(seconds: 3));

    expect(viewModel.timePassed, '00:03');

    await disposeViewModel(tester, viewModel);
  });

  testWidgets('a session that falls behind ends on time with its duration', (
    tester,
  ) async {
    final binding = tester.binding as AutomatedTestWidgetsFlutterBinding;
    final viewModel = createViewModel();
    await tester.pump();

    binding.elapseBlocking(const Duration(minutes: 6));
    await tester.pump(const Duration(seconds: 1));

    expect(viewModel.isCompleted, isTrue);
    expect(database.sessions.single.duration, const Duration(minutes: 5));

    await disposeViewModel(tester, viewModel);
  });

  testWidgets('the play button is labelled with what it will do', (
    tester,
  ) async {
    final viewModel = createViewModel();
    await tester.pump();

    expect(viewModel.playButtonTooltip, 'Pause');

    viewModel.playButtonPressed();

    expect(viewModel.playButtonTooltip, 'Play');

    await disposeViewModel(tester, viewModel);
  });

  testWidgets('notifies right away when playing starts', (tester) async {
    final viewModel = createViewModel();
    await tester.pump(const Duration(seconds: 2));
    viewModel.playButtonPressed();
    var notifications = 0;
    viewModel.addListener(() => notifications++);

    viewModel.playButtonPressed();

    expect(notifications, 1);

    await disposeViewModel(tester, viewModel);
  });

  testWidgets('at the end it stops, resets, sounds the gong and vibrates', (
    tester,
  ) async {
    final viewModel = createViewModel();
    await tester.pump();
    expect(endSound.calls, ['load assets/audio/gong.wav once']);

    await tester.pump(const Duration(minutes: 5));

    expect(viewModel.isCompleted, isTrue);
    expect(viewModel.isPlaying, isFalse);
    expect(viewModel.timePassed, '00:00');
    expect(viewModel.progress, 0);
    expect(audio.calls, [
      'load assets/audio/birds.mp3',
      'play',
      'pause',
      'stop',
    ]);
    expect(endSound.calls, [
      'load assets/audio/gong.wav once',
      'play from start',
    ]);
    expect(vibration.patterns, [
      MeditationSessionRepository.endOfSessionVibrationPattern,
    ]);

    await disposeViewModel(tester, viewModel);
  });

  testWidgets('the gong sounds only at the end, not when pausing or leaving', (
    tester,
  ) async {
    final viewModel = createViewModel();
    await tester.pump(const Duration(minutes: 2));
    viewModel.playButtonPressed();
    await tester.pump(const Duration(minutes: 1));

    await disposeViewModel(tester, viewModel);

    expect(endSound.calls, ['load assets/audio/gong.wav once', 'dispose']);
  });

  group('completion view', () {
    testWidgets('shows only once the session has run to its end', (
      tester,
    ) async {
      final viewModel = createViewModel();
      var notifiedCompleted = false;
      viewModel.addListener(() => notifiedCompleted |= viewModel.isCompleted);
      await tester.pump(const Duration(minutes: 2));
      expect(viewModel.isCompleted, isFalse);

      viewModel.playButtonPressed();
      await tester.pump(const Duration(minutes: 10));
      expect(viewModel.isCompleted, isFalse);

      viewModel.playButtonPressed();
      await tester.pump(const Duration(minutes: 3));
      expect(viewModel.isCompleted, isTrue);
      expect(notifiedCompleted, isTrue);

      await disposeViewModel(tester, viewModel);
    });

    testWidgets('is titled with the name and sums up the session', (
      tester,
    ) async {
      final userPrefs = UserPreferences();
      await tester.pump();
      userPrefs.name = 'Alex';
      final viewModel = createViewModel(userPrefs: userPrefs);
      await tester.pump();

      expect(viewModel.completionTitle, 'Well done, Alex');
      expect(viewModel.completionSummary, 'You meditated for 5 minutes');
      expect(viewModel.startAgainButtonLabel, 'Start again');

      userPrefs.name = '  ';
      expect(viewModel.completionTitle, 'Well done');

      await disposeViewModel(tester, viewModel);
    });

    testWidgets('start again hides it and starts a new run', (tester) async {
      final viewModel = createViewModel();
      await tester.pump();
      await tester.pump(const Duration(minutes: 5));
      now = DateTime(2026, 12, 6, 9);

      viewModel.startAgainButtonPressed();
      await tester.pump(const Duration(seconds: 3));

      expect(viewModel.isCompleted, isFalse);
      expect(viewModel.isPlaying, isTrue);
      expect(viewModel.timePassed, '00:03');
      expect(audio.calls.last, 'play');

      await tester.pump(const Duration(minutes: 5));
      expect(
        endSound.calls.where((call) => call == 'play from start'),
        hasLength(2),
      );

      await disposeViewModel(tester, viewModel);

      expect(database.sessions.map((session) => session.startedAt), [
        DateTime(2026, 12, 6, 8, 30),
        DateTime(2026, 12, 6, 9),
      ]);
    });

    testWidgets('leaving from it records nothing more', (tester) async {
      final viewModel = createViewModel();
      await tester.pump();
      await tester.pump(const Duration(minutes: 5));

      await disposeViewModel(tester, viewModel);

      expect(database.sessions, hasLength(1));
      expect(vibration.patterns, hasLength(1));
    });
  });

  group('leaving', () {
    testWidgets('asks first until the session has run to its end', (
      tester,
    ) async {
      final viewModel = createViewModel();
      await tester.pump(const Duration(seconds: 2));
      expect(viewModel.confirmsLeaving, isTrue);

      viewModel.playButtonPressed();
      expect(viewModel.confirmsLeaving, isTrue, reason: 'paused');

      viewModel.playButtonPressed();
      await tester.pump(const Duration(minutes: 5));
      expect(viewModel.isCompleted, isTrue);
      expect(viewModel.confirmsLeaving, isFalse);

      viewModel.startAgainButtonPressed();
      expect(viewModel.confirmsLeaving, isTrue, reason: 'started again');

      await disposeViewModel(tester, viewModel);
      expect(viewModel.confirmsLeaving, isFalse, reason: 'left');
    });

    testWidgets('the dialog asks to leave, with what is saved', (
      tester,
    ) async {
      final viewModel = createViewModel(duration: MeditationDuration.min10);
      await tester.pump(const Duration(seconds: 59));

      expect(viewModel.leaveDialogTitle, 'Leave this session?');
      expect(viewModel.leaveDialogConfirmLabel, 'Leave');
      expect(viewModel.leaveDialogCancelLabel, 'Keep meditating');
      expect(
        viewModel.leaveDialogMessage,
        "Your session stops and can't be continued. It's too short to be "
        'saved in your history.',
      );

      await tester.pump(const Duration(seconds: 1));
      expect(
        viewModel.leaveDialogMessage,
        "Your session stops and can't be continued. The 1 minute so far is "
        'saved in your history.',
      );

      // Measured, so it is right also between two ticks.
      await tester.pump(const Duration(minutes: 6, milliseconds: 500));
      expect(
        viewModel.leaveDialogMessage,
        "Your session stops and can't be continued. The 7 minutes so far "
        'are saved in your history.',
      );

      await disposeViewModel(tester, viewModel);
    });
  });

  testWidgets('dispose closes the session and stops the timer', (tester) async {
    final viewModel = createViewModel();
    await tester.pump(const Duration(seconds: 2));

    await viewModel.dispose();
    await tester.pump(const Duration(seconds: 5));

    expect(screenWake.isOn, isFalse);
    expect(audio.calls.last, 'dispose');
    expect(viewModel.timePassed, '00:02');
  });

  testWidgets('leaving while the sound loads never starts the session', (
    tester,
  ) async {
    audio.loading = Completer<void>();
    final viewModel = createViewModel();
    await tester.pump();

    await viewModel.dispose();
    audio.loading!.complete();
    await tester.pump(const Duration(seconds: 2));

    expect(viewModel.isPlaying, isFalse);
    expect(audio.calls, isNot(contains('play')));
  });

  group('history', () {
    testWidgets('a completed session is recorded with its full duration', (
      tester,
    ) async {
      final viewModel = createViewModel();
      await tester.pump();

      await tester.pump(const Duration(minutes: 5));

      expect(database.sessions, [
        (
          startedAt: DateTime(2026, 12, 6, 8, 30),
          duration: const Duration(minutes: 5),
          plannedDuration: const Duration(minutes: 5),
        ),
      ]);

      await disposeViewModel(tester, viewModel);
      expect(database.sessions, hasLength(1));
    });

    testWidgets('leaving after a minute records the time that went by', (
      tester,
    ) async {
      final viewModel = createViewModel();
      await tester.pump(const Duration(seconds: 90));

      await disposeViewModel(tester, viewModel);

      expect(database.sessions, [
        (
          startedAt: DateTime(2026, 12, 6, 8, 30),
          duration: const Duration(seconds: 90),
          plannedDuration: const Duration(minutes: 5),
        ),
      ]);
    });

    testWidgets('leaving within a minute records nothing', (tester) async {
      final viewModel = createViewModel();
      await tester.pump(const Duration(seconds: 59));

      await disposeViewModel(tester, viewModel);

      expect(database.sessions, isEmpty);
    });

    testWidgets('paused time is not counted and the start time is kept', (
      tester,
    ) async {
      final viewModel = createViewModel();
      await tester.pump(const Duration(seconds: 40));
      viewModel.playButtonPressed();
      await tester.pump(const Duration(minutes: 3));
      now = DateTime(2026, 12, 6, 8, 34);
      viewModel.playButtonPressed();
      await tester.pump(const Duration(seconds: 30));

      await disposeViewModel(tester, viewModel);

      expect(database.sessions, [
        (
          startedAt: DateTime(2026, 12, 6, 8, 30),
          duration: const Duration(seconds: 70),
          plannedDuration: const Duration(minutes: 5),
        ),
      ]);
    });

    testWidgets('playing again after the end records a new session', (
      tester,
    ) async {
      final viewModel = createViewModel();
      await tester.pump();
      await tester.pump(const Duration(minutes: 5));
      now = DateTime(2026, 12, 6, 9);

      viewModel.playButtonPressed();
      await tester.pump(const Duration(minutes: 2));
      await disposeViewModel(tester, viewModel);

      expect(database.sessions.map((session) => session.startedAt), [
        DateTime(2026, 12, 6, 8, 30),
        DateTime(2026, 12, 6, 9),
      ]);
      expect(database.sessions.last.duration, const Duration(minutes: 2));
    });
  });

  group('outside the screen', () {
    /// Simulates a button pressed in the notification and lets it arrive.
    Future<void> press(WidgetTester tester, MediaCommand command) async {
      mediaSession.commandsController.add(command);
      await tester.pump();
    }

    /// Simulates a change in the audio focus and lets it arrive.
    Future<void> focus(WidgetTester tester, AudioFocusEvent event) async {
      audioFocus.eventsController.add(event);
      await tester.pump();
    }

    testWidgets('the notification is titled with the duration and the sound', (
      tester,
    ) async {
      final viewModel = createViewModel(duration: MeditationDuration.min15);
      await tester.pump();

      expect(viewModel.mediaTitle, 'Meditation');
      expect(viewModel.mediaSubtitle, '15 minutes · Birds');
      expect(
        mediaSession.calls.first,
        'show Meditation, 15 minutes · Birds, '
        '15 min',
      );

      await disposeViewModel(tester, viewModel);
    });

    testWidgets('the notification leaves out the None sound', (tester) async {
      final viewModel = createViewModel(sound: MeditationSound.none);
      await tester.pump();

      expect(viewModel.mediaSubtitle, '5 minutes');

      await disposeViewModel(tester, viewModel);
    });

    testWidgets('the notification follows play and pause with the position', (
      tester,
    ) async {
      final viewModel = createViewModel();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2500));

      viewModel.playButtonPressed();
      await tester.pump(const Duration(seconds: 3));
      viewModel.playButtonPressed();

      expect(mediaSession.calls.skip(1), [
        'playing at 0 ms',
        'paused at 2500 ms',
        'playing at 2500 ms',
      ]);

      await disposeViewModel(tester, viewModel);
    });

    testWidgets('pause and play in the notification pause and resume', (
      tester,
    ) async {
      final viewModel = createViewModel();
      await tester.pump(const Duration(seconds: 2));

      await press(tester, MediaCommand.pause);
      await tester.pump(const Duration(seconds: 5));

      expect(viewModel.isPlaying, isFalse);
      expect(viewModel.timePassed, '00:02');

      await press(tester, MediaCommand.play);
      await tester.pump(const Duration(seconds: 1));

      expect(viewModel.isPlaying, isTrue);
      expect(viewModel.timePassed, '00:03');
      expect(audio.calls.skip(1), ['play', 'pause', 'play']);

      await disposeViewModel(tester, viewModel);
    });

    testWidgets('play in the notification after the end starts again', (
      tester,
    ) async {
      final viewModel = createViewModel();
      await tester.pump();
      await tester.pump(const Duration(minutes: 5));
      expect(viewModel.isCompleted, isTrue);
      expect(mediaSession.calls.last, 'hide');

      await press(tester, MediaCommand.play);

      expect(viewModel.isCompleted, isFalse);
      expect(viewModel.isPlaying, isTrue);
      expect(mediaSession.calls.last, 'playing at 0 ms');

      await disposeViewModel(tester, viewModel);
    });

    testWidgets('stop asks to close and leaves the session right away', (
      tester,
    ) async {
      final viewModel = createViewModel();
      await tester.pump();
      await tester.pump(const Duration(seconds: 90));
      var notified = false;
      viewModel.addListener(() => notified = true);

      await press(tester, MediaCommand.stop);

      expect(viewModel.closeRequested, isTrue);
      expect(notified, isTrue);
      expect(viewModel.isPlaying, isFalse);
      expect(mediaSession.calls.last, 'hide');
      expect(screenWake.isOn, isFalse);
      expect(audio.calls.last, 'dispose');
      expect(database.sessions.single.duration, const Duration(seconds: 90));

      // The screen closes afterwards: nothing is recorded twice.
      await disposeViewModel(tester, viewModel);
      expect(database.sessions, hasLength(1));
      expect(audio.calls.where((call) => call == 'dispose'), hasLength(1));
    });

    testWidgets('swiping the app away closes only a paused session', (
      tester,
    ) async {
      final viewModel = createViewModel();
      await tester.pump(const Duration(seconds: 2));

      await press(tester, MediaCommand.taskRemoved);
      expect(viewModel.closeRequested, isFalse);
      expect(viewModel.isPlaying, isTrue);

      viewModel.playButtonPressed();
      await press(tester, MediaCommand.taskRemoved);
      expect(viewModel.closeRequested, isTrue);

      await disposeViewModel(tester, viewModel);
    });

    testWidgets('an interruption pauses the session and resumes it after', (
      tester,
    ) async {
      final viewModel = createViewModel();
      await tester.pump(const Duration(seconds: 2));

      await focus(tester, AudioFocusEvent.lost);
      await tester.pump(const Duration(minutes: 1));

      expect(viewModel.isPlaying, isFalse);
      expect(viewModel.timePassed, '00:02');

      await focus(tester, AudioFocusEvent.regained);
      await tester.pump(const Duration(seconds: 1));

      expect(viewModel.isPlaying, isTrue);
      expect(viewModel.timePassed, '00:03');
      expect(audio.calls.skip(1), ['play', 'pause', 'play']);

      await disposeViewModel(tester, viewModel);
    });

    testWidgets('an interruption does not resume a session the user paused', (
      tester,
    ) async {
      final viewModel = createViewModel();
      await tester.pump(const Duration(seconds: 2));
      viewModel.playButtonPressed();

      await focus(tester, AudioFocusEvent.lost);
      await focus(tester, AudioFocusEvent.regained);

      expect(viewModel.isPlaying, isFalse);

      await disposeViewModel(tester, viewModel);
    });

    testWidgets('pressing pause and play during an interruption ends the '
        'automatic resume', (tester) async {
      final viewModel = createViewModel();
      await tester.pump(const Duration(seconds: 2));

      await focus(tester, AudioFocusEvent.lost);
      viewModel.playButtonPressed();
      viewModel.playButtonPressed();
      await focus(tester, AudioFocusEvent.regained);

      expect(viewModel.isPlaying, isFalse);

      await disposeViewModel(tester, viewModel);
    });

    testWidgets('losing the audio output pauses without resuming', (
      tester,
    ) async {
      final viewModel = createViewModel();
      await tester.pump(const Duration(seconds: 2));

      await focus(tester, AudioFocusEvent.lost);
      await focus(tester, AudioFocusEvent.outputLost);
      await focus(tester, AudioFocusEvent.regained);

      expect(viewModel.isPlaying, isFalse);

      await disposeViewModel(tester, viewModel);
    });

    testWidgets('the None sound keeps running through an interruption', (
      tester,
    ) async {
      final viewModel = createViewModel(sound: MeditationSound.none);
      await tester.pump(const Duration(seconds: 2));

      await focus(tester, AudioFocusEvent.lost);

      expect(viewModel.isPlaying, isTrue);
      expect(audioFocus.calls, isEmpty);

      await disposeViewModel(tester, viewModel);
    });

    testWidgets('nothing outside the screen starts a session that was left', (
      tester,
    ) async {
      final viewModel = createViewModel();
      await tester.pump(const Duration(seconds: 2));
      await viewModel.dispose();

      await press(tester, MediaCommand.play);
      await tester.pump(const Duration(seconds: 2));

      expect(viewModel.isPlaying, isFalse);
      expect(audio.calls.last, 'dispose');
    });
  });
}
