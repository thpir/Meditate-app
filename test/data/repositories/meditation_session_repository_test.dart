import 'package:flutter_test/flutter_test.dart';
import 'package:meditate_app/data/repositories/meditation_session_repository.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';

import '../services/fake_device_services.dart';

void main() {
  late FakeAudioService audio;
  late FakeScreenWakeService screenWake;
  late FakeVibrationService vibration;

  MeditationSessionRepository createRepository(MeditationSound sound) =>
      MeditationSessionRepository(
        sound: sound,
        audioService: audio,
        screenWakeService: screenWake,
        vibrationService: vibration,
      );

  setUp(() {
    audio = FakeAudioService();
    screenWake = FakeScreenWakeService();
    vibration = FakeVibrationService();
  });

  test('open keeps the screen on and loads the sound', () async {
    await createRepository(MeditationSound.birds).open();

    expect(screenWake.isOn, isTrue);
    expect(audio.calls, ['load assets/audio/birds.mp3']);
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

    await repository.open();
    repository.play();
    repository.pause();
    repository.stop();
    await repository.close();

    expect(audio.calls, isEmpty);
    expect(screenWake.calls, ['on', 'off']);
  });

  test('signalEnd vibrates with the end-of-session pattern', () async {
    await createRepository(MeditationSound.none).signalEnd();

    expect(vibration.patterns, [
      [0, 400, 200, 400, 200, 800],
    ]);
  });

  test('close lets the screen turn off and releases the sound', () async {
    final repository = createRepository(MeditationSound.river);

    await repository.open();
    await repository.close();

    expect(screenWake.isOn, isFalse);
    expect(audio.calls.last, 'dispose');
  });
}
