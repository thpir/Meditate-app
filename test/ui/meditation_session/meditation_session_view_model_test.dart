import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meditate_app/data/repositories/meditation_session_repository.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';
import 'package:meditate_app/ui/meditation_session/view_model/meditation_session_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/services/fake_device_services.dart';

// testWidgets runs on fake time, so tester.pump(duration) drives the
// one-second timer without waiting.
void main() {
  late FakeAudioService audio;
  late FakeScreenWakeService screenWake;
  late FakeVibrationService vibration;

  MeditationSessionViewModel createViewModel() => MeditationSessionViewModel(
    UserPreferences(),
    MeditationSessionRepository(
      sound: MeditationSound.birds,
      audioService: audio,
      screenWakeService: screenWake,
      vibrationService: vibration,
    ),
    duration: MeditationDuration.min5,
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
    screenWake = FakeScreenWakeService();
    vibration = FakeVibrationService();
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

  testWidgets('at the end it stops, resets and vibrates', (tester) async {
    final viewModel = createViewModel();
    await tester.pump();

    await tester.pump(const Duration(minutes: 5));

    expect(viewModel.isPlaying, isFalse);
    expect(viewModel.timePassed, '00:00');
    expect(viewModel.progress, 0);
    expect(audio.calls, [
      'load assets/audio/birds.mp3',
      'play',
      'pause',
      'stop',
    ]);
    expect(vibration.patterns, [
      MeditationSessionRepository.endOfSessionVibrationPattern,
    ]);

    await disposeViewModel(tester, viewModel);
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
}
