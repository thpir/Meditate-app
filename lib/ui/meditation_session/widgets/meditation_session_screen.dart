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
          const _CloseWhenRequested(),
        ],
      ),
    );
  }
}

/// Closes the session screen when its view model asks for it (Stop in the
/// notification, or the app swiped away while paused), as the back arrow
/// does. The view model doesn't navigate: it only says that it wants to
/// close. It shows nothing.
class _CloseWhenRequested extends StatefulWidget {
  const _CloseWhenRequested();

  @override
  State<_CloseWhenRequested> createState() => _CloseWhenRequestedState();
}

class _CloseWhenRequestedState extends State<_CloseWhenRequested> {
  late final MeditationSessionViewModel _viewModel;
  var _closing = false;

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
    // Only this screen: never a route that was pushed above it.
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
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
