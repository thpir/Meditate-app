import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/meditation_history_repository.dart';
import 'package:meditate_app/ui/meditation_history/view_model/meditation_history_view_model.dart';
import 'package:provider/provider.dart';
import 'package:zen_ui/zen_ui.dart';

class MeditationHistoryScreen extends StatelessWidget {
  static const routeName = '/meditation-history';
  const MeditationHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final history = Provider.of<MeditationHistoryRepository>(
      context,
      listen: false,
    );
    return ChangeNotifierProvider(
      create: (_) => MeditationHistoryViewModel(history),
      child: const Scaffold(
        appBar: ZenAppBar(title: 'Meditation history'),
        body: MeditationHistoryBody(),
      ),
    );
  }
}

class MeditationHistoryBody extends StatelessWidget {
  const MeditationHistoryBody({super.key});

  @override
  Widget build(BuildContext context) {
    if (!context.select<MeditationHistoryViewModel, bool>((vm) => vm.loaded)) {
      return const Center(child: ZenSpinner());
    }
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(ZenSpacing.screenPadding),
        child: OrientationBuilder(
          builder: (context, orientation) {
            if (orientation == Orientation.portrait) {
              // The chart takes the height between the switcher and the
              // total, but at least ZenBarChart.defaultHeight: when large
              // text leaves less, the screen scrolls instead.
              return LayoutBuilder(
                builder:
                    (context, constraints) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: const IntrinsicHeight(
                          child: Column(
                            children: [
                              MeditationHistoryWeekSwitcher(),
                              SizedBox(height: ZenSpacing.sectionGap),
                              Expanded(
                                // Its intrinsic height is the minimum; in
                                // the Expanded it still fills the space.
                                child: SizedBox(
                                  height: ZenBarChart.defaultHeight,
                                  child: MeditationHistoryChart(),
                                ),
                              ),
                              SizedBox(height: ZenSpacing.sectionGap),
                              MeditationHistoryTotal(),
                            ],
                          ),
                        ),
                      ),
                    ),
              );
            }
            // The chart keeps the full height; the switcher and the total
            // sit next to it, and scroll only when large text doesn't fit.
            return const Row(
              children: [
                Expanded(child: MeditationHistoryChart()),
                SizedBox(width: ZenSpacing.mainGap),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MeditationHistoryWeekSwitcher(),
                          SizedBox(height: ZenSpacing.sectionGap),
                          MeditationHistoryTotal(),
                        ],
                      ),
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

/// The week shown, between ‹ and › to go to the previous and next week.
class MeditationHistoryWeekSwitcher extends StatelessWidget {
  const MeditationHistoryWeekSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MeditationHistoryViewModel>();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ZenIconButton(
          icon: Icons.chevron_left_rounded,
          tooltip: 'Previous week',
          onPressed:
              viewModel.canGoToPreviousWeek
                  ? viewModel.previousWeekButtonPressed
                  : null,
        ),
        const SizedBox(width: ZenSpacing.pairGap),
        Flexible(
          // Announced when it changes, after a tap on ‹ or ›.
          child: Semantics(
            liveRegion: true,
            child: Text(
              viewModel.weekLabel,
              style: ZenTheme.of(context).typography.heading,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        const SizedBox(width: ZenSpacing.pairGap),
        ZenIconButton(
          icon: Icons.chevron_right_rounded,
          tooltip: 'Next week',
          onPressed:
              viewModel.canGoToNextWeek
                  ? viewModel.nextWeekButtonPressed
                  : null,
        ),
      ],
    );
  }
}

/// The minutes of each day of the week, with today in ink.
class MeditationHistoryChart extends StatelessWidget {
  const MeditationHistoryChart({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MeditationHistoryViewModel>();
    return ZenBarChart(
      values: viewModel.values,
      labels: MeditationHistoryViewModel.dayLabels,
      valueLabels: viewModel.valueLabels,
      semanticLabels: viewModel.semanticLabels,
      highlightedIndex: viewModel.highlightedIndex,
      axisLabel: 'min',
    );
  }
}

/// The minutes of the week, such as "85 minutes in total".
class MeditationHistoryTotal extends StatelessWidget {
  const MeditationHistoryTotal({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      context.select<MeditationHistoryViewModel, String>((vm) => vm.totalLabel),
      style: ZenTheme.of(context).typography.display,
      textAlign: TextAlign.center,
    );
  }
}
