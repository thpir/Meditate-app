import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/background_task_handler.dart';
import 'package:meditate_app/data/repositories/stand_up_alert_repository.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/repositories/water_alert_repository.dart';
import 'package:meditate_app/data/repositories/water_intake_repository.dart';
import 'package:meditate_app/data/services/background_task_service.dart';
import 'package:meditate_app/ui/core/theme/app_theme.dart';
import 'package:meditate_app/ui/core/ui/waiting_screen.dart';
import 'package:meditate_app/ui/home/widgets/home_screen.dart';
import 'package:meditate_app/ui/meditation_session/widgets/meditation_session_screen.dart';
import 'package:meditate_app/ui/pick_avatar/widgets/pick_avatar_screen.dart';
import 'package:meditate_app/ui/stand_up_alert/widgets/stand_up_alert_screen.dart';
import 'package:meditate_app/ui/user_settings/widgets/user_settings_screen.dart';
import 'package:meditate_app/ui/water_alert/widgets/water_alert_screen.dart';
import 'package:meditate_app/ui/water_intake/widgets/water_intake_screen.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await BackgroundTaskService().initialize(callbackDispatcher);
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserPreferences()),
        ChangeNotifierProvider(create: (_) => WaterIntakeRepository()),
        ChangeNotifierProvider(create: (_) => StandUpAlertRepository()),
        ChangeNotifierProvider(create: (_) => WaterAlertRepository()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: Consumer<UserPreferences>(
          builder: (context, userPreferences, _) {
            if (!userPreferences.prefsLoaded) {
              return const WaitingScreen();
            }
            return const HomeScreen();
          },
        ),
        routes: {
          HomeScreen.routeName: (context) => const HomeScreen(),
          MeditationSessionScreen.routeName:
              (context) => const MeditationSessionScreen(),
          UserSettingsScreen.routeName: (context) => const UserSettingsScreen(),
          PickAvatarScreen.routeName: (context) => const PickAvatarScreen(),
          WaterIntakeScreen.routeName: (context) => const WaterIntakeScreen(),
          StandUpAlertScreen.routeName: (context) => const StandUpAlertScreen(),
          WaterAlertScreen.routeName: (context) => const WaterAlertScreen(),
        },
      ),
    );
  }
}
