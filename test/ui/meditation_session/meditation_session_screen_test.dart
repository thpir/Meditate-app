import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/meditation_history_repository.dart';
import 'package:meditate_app/data/repositories/meditation_session_repository.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/services/media_session_service.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';
import 'package:meditate_app/main.dart';
import 'package:meditate_app/ui/meditation_session/view_model/meditation_session_view_model.dart';
import 'package:meditate_app/ui/meditation_session/widgets/meditation_session_screen.dart';
import 'package:meditate_app/ui/water_intake/widgets/water_intake_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zen_ui/zen_ui.dart';

import '../../data/services/fake_database_service.dart';
import '../../data/services/fake_device_services.dart';

// testWidgets runs on fake time, so tester.pump(duration) drives the
// session's one-second timer without waiting.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// A 5-minute session on fake services. It starts by itself.
  Future<MeditationSessionViewModel> startSession(
    WidgetTester tester, {
    FakeMediaSessionService? mediaSession,
    FakeDatabaseService? database,
  }) async {
    final userPrefs = UserPreferences();
    await tester.pump();
    return MeditationSessionViewModel(
      userPrefs,
      MeditationSessionRepository(
        sound: MeditationSound.none,
        audioService: FakeAudioService(),
        endSoundService: FakeAudioService(),
        screenWakeService: FakeScreenWakeService(),
        vibrationService: FakeVibrationService(),
        mediaSessionService: mediaSession ?? FakeMediaSessionService(),
        audioFocusService: FakeAudioFocusService(),
      ),
      MeditationHistoryRepository(
        databaseService: database ?? FakeDatabaseService(),
      ),
      duration: MeditationDuration.min5,
      stopwatch: tester.binding.clock.stopwatch,
    );
  }

  /// A phone of 412 × 915. On a smaller screen the test font, which is
  /// larger than Nunito, overflows the timer ring.
  const phone = Size(412, 915);

  Future<void> pumpBody(
    WidgetTester tester,
    MeditationSessionViewModel viewModel, {
    Size size = phone,
    double textScale = 1,
    bool animationsOff = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: viewModel,
        child: MaterialApp(
          theme: ZenTheme.materialTheme(),
          builder:
              (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(textScale),
                  disableAnimations: animationsOff,
                ),
                child: child!,
              ),
          home: const Scaffold(body: SessionBody()),
        ),
      ),
    );
  }

  /// Disposes [viewModel] and lets its pending timer tick run out.
  Future<void> endTest(
    WidgetTester tester,
    MeditationSessionViewModel viewModel,
  ) async {
    await tester.pumpWidget(const SizedBox());
    await viewModel.dispose();
    await tester.pump(const Duration(seconds: 1));
  }

  /// Lets the cross-fade between the ring and the completion view run to
  /// its end, after the frame that switched them. An animation only counts
  /// as done in a frame after its end time, and the switcher drops the
  /// faded-out child then.
  Future<void> finishCrossFade(WidgetTester tester) async {
    await tester.pump(ZenMotion.viewChange);
    await tester.pump(const Duration(milliseconds: 16));
  }

  bool confettiActive(WidgetTester tester) =>
      tester.widget<ZenConfetti>(find.byType(ZenConfetti)).active;

  final ring = find.byType(ZenProgressRing);
  final title = find.text('Well done');
  final summary = find.text('You meditated for 5 minutes');
  // A semantics finder needs the test binding, so it is made per test.
  Finder startAgain() => find.bySemanticsLabel('Start again');

  testWidgets('the ring gives way to the completion view at the end', (
    tester,
  ) async {
    final viewModel = await startSession(tester);
    await pumpBody(tester, viewModel);
    await tester.pump(const Duration(seconds: 2));

    expect(ring, findsOneWidget);
    expect(title, findsNothing);
    expect(confettiActive(tester), isFalse);

    await tester.pump(const Duration(minutes: 5));
    await finishCrossFade(tester);

    expect(ring, findsNothing);
    expect(title, findsOneWidget);
    expect(summary, findsOneWidget);
    expect(startAgain(), findsOneWidget);
    expect(confettiActive(tester), isTrue);

    await endTest(tester, viewModel);
  });

  testWidgets('start again brings back the ring and a new run', (tester) async {
    final viewModel = await startSession(tester);
    await tester.pump(const Duration(minutes: 5));
    await pumpBody(tester, viewModel);

    await tester.tap(startAgain());
    // The view model notifies; this frame switches back to the ring.
    await tester.pump();
    await finishCrossFade(tester);

    expect(ring, findsOneWidget);
    expect(title, findsNothing);
    expect(confettiActive(tester), isFalse);
    expect(viewModel.isPlaying, isTrue);

    await endTest(tester, viewModel);
  });

  testWidgets('the end of the session is announced', (tester) async {
    final viewModel = await startSession(tester);
    await tester.pump(const Duration(minutes: 5));
    await pumpBody(tester, viewModel);

    expect(
      find.ancestor(
        of: title,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && widget.properties.liveRegion == true,
        ),
      ),
      findsOneWidget,
    );

    await endTest(tester, viewModel);
  });

  testWidgets('with animations off, the completion view appears at once', (
    tester,
  ) async {
    final viewModel = await startSession(tester);
    await pumpBody(tester, viewModel, animationsOff: true);
    await tester.pump(const Duration(seconds: 2));

    // Without the fade, the ring is gone in the frame that ends the session.
    await tester.pump(const Duration(minutes: 5));

    expect(ring, findsNothing);
    expect(title, findsOneWidget);

    await endTest(tester, viewModel);
  });

  for (final (name, size) in [
    ('portrait', const Size(360, 640)),
    ('landscape', const Size(640, 360)),
  ]) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets(
        'the completion view fits in $name at text scale $textScale',
        (tester) async {
          final viewModel = await startSession(tester);
          await tester.pump(const Duration(minutes: 5));
          await pumpBody(tester, viewModel, size: size, textScale: textScale);
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(title, findsOneWidget);
          expect(startAgain(), findsOneWidget);
          if (name == 'portrait') {
            // Under the avatar, never over it.
            expect(
              tester.getRect(title).top,
              greaterThanOrEqualTo(kToolbarHeight + size.height * .65),
            );
          }

          await endTest(tester, viewModel);
        },
      );
    }
  }

  testWidgets('stop in the notification closes the screen', (tester) async {
    final mediaSession = FakeMediaSessionService();
    final database = FakeDatabaseService();
    final viewModel = await startSession(
      tester,
      mediaSession: mediaSession,
      database: database,
    );
    tester.view.physicalSize = phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ZenTheme.materialTheme(),
        home: Builder(
          builder:
              (context) => TextButton(
                onPressed:
                    () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder:
                            (_) => ChangeNotifierProvider.value(
                              value: viewModel,
                              child: const Scaffold(body: SessionBody()),
                            ),
                      ),
                    ),
                child: const Text('Home'),
              ),
        ),
      ),
    );
    await tester.tap(find.text('Home'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 90));
    expect(ring, findsOneWidget);

    mediaSession.commandsController.add(MediaCommand.stop);
    // The command arrives, the screen pops, and its exit transition runs.
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(ring, findsNothing);
    expect(find.text('Home'), findsOneWidget);
    expect(database.sessions.single.duration, const Duration(seconds: 91));

    await endTest(tester, viewModel);
  });

  group('leaving', () {
    final navigatorKey = GlobalKey<NavigatorState>();
    final dialog = find.byType(ZenConfirmDialog);
    final home = find.text('Home');

    /// Home, with the session pushed on top of it, and a stand-in for the
    /// Water intake route.
    Future<void> openSession(
      WidgetTester tester,
      MeditationSessionViewModel viewModel,
    ) async {
      tester.view.physicalSize = phone;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          theme: ZenTheme.materialTheme(),
          home: const Scaffold(body: Text('Home')),
          routes: {
            WaterIntakeScreen.routeName:
                (_) => const Scaffold(body: Text('Water intake')),
          },
        ),
      );
      unawaited(
        navigatorKey.currentState!.push(
          MaterialPageRoute<void>(
            builder:
                (_) => ChangeNotifierProvider.value(
                  value: viewModel,
                  child: const Scaffold(body: SessionBody()),
                ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('the back arrow asks first, and Keep meditating stays', (
      tester,
    ) async {
      final database = FakeDatabaseService();
      final viewModel = await startSession(tester, database: database);
      await openSession(tester, viewModel);
      await tester.pump(const Duration(seconds: 90));

      await tester.tap(find.byType(ZenBackButton));
      await settle(tester);
      expect(dialog, findsOneWidget);
      expect(find.text('Leave this session?'), findsOneWidget);
      expect(
        find.text(
          "Your session stops and can't be continued. The 1 minute so far "
          'is saved in your history.',
        ),
        findsOneWidget,
      );
      // The session keeps running while the dialog is open.
      expect(viewModel.isPlaying, isTrue);

      await tester.tap(find.text('Keep meditating'));
      await settle(tester);
      expect(dialog, findsNothing);
      expect(ring, findsOneWidget);
      expect(viewModel.isPlaying, isTrue);
      expect(database.sessions, isEmpty);

      await endTest(tester, viewModel);
    });

    testWidgets('Leave returns to Home and records the run', (tester) async {
      final database = FakeDatabaseService();
      final viewModel = await startSession(tester, database: database);
      await openSession(tester, viewModel);
      await tester.pump(const Duration(seconds: 90));

      await tester.tap(find.byType(ZenBackButton));
      await settle(tester);
      await tester.tap(find.text('Leave'));
      await settle(tester);

      expect(dialog, findsNothing);
      expect(ring, findsNothing);
      expect(home, findsOneWidget);
      await endTest(tester, viewModel);
      expect(database.sessions.single.duration, greaterThan(Duration.zero));
    });

    testWidgets('the back gesture asks first too', (tester) async {
      final viewModel = await startSession(tester);
      await openSession(tester, viewModel);

      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(dialog, findsOneWidget);

      // Going back again only closes the dialog.
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(dialog, findsNothing);
      expect(ring, findsOneWidget);

      await endTest(tester, viewModel);
    });

    testWidgets('from the completion view, it leaves without asking', (
      tester,
    ) async {
      final viewModel = await startSession(tester);
      await openSession(tester, viewModel);
      await tester.pump(const Duration(minutes: 5));
      await finishCrossFade(tester);
      expect(title, findsOneWidget);

      await tester.tap(find.byType(ZenBackButton));
      await settle(tester);

      expect(dialog, findsNothing);
      expect(home, findsOneWidget);
      await endTest(tester, viewModel);
    });

    testWidgets('stop in the notification closes the dialog and the screen', (
      tester,
    ) async {
      final mediaSession = FakeMediaSessionService();
      final viewModel = await startSession(tester, mediaSession: mediaSession);
      await openSession(tester, viewModel);
      await tester.tap(find.byType(ZenBackButton));
      await settle(tester);
      expect(dialog, findsOneWidget);

      mediaSession.commandsController.add(MediaCommand.stop);
      await tester.pump();
      await settle(tester);

      expect(dialog, findsNothing);
      expect(ring, findsNothing);
      expect(home, findsOneWidget);
      await endTest(tester, viewModel);
    });

    testWidgets('a water reminder asks first, and Leave opens Water intake', (
      tester,
    ) async {
      final viewModel = await startSession(tester);
      await openSession(tester, viewModel);

      MainApp.openFromNotification(
        navigatorKey.currentState!,
        WaterIntakeScreen.routeName,
      );
      await settle(tester);
      expect(dialog, findsOneWidget);
      expect(find.text('Water intake'), findsNothing);

      await tester.tap(find.text('Leave'));
      await settle(tester);
      expect(find.text('Water intake'), findsOneWidget);
      expect(ring, findsNothing);

      // Only Home is below it.
      navigatorKey.currentState!.pop();
      await settle(tester);
      expect(home, findsOneWidget);
      expect(navigatorKey.currentState!.canPop(), isFalse);

      await endTest(tester, viewModel);
    });

    testWidgets('a water reminder leaves the session alone on Keep meditating', (
      tester,
    ) async {
      final viewModel = await startSession(tester);
      await openSession(tester, viewModel);

      MainApp.openFromNotification(
        navigatorKey.currentState!,
        WaterIntakeScreen.routeName,
      );
      await settle(tester);
      await tester.tap(find.text('Keep meditating'));
      await settle(tester);

      expect(find.text('Water intake'), findsNothing);
      expect(ring, findsOneWidget);
      expect(viewModel.isPlaying, isTrue);

      await endTest(tester, viewModel);
    });

    testWidgets('a water reminder after the end opens Water intake at once', (
      tester,
    ) async {
      final viewModel = await startSession(tester);
      await openSession(tester, viewModel);
      await tester.pump(const Duration(minutes: 5));
      await finishCrossFade(tester);

      MainApp.openFromNotification(
        navigatorKey.currentState!,
        WaterIntakeScreen.routeName,
      );
      await settle(tester);

      expect(dialog, findsNothing);
      expect(find.text('Water intake'), findsOneWidget);
      await endTest(tester, viewModel);
    });
  });
}
