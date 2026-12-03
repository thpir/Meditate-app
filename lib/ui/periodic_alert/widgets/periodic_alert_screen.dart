import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/periodic_alert_repository.dart';
import 'package:meditate_app/ui/core/theme/app_colors.dart';
import 'package:meditate_app/ui/core/ui/selectable_chip.dart';
import 'package:meditate_app/ui/core/ui/time_field.dart';
import 'package:meditate_app/ui/core/ui/toggle_circle_button.dart';
import 'package:meditate_app/ui/periodic_alert/view_model/periodic_alert_view_model.dart';
import 'package:provider/provider.dart';

/// The screen of a periodic alert: an on/off toggle, the active window and
/// the interval chips. Each alert has its own screen with a route, which
/// returns this with the alert's repository and texts.
class PeriodicAlertScreen extends StatelessWidget {
  final PeriodicAlertRepository repository;

  /// The app bar title, also the toggle's screen-reader label.
  final String title;

  /// The icon inside the toggle.
  final IconData icon;

  /// The alert in the hint under the toggle, e.g. `stand-up alerts`.
  final String alertName;

  const PeriodicAlertScreen({
    super.key,
    required this.repository,
    required this.title,
    required this.icon,
    required this.alertName,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PeriodicAlertViewModel(repository, alertName: alertName),
      child: Scaffold(
        backgroundColor: AppColors.primary,
        extendBodyBehindAppBar: false,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          elevation: 0,
          // Stay flat lavender when the settings scroll under it (landscape).
          scrolledUnderElevation: 0,
          title: Text(
            title,
            style: const TextStyle(
              color: AppColors.onPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w600,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            color: AppColors.onPrimary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: PeriodicAlertBody(title: title, icon: icon),
      ),
    );
  }
}

class PeriodicAlertBody extends StatelessWidget {
  final String title;
  final IconData icon;
  const PeriodicAlertBody({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    if (!context.select<PeriodicAlertViewModel, bool>((vm) => vm.loaded)) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.onPrimary),
      );
    }
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: OrientationBuilder(
          builder: (context, orientation) {
            if (orientation == Orientation.portrait) {
              // The toggle takes whatever height the controls leave.
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: PeriodicAlertHeader(title: title, icon: icon),
                  ),
                  const SizedBox(height: 32),
                  const PeriodicAlertControls(),
                ],
              );
            }
            return Row(
              children: [
                Expanded(
                  child: Center(
                    child: PeriodicAlertHeader(title: title, icon: icon),
                  ),
                ),
                const SizedBox(width: 32),
                const Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: PeriodicAlertControls(),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The on/off toggle with a hint underneath.
class PeriodicAlertHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const PeriodicAlertHeader({
    super.key,
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PeriodicAlertViewModel>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          // Largest square that fits the remaining width and height.
          child: AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(
              builder:
                  (context, constraints) => ToggleCircleButton(
                    size: min(constraints.maxWidth, constraints.maxHeight),
                    active: viewModel.enabled,
                    icon: icon,
                    label: viewModel.statusLabel,
                    semanticLabel: title,
                    onTap: viewModel.toggleButtonPressed,
                  ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          viewModel.hintLabel,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 18,
            color: AppColors.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (viewModel.permissionDenied) ...[
          const SizedBox(height: 8),
          const Text(
            "Notifications are blocked. Allow them for this app in your phone's settings.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.onPrimary),
          ),
        ],
      ],
    );
  }
}

/// The active time window and the interval chips.
class PeriodicAlertControls extends StatelessWidget {
  const PeriodicAlertControls({super.key});

  Future<void> _pickTime(
    BuildContext context,
    TimeOfDay initialTime,
    Future<bool> Function(TimeOfDay) timeSelected,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (picked == null) {
      return;
    }
    final accepted = await timeSelected(picked);
    if (!accepted && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.onPrimary,
          content: Text('The start time must be before the end time.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PeriodicAlertViewModel>();
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PeriodicAlertSectionLabel('Active between'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TimeField(
                  leadingIcon: Icons.wb_sunny_outlined,
                  caption: 'From',
                  value: viewModel.startLabel,
                  onTap:
                      () => _pickTime(
                        context,
                        viewModel.startTime,
                        viewModel.startTimeSelected,
                      ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TimeField(
                  leadingIcon: Icons.nights_stay_outlined,
                  caption: 'Until',
                  value: viewModel.endLabel,
                  onTap:
                      () => _pickTime(
                        context,
                        viewModel.endTime,
                        viewModel.endTimeSelected,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const PeriodicAlertSectionLabel('Remind me every'),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final interval in viewModel.intervals)
                SelectableChip(
                  label: interval.label,
                  selected: interval == viewModel.selectedInterval,
                  onTap: () => viewModel.intervalSelected(interval),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class PeriodicAlertSectionLabel extends StatelessWidget {
  final String text;
  const PeriodicAlertSectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 18,
        color: AppColors.onPrimary,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
