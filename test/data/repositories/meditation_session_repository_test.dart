import 'package:flutter_test/flutter_test.dart';
import 'package:meditate_app/data/repositories/meditation_session_repository.dart';
import 'package:meditate_app/data/services/audio_focus_service.dart';
import 'package:meditate_app/data/services/media_session_service.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';

import '../services/fake_device_services.dart';

void main() {
  late FakeAudioService audio;
  late FakeAudioService endSound;
  late FakeScreenWakeService screenWake;
  late FakeVibrationService vibration;
  late FakeMediaSessionService mediaSession;
  late FakeAudioFocusService audioFocus;

  MeditationSessionRepository createRepository(MeditationSound sound) =>
      MeditationSessionRepository(
        sound: sound,
        audioService: audio,
        endSoundService: endSound,
        screenWakeService: screenWake,
        vibrationService: vibration,
        mediaSessionService: mediaSession,
        audioFocusService: audioFocus,
      );

  Future<void> open(MeditationSessionRepository repository) => repository.open(
    title: 'Meditation',
    subtitle: '15 minutes · Birds',
    duration: const Duration(minutes: 15),
  );

  setUp(() {
    audio = FakeAudioService();
    endSound = FakeAudioService();
    screenWake = FakeScreenWakeService();
    vibration = FakeVibrationService();
    mediaSession = FakeMediaSessionService();
    audioFocus = FakeAudioFocusService();
  });

  test('open keeps the screen on and loads both sounds', () async {
    await open(createRepository(MeditationSound.birds));

    expect(screenWake.isOn, isTrue);
    expect(audio.calls, ['load assets/audio/birds.mp3']);
    expect(endSound.calls, ['load assets/audio/gong.wav once']);
  });

  test('play, pause and stop control the sound', () {
    final repository = createRepository(MeditationSound.ocean);

    repository.play();
    repository.pause();
    repository.stop();

    expect(audio.calls, ['play', 'pause', 'stop']);
  });

  test('the None sound never touches the audio', () async {
    final repository = createRepository(MeditationSound.none);

    await open(repository);
    repository.play();
    repository.pause();
    repository.stop();
    await repository.close();

    expect(audio.calls, isEmpty);
    expect(screenWake.calls, ['on', 'off']);
  });

  test('play, pause and stop leave the end sound alone', () async {
    final repository = createRepository(MeditationSound.ocean);

    await open(repository);
    repository.play();
    repository.pause();
    repository.stop();

    expect(endSound.calls, ['load assets/audio/gong.wav once']);
  });

  test('signalEnd sounds the gong and vibrates with the end-of-session '
      'pattern', () async {
    final repository = createRepository(MeditationSound.birds);

    await open(repository);
    await repository.signalEnd();

    expect(endSound.calls.last, 'play from start');
    expect(audio.calls, ['load assets/audio/birds.mp3']);
    expect(vibration.patterns, [
      [0, 400, 200, 400, 200, 800],
    ]);
  });

  test('signalEnd also sounds the gong with the None sound', () async {
    final repository = createRepository(MeditationSound.none);

    await open(repository);
    await repository.signalEnd();

    expect(endSound.calls, [
      'load assets/audio/gong.wav once',
      'play from start',
    ]);
  });

  test('close lets the screen turn off and releases the sound', () async {
    final repository = createRepository(MeditationSound.river);

    await open(repository);
    await repository.close();

    expect(screenWake.isOn, isFalse);
    expect(audio.calls.last, 'dispose');
    expect(endSound.calls.last, 'dispose');
  });

  group('media session', () {
    test('open shows the notification with its texts and duration', () async {
      await open(createRepository(MeditationSound.birds));

      expect(mediaSession.calls, [
        'show Meditation, 15 minutes · Birds, 15 min',
      ]);
    });

    test('play and pause report the state with the position', () async {
      final repository = createRepository(MeditationSound.birds);
      await open(repository);

      repository.play();
      repository.pause(position: const Duration(milliseconds: 2500));
      repository.play(position: const Duration(milliseconds: 2500));

      expect(mediaSession.calls.skip(1), [
        'playing at 0 ms',
        'paused at 2500 ms',
        'playing at 2500 ms',
      ]);
    });

    test('the notification goes away after the gong starts', () async {
      final repository = createRepository(MeditationSound.none);
      await open(repository);

      await repository.signalEnd();

      expect(endSound.calls.last, 'play from start');
      expect(mediaSession.calls.last, 'hide');
    });

    test('close removes the notification', () async {
      final repository = createRepository(MeditationSound.none);
      await open(repository);
      repository.play();

      await repository.close();

      expect(mediaSession.calls.last, 'hide');
    });

    test('opening after close shows nothing', () async {
      final repository = createRepository(MeditationSound.none);

      final opening = open(repository);
      await repository.close();
      await opening;

      expect(mediaSession.calls, ['hide']);
      expect(mediaSession.commandsController.hasListener, isFalse);
    });

    test('the notification buttons are reported as commands', () async {
      final repository = createRepository(MeditationSound.none);
      final commands = <SessionCommand>[];
      repository.commands.listen(commands.add);
      await open(repository);

      for (final command in MediaCommand.values) {
        mediaSession.commandsController.add(command);
      }
      await pumpEventQueue();

      expect(commands, [
        SessionCommand.play,
        SessionCommand.pause,
        SessionCommand.stop,
        SessionCommand.appRemoved,
      ]);
    });

    test('nothing is reported after close', () async {
      final repository = createRepository(MeditationSound.birds);
      final commands = <SessionCommand>[];
      repository.commands.listen(commands.add);
      await open(repository);
      await repository.close();

      mediaSession.commandsController.add(MediaCommand.play);
      audioFocus.eventsController.add(AudioFocusEvent.lost);
      await pumpEventQueue();

      expect(commands, isEmpty);
      expect(mediaSession.commandsController.hasListener, isFalse);
      expect(audioFocus.isListened, isFalse);
    });
  });

  group('audio focus', () {
    test(
      'a sound takes the focus on play and gives it back on close',
      () async {
        final repository = createRepository(MeditationSound.birds);
        await open(repository);

        repository.play();
        repository.pause();
        expect(audioFocus.calls, ['activate']);

        repository.play();
        await repository.close();
        expect(audioFocus.calls, ['activate', 'activate', 'deactivate']);
      },
    );

    test(
      'the None sound leaves the focus alone and ignores its events',
      () async {
        final repository = createRepository(MeditationSound.none);
        await open(repository);

        repository.play();
        await repository.signalEnd();
        await repository.close();

        expect(audioFocus.calls, isEmpty);
        expect(audioFocus.isListened, isFalse);
      },
    );

    test('focus events of a sound are reported as commands', () async {
      final repository = createRepository(MeditationSound.birds);
      final commands = <SessionCommand>[];
      repository.commands.listen(commands.add);
      await open(repository);

      audioFocus.eventsController
        ..add(AudioFocusEvent.lost)
        ..add(AudioFocusEvent.regained)
        ..add(AudioFocusEvent.outputLost);
      await pumpEventQueue();

      expect(commands, [
        SessionCommand.interruptionBegan,
        SessionCommand.interruptionEnded,
        SessionCommand.outputLost,
      ]);
    });
  });
}
