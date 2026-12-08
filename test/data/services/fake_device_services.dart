import 'dart:async';

import 'package:meditate_app/data/services/audio_service.dart';
import 'package:meditate_app/data/services/background_task_service.dart';
import 'package:meditate_app/data/services/notification_service.dart';
import 'package:meditate_app/data/services/screen_wake_service.dart';
import 'package:meditate_app/data/services/vibration_service.dart';

/// Records the calls instead of playing audio.
class FakeAudioService implements AudioService {
  final calls = <String>[];

  /// When set, loading a sound waits until this completer completes.
  Completer<void>? loading;

  @override
  Future<void> initiateAudio(String path, {bool loop = true}) async {
    calls.add(loop ? 'load $path' : 'load $path once');
    await loading?.future;
  }

  @override
  void playAudio() => calls.add('play');

  @override
  Future<void> playAudioFromStart() async => calls.add('play from start');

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

/// Records the notifications instead of showing them.
class FakeNotificationService implements NotificationService {
  /// What [requestPermission] returns.
  var permissionGranted = true;
  var permissionRequests = 0;
  final shown =
      <
        ({
          int id,
          String channelId,
          String title,
          String body,
          String? sound,
          String? payload,
        })
      >[];

  /// What [launchPayload] returns.
  String? launchPayloadValue;

  /// Add a payload to simulate a tap on a notification.
  final tapsController = StreamController<String>.broadcast();

  @override
  Stream<String> get taps => tapsController.stream;

  @override
  Future<String?> launchPayload() async => launchPayloadValue;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permissionGranted;
  }

  @override
  Future<void> show({
    required int id,
    required String channelId,
    required String channelName,
    required String channelDescription,
    required String title,
    required String body,
    String? sound,
    String? payload,
  }) async => shown.add((
    id: id,
    channelId: channelId,
    title: title,
    body: body,
    sound: sound,
    payload: payload,
  ));
}

/// Keeps the scheduled tasks in memory instead of scheduling them.
class FakeBackgroundTaskService implements BackgroundTaskService {
  final calls = <String>[];

  /// The scheduled tasks by name, with their frequency.
  final scheduled = <String, Duration>{};

  @override
  Future<void> initialize(Function callbackDispatcher) async =>
      calls.add('initialize');

  @override
  void executeTask(Future<bool> Function(String taskName) handler) =>
      calls.add('executeTask');

  @override
  Future<void> registerPeriodicTask(
    String name,
    Duration frequency, {
    Duration initialDelay = Duration.zero,
  }) async {
    calls.add(
      'register $name every ${frequency.inMinutes} min, '
      'first after ${initialDelay.inMinutes} min',
    );
    scheduled[name] = frequency;
  }

  @override
  Future<void> cancel(String name) async {
    calls.add('cancel $name');
    scheduled.remove(name);
  }

  @override
  Future<bool> isScheduled(String name) async => scheduled.containsKey(name);
}
