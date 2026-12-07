import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/stand_up_alert_repository.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/repositories/water_alert_repository.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';
import 'package:meditate_app/ui/home/view_model/home_view_model.dart';
import 'package:meditate_app/ui/meditation_history/widgets/meditation_history_screen.dart';
import 'package:meditate_app/ui/meditation_session/widgets/meditation_session_screen.dart';
import 'package:meditate_app/ui/pick_avatar/widgets/pick_avatar_screen.dart';
import 'package:meditate_app/ui/stand_up_alert/widgets/stand_up_alert_screen.dart';
import 'package:meditate_app/ui/user_settings/widgets/user_settings_screen.dart';
import 'package:meditate_app/ui/water_intake/widgets/water_intake_screen.dart';
import 'package:provider/provider.dart';
import 'package:zen_ui/zen_ui.dart';

class HomeScreen extends StatelessWidget {
  static const routeName = '/home';
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userPrefs = Provider.of<UserPreferences>(context, listen: false);
    final standUpAlert = Provider.of<StandUpAlertRepository>(
      context,
      listen: false,
    );
    final waterAlert = Provider.of<WaterAlertRepository>(
      context,
      listen: false,
    );
    return ChangeNotifierProvider(
      create: (_) => HomeViewModel(userPrefs, standUpAlert, waterAlert),
      child: Scaffold(
        appBar: const ZenAppBar(
          leading: HomeMenuButton(),
          actions: [HomeShortcuts()],
        ),
        body: SafeArea(
          // The app bar already keeps the content below the status bar.
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(ZenSpacing.screenPadding),
            child: OrientationBuilder(
              builder: (context, orientation) {
                if (orientation == Orientation.portrait) {
                  return const Column(
                    children: [
                      Expanded(child: Header()),
                      SizedBox(height: ZenSpacing.mainGap),
                      Expanded(child: Actions()),
                    ],
                  );
                } else {
                  return const Row(
                    children: [
                      Expanded(child: Header()),
                      SizedBox(width: ZenSpacing.mainGap),
                      Expanded(child: Actions()),
                    ],
                  );
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The shortcut icons at the end of the Home app bar. An icon shows a
/// notification badge while the alert behind it is on.
class HomeShortcuts extends StatelessWidget {
  const HomeShortcuts({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<HomeViewModel>();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ZenIconButton(
          icon: Icons.accessibility_new_rounded,
          tooltip: viewModel.standUpTooltip,
          badgeVisible: viewModel.standUpAlertOn,
          onPressed:
              () => Navigator.pushNamed(context, StandUpAlertScreen.routeName),
        ),
        ZenIconButton(
          icon: Icons.water_drop_outlined,
          tooltip: viewModel.waterIntakeTooltip,
          badgeVisible: viewModel.waterAlertOn,
          onPressed:
              () => Navigator.pushNamed(context, WaterIntakeScreen.routeName),
        ),
      ],
    );
  }
}

/// The menu at the start of the Home app bar. Each item opens a screen.
class HomeMenuButton extends StatelessWidget {
  const HomeMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.menu, color: ZenTheme.of(context).colors.ink),
      // Each menu item's value is the route of the screen it opens.
      onSelected: (routeName) => Navigator.pushNamed(context, routeName),
      itemBuilder:
          (context) => const [
            PopupMenuItem(
              value: MeditationHistoryScreen.routeName,
              child: Text('Meditation history'),
            ),
            PopupMenuItem(
              value: UserSettingsScreen.routeName,
              child: Text('User settings'),
            ),
            PopupMenuItem(
              value: PickAvatarScreen.routeName,
              child: Text('Pick an avatar'),
            ),
          ],
    );
  }
}

class Header extends StatelessWidget {
  const Header({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<HomeViewModel>();
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder:
                (context, constraints) => Hero(
                  tag: 'avatar',
                  child: ZenAvatar(
                    size: min(constraints.maxWidth, constraints.maxHeight),
                    image: AssetImage(viewModel.selectedAvatar.imagePath),
                  ),
                ),
          ),
        ),
        const SizedBox(height: ZenSpacing.sectionGap),
        Text(
          'Welcome ${viewModel.name}',
          style: ZenTheme.of(context).typography.display,
        ),
      ],
    );
  }
}

class Actions extends StatelessWidget {
  /// The duration and sound dropdowns and the play button never grow taller
  /// than this, so they stay together on tall screens.
  static const double _maxHeight = 350;

  const Actions({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<HomeViewModel>();
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: _maxHeight),
      child: Column(
        children: [
          ZenDropdown<MeditationDuration>(
            entries: [
              for (final duration in MeditationDuration.values)
                DropdownMenuEntry(label: duration.name, value: duration),
            ],
            initialSelection: viewModel.selectedDuration,
            leadingIcon: Icons.timer_outlined,
            onSelected: (duration) {
              if (duration != null) {
                context.read<HomeViewModel>().selectedDuration = duration;
              }
            },
          ),
          const SizedBox(height: ZenSpacing.stackGap),
          ZenDropdown<MeditationSound>(
            entries: [
              for (final sound in MeditationSound.values)
                DropdownMenuEntry(label: sound.name, value: sound),
            ],
            initialSelection: viewModel.selectedSound,
            leadingIcon: Icons.music_note_rounded,
            onSelected: (sound) {
              if (sound != null) {
                context.read<HomeViewModel>().selectedSound = sound;
              }
            },
          ),
          const SizedBox(height: ZenSpacing.stackGap),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: LayoutBuilder(
                builder:
                    (context, constraints) => ZenRoundButton(
                      size: constraints.maxHeight,
                      icon: Icons.play_arrow_rounded,
                      semanticLabel: 'Start meditation',
                      onTap:
                          () => Navigator.pushNamed(
                            context,
                            MeditationSessionScreen.routeName,
                            arguments:
                                context.read<HomeViewModel>().sessionArguments,
                          ),
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
