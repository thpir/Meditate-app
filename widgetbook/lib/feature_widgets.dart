import 'package:meditate_app/ui/water_intake/widgets/water_intake_view.dart';
import 'package:widgetbook/widgetbook.dart';

/// Widgets that belong to one feature of the app, not to zen_ui, but are
/// built from its parts.
final List<WidgetbookNode> featureWidgets = [
  WidgetbookComponent(
    name: 'WaterIntakeView',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) => WaterIntakeView(
          size: context.knobs.double.slider(
            label: 'Size',
            initialValue: 300,
            min: 120,
            max: 500,
          ),
          progress: context.knobs.double.slider(
            label: 'Progress (1.0 = daily goal)',
            initialValue: 0.4,
            min: 0,
            max: 1.2,
            divisions: 120,
            precision: 2,
          ),
        ),
      ),
    ],
  ),
];
