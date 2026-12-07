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

class SessionBody extends StatelessWidget {
  const SessionBody({super.key});

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final avatar = AssetImage(
      context.read<MeditationSessionViewModel>().selectedAvatar.imagePath,
    );
    return SafeArea(
      child: Stack(
        fit: StackFit.expand,
        children: [
          OrientationBuilder(
            builder: (context, orientation) {
              if (orientation == Orientation.portrait) {
                return Padding(
                  // Room for the back button.
                  padding: const EdgeInsets.only(top: kToolbarHeight),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Align(
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          height: screen.height * .65,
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
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: SessionControls(
                          size:
                              screen.width > screen.height
                                  ? screen.height * 0.3
                                  : screen.width * .6,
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
                      child: SessionControls(size: screen.height * .7),
                    ),
                  ],
                );
              }
            },
          ),
          const Align(alignment: Alignment.topLeft, child: ZenBackButton()),
        ],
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
