import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/domain/models/water_goal.dart';
import 'package:meditate_app/ui/user_settings/view_model/user_settings_view_model.dart';
import 'package:provider/provider.dart';
import 'package:zen_ui/zen_ui.dart';

class UserSettingsScreen extends StatelessWidget {
  static const routeName = '/user-settings';
  const UserSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userPrefs = Provider.of<UserPreferences>(context, listen: false);
    return ChangeNotifierProvider(
      create: (_) => UserSettingsViewModel(userPrefs),
      child: const Scaffold(
        appBar: ZenAppBar(title: 'User settings'),
        body: UserSettingsList(),
      ),
    );
  }
}

class UserSettingsList extends StatelessWidget {
  const UserSettingsList({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.read<UserSettingsViewModel>();
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(ZenSpacing.listScreenPadding),
        child: Column(
          children: [
            ZenTextField(
              leadingIcon: Icons.self_improvement_rounded,
              hintText: 'Enter your name',
              controller: viewModel.nameController,
              onChanged: viewModel.nameTextFieldOnChanged,
            ),
            const SizedBox(height: ZenSpacing.stackGap),
            ConstrainedBox(
              // Same max width as ZenTextField, so both line up.
              constraints: const BoxConstraints(
                maxWidth: ZenSizes.maxContentWidth,
              ),
              child: ZenDropdown<WaterGoal>(
                entries: [
                  for (final goal in WaterGoal.values)
                    DropdownMenuEntry(
                      label: '${goal.name} per day',
                      value: goal,
                    ),
                ],
                initialSelection: viewModel.waterGoal,
                leadingIcon: Icons.water_drop_outlined,
                onSelected: viewModel.waterGoalSelected,
                expand: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
