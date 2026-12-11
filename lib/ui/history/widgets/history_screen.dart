import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/meditation_history_repository.dart';
import 'package:meditate_app/data/repositories/water_intake_repository.dart';
import 'package:meditate_app/domain/models/history_category.dart';
import 'package:meditate_app/ui/history/view_model/history_view_model.dart';
import 'package:provider/provider.dart';
import 'package:zen_ui/zen_ui.dart';

class HistoryScreen extends StatelessWidget {
  static const routeName = '/history';
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final meditation = Provider.of<MeditationHistoryRepository>(
      context,
      listen: false,
    );
    final water = Provider.of<WaterIntakeRepository>(context, listen: false);
    return ChangeNotifierProvider(
      create: (_) => HistoryViewModel(meditation, water),
      child: const Scaffold(appBar: HistoryAppBar(), body: HistoryBody()),
    );
  }
}

/// The app bar, titled after the chosen habit: "Meditation history" or
/// "Hydration history".
class HistoryAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HistoryAppBar({super.key});

  @override
  Size get preferredSize => const ZenAppBar().preferredSize;

  @override
  Widget build(BuildContext context) {
    return ZenAppBar(
      title: context.select<HistoryViewModel, String>((vm) => vm.title),
    );
  }
}

class HistoryBody extends StatelessWidget {
  const HistoryBody({super.key});

  @override
  Widget build(BuildContext context) {
    if (!context.select<HistoryViewModel, bool>((vm) => vm.loaded)) {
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
                              HistoryCategoryDropdown(),
                              SizedBox(height: ZenSpacing.sectionGap),
                              HistoryWeekSwitcher(),
                              SizedBox(height: ZenSpacing.sectionGap),
                              Expanded(
                                // Its intrinsic height is the minimum; in
                                // the Expanded it still fills the space.
                                child: SizedBox(
                                  height: ZenBarChart.defaultHeight,
                                  child: HistoryChart(),
                                ),
                              ),
                              SizedBox(height: ZenSpacing.sectionGap),
                              HistoryTotal(),
                            ],
                          ),
                        ),
                      ),
                    ),
              );
            }
            // The chart keeps the full height; the dropdown, the switcher
            // and the total sit next to it, and scroll only when large text
            // doesn't fit.
            return const Row(
              children: [
                Expanded(child: HistoryChart()),
                SizedBox(width: ZenSpacing.mainGap),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HistoryCategoryDropdown(),
                          SizedBox(height: ZenSpacing.sectionGap),
                          HistoryWeekSwitcher(),
                          SizedBox(height: ZenSpacing.sectionGap),
                          HistoryTotal(),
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

/// The habit whose history is shown: meditation or hydration.
class HistoryCategoryDropdown extends StatelessWidget {
  const HistoryCategoryDropdown({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.read<HistoryViewModel>();
    return ZenDropdown<HistoryCategory>(
      entries: [
        for (final category in viewModel.categories)
          DropdownMenuEntry(label: category.label, value: category),
      ],
      initialSelection: viewModel.category,
      leadingIcon: Icons.bar_chart_rounded,
      onSelected: viewModel.categorySelected,
    );
  }
}

/// The week shown, between ‹ and › to go to the previous and next week.
class HistoryWeekSwitcher extends StatelessWidget {
  const HistoryWeekSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<HistoryViewModel>();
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

/// The amount of each day of the week (minutes or ml), with today in ink.
class HistoryChart extends StatelessWidget {
  const HistoryChart({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<HistoryViewModel>();
    return ZenBarChart(
      values: viewModel.values,
      labels: HistoryViewModel.dayLabels,
      valueLabels: viewModel.valueLabels,
      semanticLabels: viewModel.semanticLabels,
      highlightedIndex: viewModel.highlightedIndex,
      axisLabel: viewModel.axisLabel,
    );
  }
}

/// The week's total, such as "85 minutes in total" or "8.40 L in total",
/// with a note underneath when the week couldn't be loaded.
class HistoryTotal extends StatelessWidget {
  const HistoryTotal({super.key});

  @override
  Widget build(BuildContext context) {
    final typography = ZenTheme.of(context).typography;
    final loadProblemNote = context.select<HistoryViewModel, String?>(
      (vm) => vm.loadProblemNote,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.select<HistoryViewModel, String>((vm) => vm.totalLabel),
          style: typography.display,
          textAlign: TextAlign.center,
        ),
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
