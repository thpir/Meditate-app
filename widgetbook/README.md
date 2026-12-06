# Meditate Widgetbook

[Widgetbook](https://widgetbook.io) catalogue of the Meditate app's design system, the [`zen_ui`](../packages/zen_ui) package. Every component has live knobs. It also shows:
- the colors, type roles and spacing;
- the app's feature widgets built from them;
- a **Proposed** folder of looks waiting for approval.

It is a separate Flutter project that depends on `zen_ui` through `path: ../packages/zen_ui` and on the app through `path: ../`, so Widgetbook and its plugins never become part of the app itself.

## Run

```bash
cd widgetbook
flutter run -d chrome
```

## Add a component

Add a `WidgetbookComponent` with one or more use cases to `lib/components.dart`. A widget that only one feature of the app uses goes in `lib/feature_widgets.dart`, and a mock-up of a look that waits for approval goes in `lib/proposed.dart`. What the use cases must show is described in the Widgetbook chapter of [`DESIGN.md`](../DESIGN.md#widgetbook).
