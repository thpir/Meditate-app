import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/repositories/water_intake_repository.dart';
import 'package:meditate_app/ui/water_alert/widgets/water_alert_screen.dart';
import 'package:meditate_app/ui/water_intake/view_model/water_intake_view_model.dart';
import 'package:meditate_app/ui/water_intake/widgets/water_intake_view.dart';
import 'package:provider/provider.dart';
import 'package:zen_ui/zen_ui.dart';

class WaterIntakeScreen extends StatelessWidget {
  static const routeName = '/water-intake';
  const WaterIntakeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userPrefs = Provider.of<UserPreferences>(context, listen: false);
    final waterIntake = Provider.of<WaterIntakeRepository>(
      context,
      listen: false,
    );
    return ChangeNotifierProvider(
      create: (_) => WaterIntakeViewModel(userPrefs, waterIntake),
      child: Scaffold(
        appBar: ZenAppBar(
          title: 'Water intake',
          actions: [
            ZenIconButton(
              icon: Icons.notifications_none_rounded,
              tooltip: 'Water alert',
              onPressed:
                  () =>
                      Navigator.pushNamed(context, WaterAlertScreen.routeName),
            ),
          ],
        ),
        body: const WaterIntakeBody(),
      ),
    );
  }
}

class WaterIntakeBody extends StatelessWidget {
  const WaterIntakeBody({super.key});

  @override
  Widget build(BuildContext context) {
    if (!context.select<WaterIntakeViewModel, bool>((vm) => vm.loaded)) {
      return const Center(child: ZenSpinner());
    }
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(ZenSpacing.screenPadding),
        child: OrientationBuilder(
          builder: (context, orientation) {
            if (orientation == Orientation.portrait) {
              // Circle, amount and controls stay together, centred vertically;
              // the circle takes whatever height is left.
              return const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: WaterIntakeHeader()),
                  SizedBox(height: ZenSpacing.mainGap),
                  WaterIntakeControls(),
                ],
              );
            }
            return const Row(
              children: [
                Expanded(child: Center(child: WaterIntakeHeader())),
                SizedBox(width: ZenSpacing.mainGap),
                Expanded(child: Center(child: WaterIntakeControls())),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The water circle with today's amount underneath, and a note when the
/// water logged earlier today couldn't be loaded.
class WaterIntakeHeader extends StatelessWidget {
  const WaterIntakeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<WaterIntakeViewModel>();
    final typography = ZenTheme.of(context).typography;
    final loadProblemNote = viewModel.loadProblemNote;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          // Largest square that fits the remaining width and height.
          child: AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(
              builder:
                  (context, constraints) => WaterIntakeView(
                    size: min(constraints.maxWidth, constraints.maxHeight),
                    progress: viewModel.progress,
                  ),
            ),
          ),
        ),
        const SizedBox(height: ZenSpacing.sectionGap),
        Text(viewModel.amountLabel, style: typography.display),
        if (loadProblemNote != null) ...[
          const SizedBox(height: ZenSpacing.s8),
          Text(
            loadProblemNote,
            textAlign: TextAlign.center,
            style: typography.note,
          ),
        ],
      ],
    );
  }
}

/// The volume chips and the − / + buttons.
class WaterIntakeControls extends StatelessWidget {
  static const double _buttonSize = 80;
  const WaterIntakeControls({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<WaterIntakeViewModel>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: ZenSpacing.chipGap,
          runSpacing: ZenSpacing.chipRunSpacing,
          children: [
            for (final volume in viewModel.volumes)
              ZenChip(
                label: volume.label,
                selected: volume == viewModel.selectedVolume,
                onTap: () => viewModel.selectVolume(volume),
              ),
          ],
        ),
        const SizedBox(height: ZenSpacing.mainGap),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ZenRoundButton(
              size: _buttonSize,
              icon: Icons.remove_rounded,
              semanticLabel: 'Remove ${viewModel.selectedVolume.label}',
              onTap: viewModel.subtractButtonPressed,
            ),
            const SizedBox(width: ZenSpacing.buttonPairGap),
            ZenRoundButton(
              size: _buttonSize,
              icon: Icons.add_rounded,
              semanticLabel: 'Add ${viewModel.selectedVolume.label}',
              onTap: viewModel.addButtonPressed,
            ),
          ],
        ),
      ],
    );
  }
}
