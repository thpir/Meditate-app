import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';
import 'package:meditate_app/ui/core/theme/app_colors.dart';
import 'package:meditate_app/ui/core/ui/avatar_view.dart';
import 'package:meditate_app/ui/core/ui/custom_dropdown_menu.dart';
import 'package:meditate_app/ui/core/ui/rounded_button.dart';
import 'package:meditate_app/ui/home/view_model/home_view_model.dart';
import 'package:meditate_app/ui/meditation_session/widgets/meditation_session_screen.dart';
import 'package:meditate_app/ui/pick_avatar/widgets/pick_avatar_screen.dart';
import 'package:meditate_app/ui/stand_up_alert/widgets/stand_up_alert_screen.dart';
import 'package:meditate_app/ui/user_settings/widgets/user_settings_screen.dart';
import 'package:meditate_app/ui/water_intake/widgets/water_intake_screen.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatelessWidget {
  static const routeName = '/home';
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userPrefs = Provider.of<UserPreferences>(context, listen: false);
    return ChangeNotifierProvider(
      create: (_) => HomeViewModel(userPrefs),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: AppColors.primary,
        ),
        child: Scaffold(
          backgroundColor: AppColors.primary,
          extendBodyBehindAppBar: true,
          body: SafeArea(
            left: true,
            right: true,
            bottom: true,
            top: true,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: OrientationBuilder(
                    builder: (context, orientation) {
                      if (orientation == Orientation.portrait) {
                        return const Column(
                          children: [
                            Expanded(child: Header()),
                            SizedBox(height: 32),
                            Expanded(child: Actions()),
                          ],
                        );
                      } else {
                        return const Row(
                          children: [
                            Expanded(child: Header()),
                            SizedBox(height: 32),
                            Expanded(child: Actions()),
                          ],
                        );
                      }
                    },
                  ),
                ),
                PopupMenuButton<String>(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      30,
                    ), // Adjust the radius as needed
                  ),
                  color: AppColors.menuBackground,
                  icon: const Icon(Icons.menu, color: AppColors.onPrimary),
                  // Each menu item's value is the route of the screen it opens.
                  onSelected:
                      (routeName) => Navigator.pushNamed(context, routeName),
                  itemBuilder:
                      (context) => const [
                        PopupMenuItem(
                          value: UserSettingsScreen.routeName,
                          child: Text('User settings'),
                        ),
                        PopupMenuItem(
                          value: PickAvatarScreen.routeName,
                          child: Text('Pick an avatar'),
                        ),
                      ],
                ),
                Align(
                  alignment: Alignment.topRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.accessibility_new_rounded,
                          color: AppColors.onPrimary,
                        ),
                        tooltip: 'Stand-up alert',
                        onPressed:
                            () => Navigator.pushNamed(
                              context,
                              StandUpAlertScreen.routeName,
                            ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.water_drop_outlined,
                          color: AppColors.onPrimary,
                        ),
                        tooltip: 'Water intake',
                        onPressed:
                            () => Navigator.pushNamed(
                              context,
                              WaterIntakeScreen.routeName,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Header extends StatelessWidget {
  const Header({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final height = constraints.maxHeight;
              final size = width > height ? height : width;
              return Hero(
                tag: 'avatar',
                child: AvatarView(
                  size: size,
                  imagePath:
                      context.watch<HomeViewModel>().selectedAvatar.imagePath,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 30),
        Text(
          'Welcome ${context.watch<HomeViewModel>().name}',
          style: const TextStyle(
            fontSize: 28,
            color: AppColors.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class Actions extends StatelessWidget {
  const Actions({super.key});

  List<DropdownMenuEntry> getDurationDropdownMenuEntries() {
    return MeditationDuration.values
        .map(
          (duration) =>
              DropdownMenuEntry(label: duration.name, value: duration),
        )
        .toList();
  }

  List<DropdownMenuEntry> getSoundDropdownMenuEntries() {
    return MeditationSound.values
        .map((sound) => DropdownMenuEntry(label: sound.name, value: sound))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 350),
      child: Column(
        children: [
          CustomDropdownMenu(
            items: getDurationDropdownMenuEntries(),
            initialSelection: context.watch<HomeViewModel>().selectedDuration,
            leadingIcon: Icons.timer_outlined,
            newValueSelected: (newValue) {
              context.read<HomeViewModel>().selectedDuration = newValue;
            },
          ),
          const SizedBox(height: 20),
          CustomDropdownMenu(
            items: getSoundDropdownMenuEntries(),
            initialSelection: context.watch<HomeViewModel>().selectedSound,
            leadingIcon: Icons.music_note_rounded,
            newValueSelected: (newValue) {
              context.read<HomeViewModel>().selectedSound = newValue;
            },
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final height = constraints.maxHeight;
                  return RoundedButton(
                    size: height,
                    buttonAction:
                        () => Navigator.pushNamed(
                          context,
                          MeditationSessionScreen.routeName,
                          arguments:
                              context.read<HomeViewModel>().sessionArguments,
                        ),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: AppColors.onPrimary,
                      size: height > 120 ? 40 : height * 0.3,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
