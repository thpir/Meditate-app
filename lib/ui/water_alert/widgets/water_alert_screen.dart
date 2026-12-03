import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/water_alert_repository.dart';
import 'package:meditate_app/ui/periodic_alert/widgets/periodic_alert_screen.dart';
import 'package:provider/provider.dart';

class WaterAlertScreen extends StatelessWidget {
  static const routeName = '/water-alert';
  const WaterAlertScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PeriodicAlertScreen(
      repository: Provider.of<WaterAlertRepository>(context, listen: false),
      title: 'Water alert',
      icon: Icons.local_drink_rounded,
      alertName: 'water alerts',
    );
  }
}
