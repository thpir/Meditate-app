import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/periodic_alert_repository.dart';
import 'package:meditate_app/ui/periodic_alert/view_model/periodic_alert_view_model.dart';
import 'package:provider/provider.dart';
import 'package:zen_ui/zen_ui.dart';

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
        appBar: ZenAppBar(title: title),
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
      return const Center(child: ZenSpinner());
    }
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(ZenSpacing.screenPadding),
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
                  const SizedBox(height: ZenSpacing.mainGap),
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
                const SizedBox(width: ZenSpacing.mainGap),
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
    final typography = ZenTheme.of(context).typography;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          // Largest square that fits the remaining width and height.
          child: AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(
              builder:
                  (context, constraints) => ZenToggleCircle(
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
        const SizedBox(height: ZenSpacing.sectionGap),
        Text(
          viewModel.hintLabel,
          textAlign: TextAlign.center,
          style: typography.heading,
        ),
        if (viewModel.permissionDenied) ...[
          const SizedBox(height: ZenSpacing.s8),
          Text(
            "Notifications are blocked. Allow them for this app in your phone's settings.",
            textAlign: TextAlign.center,
            style: typography.note,
          ),
        ],
      ],
    );
  }
}

/// The active time window and the interval chips, with a note underneath
/// when the stored settings couldn't be loaded.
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
          content: Text('The start time must be before the end time.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PeriodicAlertViewModel>();
    final loadProblemNote = viewModel.loadProblemNote;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: ZenSizes.maxContentWidth),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PeriodicAlertSectionLabel('Active between'),
          const SizedBox(height: ZenSpacing.chipGap),
          Row(
            children: [
              Expanded(
                child: ZenTimeField(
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
              const SizedBox(width: ZenSpacing.pairGap),
              Expanded(
                child: ZenTimeField(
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
          const SizedBox(height: ZenSpacing.sectionGap),
          const PeriodicAlertSectionLabel('Remind me every'),
          const SizedBox(height: ZenSpacing.chipGap),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: ZenSpacing.chipGap,
            runSpacing: ZenSpacing.chipRunSpacing,
            children: [
              for (final interval in viewModel.intervals)
                ZenChip(
                  label: interval.label,
                  selected: interval == viewModel.selectedInterval,
                  onTap: () => viewModel.intervalSelected(interval),
                ),
            ],
          ),
          if (loadProblemNote != null) ...[
            const SizedBox(height: ZenSpacing.sectionGap),
            Text(
              loadProblemNote,
              textAlign: TextAlign.center,
              style: ZenTheme.of(context).typography.note,
            ),
          ],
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
      style: ZenTheme.of(context).typography.heading,
    );
  }
}
