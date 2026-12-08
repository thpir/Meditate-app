import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:meditate_app/data/services/logging_service.dart';

class AudioService {
  late AudioPlayer _audioPlayer;
  final _loggingService = LoggingService();

  AudioService() {
    _audioPlayer = AudioPlayer();
  }

  /// Loads the bundled asset at [path]. It loops without a break, unless
  /// [loop] is false: then it plays once.
  Future<void> initiateAudio(String path, {bool loop = true}) async {
    _loggingService.d('Initiating audio with path: $path, loop: $loop');
    try {
      final AudioSource audioSource = AudioSource.uri(
        Uri.parse('asset:///$path'),
      );
      await _audioPlayer.setAudioSource(audioSource);
      await _audioPlayer.setLoopMode(loop ? LoopMode.all : LoopMode.off);
    } catch (e) {
      _loggingService.e('Failed to initiate audio: $e');
    }
  }

  void playAudio() {
    _loggingService.d('Playing audio');
    try {
      _audioPlayer.play();
    } catch (e) {
      _loggingService.e('Failed to play audio: $e');
    }
  }

  /// Plays the sound from its start, also when it played to its end before.
  Future<void> playAudioFromStart() async {
    _loggingService.d('Playing audio from the start');
    try {
      await _audioPlayer.seek(Duration.zero);
      // play() completes only once the sound has finished: don't wait for it.
      unawaited(
        _audioPlayer.play().catchError(
          (Object e) => _loggingService.e('Failed to play audio: $e'),
        ),
      );
    } catch (e) {
      _loggingService.e('Failed to play audio from the start: $e');
    }
  }

  void pauseAudio() {
    _loggingService.d('Pausing audio');
    try {
      _audioPlayer.pause();
    } catch (e) {
      _loggingService.e('Failed to stop audio: $e');
    }
  }

  void stopAudio() {
    _loggingService.d('Stopping audio');
    try {
      _audioPlayer.stop();
    } catch (e) {
      _loggingService.e('Failed to stop audio: $e');
    }
  }

  Future<void> dispose() async {
    _loggingService.d('Disposing audio player');
    try {
      await _audioPlayer.dispose();
    } catch (e) {
      _loggingService.e('Failed to dispose audio player: $e');
    }
  }
}
