import 'dart:async';

import 'package:meditate_app/data/services/audio_service.dart';
import 'package:meditate_app/data/services/screen_wake_service.dart';
import 'package:meditate_app/data/services/vibration_service.dart';

/// Records the calls instead of playing audio.
class FakeAudioService implements AudioService {
  final calls = <String>[];

  /// When set, loading a sound waits until this completer completes.
  Completer<void>? loading;

  @override
  Future<void> initiateAudio(String path) async {
    calls.add('load $path');
    await loading?.future;
  }

  @override
  void playAudio() => calls.add('play');

  @override
  void pauseAudio() => calls.add('pause');

  @override
  void stopAudio() => calls.add('stop');

  @override
  Future<void> dispose() async => calls.add('dispose');
}

/// Records the calls instead of changing the screen timeout.
class FakeScreenWakeService implements ScreenWakeService {
  final calls = <String>[];

  bool get isOn => calls.isNotEmpty && calls.last == 'on';

  @override
  Future<void> turnOn() async => calls.add('on');

  @override
  Future<void> turnOff() async => calls.add('off');
}

/// Records the patterns instead of vibrating.
class FakeVibrationService implements VibrationService {
  final patterns = <List<int>>[];

  @override
  Future<void> vibrate(List<int> pattern) async => patterns.add(pattern);
}
