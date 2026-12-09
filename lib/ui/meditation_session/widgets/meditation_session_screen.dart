import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/meditation_history_repository.dart';
import 'package:meditate_app/data/repositories/meditation_session_repository.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';
import 'package:meditate_app/ui/meditation_session/view_model/meditation_session_view_model.dart';
import 'package:provider/provider.dart';
import 'package:zen_ui/zen_ui.dart';

class MeditationSessionScreen extends StatelessWidget {
  static const routeName = '/meditation-session';
  const MeditationSessionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userPrefs = Provider.of<UserPreferences>(context, listen: false);
    final history = Provider.of<MeditationHistoryRepository>(
      context,
      listen: false,
    );
    final args =
        ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final duration = args['duration'] as MeditationDuration;
    final sound = args['sound'] as MeditationSound;

    return ChangeNotifierProvider(
      // One repository per session; the view model closes it in dispose().
      create:
          (_) => MeditationSessionViewModel(
            userPrefs,
            MeditationSessionRepository(sound: sound),
            history,
            duration: duration,
          ),
      // No app bar, so the avatar can fill the screen: SessionBody floats a
      // back button instead.
      child: const Scaffold(body: SessionBody()),
    );
  }
}

/// The session screen: the avatar, and under it (portrait) or beside it
/// (landscape) the session controls, which give way to the completion view
/// when the session ends. Confetti bursts over the screen at that moment.
class SessionBody extends StatelessWidget {
  const SessionBody({super.key});

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final avatar = AssetImage(
      context.read<MeditationSessionViewModel>().selectedAvatar.imagePath,
    );
    final isCompleted = context.select<MeditationSessionViewModel, bool>(
      (viewModel) => viewModel.isCompleted,
    );
    return SafeArea(
      child: Stack(
        fit: StackFit.expand,
        children: [
          OrientationBuilder(
            builder: (context, orientation) {
              if (orientation == Orientation.portrait) {
                final avatarHeight = screen.height * .65;
                return Padding(
                  // Room for the back button.
                  padding: const EdgeInsets.only(top: kToolbarHeight),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Align(
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          height: avatarHeight,
                          width: screen.width,
                          child: ClipRect(
                            child: OverflowBox(
                              maxWidth: double.infinity,
                              alignment: Alignment.topCenter,
                              child: Hero(
                                tag: 'avatar',
                                child: ZenAvatar(
                                  size: screen.height * .7,
                                  image: avatar,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      _SessionEndSwitcher(
                        isCompleted: isCompleted,
                        controls: Align(
                          alignment: Alignment.bottomCenter,
                          child: SessionControls(
                            size:
                                screen.width > screen.height
                                    ? screen.height * 0.3
                                    : screen.width * .6,
                          ),
                        ),
                        // Under the avatar, so the text never covers it.
                        completion: Padding(
                          padding: EdgeInsets.only(top: avatarHeight),
                          child: const SessionComplete(),
                        ),
                      ),
                    ],
                  ),
                );
              } else {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: ZenAvatar(size: screen.height * .7, image: avatar),
                    ),
                    Expanded(
                      child: _SessionEndSwitcher(
                        isCompleted: isCompleted,
                        controls: SessionControls(size: screen.height * .7),
                        completion: const SessionComplete(),
                      ),
                    ),
                  ],
                );
              }
            },
          ),
          Positioned.fill(child: ZenConfetti(active: isCompleted)),
          const Align(alignment: Alignment.topLeft, child: ZenBackButton()),
          const _LeaveGuard(),
        ],
      ),
    );
  }
}

/// Guards how the session screen is left. It shows nothing.
///
/// - The back arrow, the back gesture and a tapped water reminder ask first,
///   with a [ZenConfirmDialog], until the session has run to its end. A pop
///   request that carries a route name (from a tapped notification, see
///   `MainApp.openFromNotification`) opens that route with only Home below
///   it once the user agrees; any other request returns to Home.
/// - When the view model asks to close (Stop in the notification, or the
///   app swiped away while paused), the screen closes without asking, as the
///   back arrow does, and an open dialog closes with it. The view model
///   doesn't navigate: it only says that it wants to close.
class _LeaveGuard extends StatefulWidget {
  const _LeaveGuard();

  @override
  State<_LeaveGuard> createState() => _LeaveGuardState();
}

class _LeaveGuardState extends State<_LeaveGuard> {
  late final MeditationSessionViewModel _viewModel;
  var _closing = false;

