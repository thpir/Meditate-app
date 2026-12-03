import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/stand_up_alert_repository.dart';
import 'package:meditate_app/ui/periodic_alert/widgets/periodic_alert_screen.dart';
import 'package:provider/provider.dart';

class StandUpAlertScreen extends StatelessWidget {
  static const routeName = '/stand-up-alert';
  const StandUpAlertScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PeriodicAlertScreen(
      repository: Provider.of<StandUpAlertRepository>(context, listen: false),
      title: 'Stand-up alert',
      icon: Icons.accessibility_new_rounded,
      alertName: 'stand-up alerts',
    );
  }
}
