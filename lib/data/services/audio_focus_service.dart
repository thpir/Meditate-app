import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:meditate_app/data/services/logging_service.dart';

/// A change in the app's hold on the audio output.
enum AudioFocusEvent {
  /// Another app, such as a phone call, took the audio.
  lost,

  /// The audio came back after a temporary loss.
  regained,

  /// The audio output went away: headphones unplugged or a Bluetooth
  /// device disconnected.
  outputLost,
}

/// Takes and gives back the audio focus through the `audio_session` plugin,
/// and reports when another app takes it or the audio output goes away.
///
/// Errors are logged and swallowed, so audio focus that fails never blocks
/// a session.
class AudioFocusService {
  final _loggingService = LoggingService();

  /// Takes the audio focus for music playback: other apps' audio stops.
  Future<void> activate() async {
    _loggingService.d('Taking the audio focus');
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      final granted = await session.setActive(true);
      if (!granted) {
        _loggingService.w('The audio focus was refused');
      }
    } catch (e) {
      _loggingService.e('Failed to take the audio focus: $e');
    }
  }

  /// Gives the audio focus back, so other apps' audio can resume.
  Future<void> deactivate() async {
    _loggingService.d('Giving the audio focus back');
    try {
      final session = await AudioSession.instance;
      await session.setActive(false);
    } catch (e) {
      _loggingService.e('Failed to give the audio focus back: $e');
    }
  }

  /// The changes in the audio focus. Ducking (another app speaking briefly
  /// over the sound) isn't reported: Android lowers the volume by itself.
  Stream<AudioFocusEvent> get events {
    final subscriptions = <StreamSubscription<Object?>>[];
    late final StreamController<AudioFocusEvent> controller;
    controller = StreamController<AudioFocusEvent>(
      onListen: () async {
        try {
          final session = await AudioSession.instance;
          if (controller.isClosed) {
            return;
          }
          subscriptions
            ..add(
              session.interruptionEventStream.listen((event) {
                final focusEvent = _eventFor(event);
                if (focusEvent != null) {
                  controller.add(focusEvent);
                }
              }),
            )
            ..add(
              session.becomingNoisyEventStream.listen(
                (_) => controller.add(AudioFocusEvent.outputLost),
              ),
            );
        } catch (e) {
          _loggingService.e('Failed to listen to the audio focus: $e');
        }
      },
      onCancel: () async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
        await controller.close();
      },
    );
    return controller.stream;
  }

  static AudioFocusEvent? _eventFor(AudioInterruptionEvent event) => switch ((
    event.begin,
    event.type,
  )) {
    (_, AudioInterruptionType.duck) => null,
    (true, _) => AudioFocusEvent.lost,
    (false, AudioInterruptionType.pause) => AudioFocusEvent.regained,
    // The focus was lost for good: don't resume.
    (false, AudioInterruptionType.unknown) => null,
  };
}