  /// Whether the confirmation dialog is open.
  var _asking = false;

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<MeditationSessionViewModel>();
    _viewModel.addListener(_closeIfRequested);
  }

  @override
  void dispose() {
    _viewModel.removeListener(_closeIfRequested);
    super.dispose();
  }

  void _closeIfRequested() {
    if (_closing || !_viewModel.closeRequested || !mounted) {
      return;
    }
    _closing = true;
    if (_asking) {
      // Closes the dialog; _confirmLeaving then closes the screen.
      Navigator.of(context).pop();
    } else {
      _closeScreen();
    }
  }

  /// Closes this screen, but never a route that was pushed above it.
  void _closeScreen() {
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _confirmLeaving(bool didPop, Object? result) async {
    if (didPop || _asking) {
      return;
    }
    _asking = true;
    final leave = await ZenConfirmDialog.show(
      context,
      title: _viewModel.leaveDialogTitle,
      message: _viewModel.leaveDialogMessage,
      confirmLabel: _viewModel.leaveDialogConfirmLabel,
      cancelLabel: _viewModel.leaveDialogCancelLabel,
    );
    _asking = false;
    if (!mounted) {
      return;
    }
    if (_viewModel.closeRequested) {
      _closeScreen();
      return;
    }
    if (!leave) {
      return;
    }
    // Navigator.pop and pushNamedAndRemoveUntil don't ask the PopScope.
    final navigator = Navigator.of(context);
    if (result is String) {
      unawaited(navigator.pushNamedAndRemoveUntil(result, (r) => r.isFirst));
    } else {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final confirmsLeaving = context.select<MeditationSessionViewModel, bool>(
      (viewModel) => viewModel.confirmsLeaving,
    );
    return PopScope<Object?>(
      canPop: !confirmsLeaving,
      onPopInvokedWithResult: _confirmLeaving,
      child: const SizedBox.shrink(),
    );
  }
}

/// Cross-fades from the session controls to the completion view when the
/// session ends, and back when the user starts again. Only the controls
/// switch: the avatar stays outside, so its `Hero` is never duplicated.
class _SessionEndSwitcher extends StatelessWidget {
  final bool isCompleted;
  final Widget controls;
  final Widget completion;

  const _SessionEndSwitcher({
    required this.isCompleted,
    required this.controls,
    required this.completion,
  });

  @override
  Widget build(BuildContext context) {
    final animationsOff = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSwitcher(
      duration: animationsOff ? Duration.zero : ZenMotion.viewChange,
      switchInCurve: ZenMotion.rise,
      switchOutCurve: ZenMotion.rise,
      child: KeyedSubtree(
        key: ValueKey(isCompleted),
        child: isCompleted ? completion : controls,
      ),
    );
  }
}

/// The progress ring with the play/pause button, the time passed and the
/// session duration.
class SessionControls extends StatelessWidget {
  final double size;
  const SessionControls({required this.size, super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MeditationSessionViewModel>();
    final typography = ZenTheme.of(context).typography;
    return Padding(
      padding: const EdgeInsets.all(ZenSpacing.s24),
      child: ZenProgressRing(
        size: size,
        progress: viewModel.progress,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            ZenIconButton(
              icon:
                  viewModel.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
              tooltip: viewModel.playButtonTooltip,
              onPressed: viewModel.playButtonPressed,
            ),
            Text(viewModel.timePassed, style: typography.display),
            Text(viewModel.durationText, style: typography.control),
          ],
        ),
      ),
    );
  }
}

/// The completion view at the end of a session: "Well done, {name}" and how
/// long the user meditated, read out as a live region, above a round button
/// that starts the session again. It fills the space it gets and scales
/// down when large text doesn't fit.
class SessionComplete extends StatelessWidget {
  const SessionComplete({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MeditationSessionViewModel>();
    final typography = ZenTheme.of(context).typography;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ZenSpacing.s24,
        vertical: ZenSpacing.s8,
      ),
      child: LayoutBuilder(
        builder:
            (context, constraints) => Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  // The full width, so long texts wrap before they shrink.
                  width: constraints.maxWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        liveRegion: true,
                        container: true,
                        child: Column(
                          children: [
                            Text(
                              viewModel.completionTitle,
                              style: typography.display,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: ZenSpacing.s8),
                            Text(
                              viewModel.completionSummary,
                              style: typography.body,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: ZenSpacing.sectionGap),
                      ZenRoundButton(
                        size: _startAgainButtonSize,
                        icon: Icons.replay_rounded,
                        semanticLabel: viewModel.startAgainButtonLabel,
                        onTap: viewModel.startAgainButtonPressed,
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ),
    );
  }
}

/// The size of the Start again button: that of a pair of round buttons.
const _startAgainButtonSize = 80.0;
