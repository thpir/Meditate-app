---
name: zen-ui-usage
description: "Use when building or changing Flutter UI in an app that depends on zen_ui (the Meditate design system): choosing Zen components, theme setup, tokens for colors, type, spacing and motion, and adding a new component to the package."
---

# Using zen_ui

zen_ui is the design system of the Meditate app: design tokens, a Material theme and `Zen*` components with a calm, round, pastel look. Build every screen from it. Never restyle a component or invent colors, sizes or text styles in a screen.

The full design rules (when to use what, screen patterns, writing UI text) are in `DESIGN.md` at the root of the app's repository. Read it before you design a new screen or component. This skill is the short version for writing code.

## Setup

Import zen_ui next to `material_ui`. Never import `package:flutter/material.dart`: this project uses `material_ui`, which has its own `ThemeData` and widgets.

```dart
import 'package:material_ui/material_ui.dart';
import 'package:zen_ui/zen_ui.dart';

MaterialApp(theme: ZenTheme.materialTheme(), home: const HomeScreen());
```

The theme puts screens and app bars on the lavender canvas, sets Nunito, and styles snack bars, popup menus, the time picker, dialogs and progress indicators. Don't set `backgroundColor` on a `Scaffold`, an `AppBar` or a `SnackBar`: the theme does it.

## Tokens

| Need | Use | Never |
|---|---|---|
| A color | `ZenTheme.of(context).colors` (`canvas`, `frame`, `highlight`, `ink`, `onInk`, `accent`, `menuSurface`, `attention`, `attentionSurface`) | `Color(0x…)`, `Colors.…` |
| A text style | `ZenTheme.of(context).typography` (`display` 28, `title` 24, `value` 20, `heading` 18, `control` 16, `body` 16, `chip` 14, `note` 14, `caption` 12) | `TextStyle(fontSize: …)`, `fontFamily: 'Nunito'` |
| A gap or padding | `ZenSpacing` (`s4` … `s48`, or the aliases `screenPadding`, `listScreenPadding`, `mainGap`, `sectionGap`, `stackGap`, `pairGap`, `chipGap`, `buttonPairGap`, and `chipRunSpacing` for the `runSpacing` of chips) | other numbers |
| A corner radius | `ZenRadii.pillOuter`, `pillInner`, `menu` | `BorderRadius.circular(…)` |
| A duration or curve | `ZenMotion.stateChange` (200 ms), `valueChange`, `viewChange` (500 ms, one view giving way to another), `intro`, `introDelay`, `celebration` (a confetti burst), `rise` | other durations |
| A size limit | `ZenSizes.maxContentWidth` (400), `minTapTarget` (48), `border` (1), `focusBorder` (2), `badgeDot` (6) | other numbers |
| An opacity | `ZenOpacity.hint` (0.7), `disabled` (0.4), `pressedOverlay` (0.1) | other opacities |

Text and icons are `ink`, or `onInk` on an ink fill. Red (`attention`) is only for small markers, never for text or large areas. To recolor a role, use `copyWith(color: …)` on it; never change its size or weight.

```dart
final zen = ZenTheme.of(context);
Text(viewModel.greeting, style: zen.typography.display);
const SizedBox(height: ZenSpacing.sectionGap);
```

## Choosing a component

| You need… | Use |
|---|---|
| The screen's app bar, with title, back button and actions | `ZenAppBar(title: 'Water intake', actions: [...])` |
| An icon action in an app bar, or a small icon action such as ‹ and › | `ZenIconButton(icon:, tooltip:, onPressed:, badgeVisible:)`; without `onPressed` it is disabled |
| A back button outside an app bar | `ZenBackButton()` |
| The main on/off switch of a feature screen | `ZenToggleCircle(size:, active:, icon:, label:, semanticLabel:, onTap:)` |
| A round action with an icon (start, add, remove) | `ZenRoundButton(size:, icon:, semanticLabel:, onTap:)` |
| One choice out of a few short options that fit on screen | `ZenChip`s in a centred `Wrap` with `spacing: ZenSpacing.chipGap` and `runSpacing: ZenSpacing.chipRunSpacing` |
| One choice out of a longer list | `ZenDropdown<T>(entries:, leadingIcon:, initialSelection:, onSelected:)` |
| Free text | `ZenTextField(leadingIcon:, hintText:, controller:, onChanged:, errorText:)` |
| A time of day | `ZenTimeField(leadingIcon:, caption:, value:, onTap:)`; the screen opens `showTimePicker` from `onTap` |
| The user's avatar | `ZenAvatar(size:, image:)`; in a picker add `selected:`, `semanticLabel:` and `onTap:` |
| A circular progress with content inside | `ZenProgressRing(size:, progress:, child:)` |
| Values per day or category, compared as bars | `ZenBarChart(values:, labels:, valueLabels:, semanticLabels:, highlightedIndex:, axisLabel:)`; give it a height (`Expanded` or `SizedBox`) |
| A short celebration when a goal is reached (a session ran to its end) | `Positioned.fill(child: ZenConfetti(active: viewModel.isCompleted))` over the screen in a `Stack`; one burst each time `active` turns true, colourful unless you pass `colors`. Never as decoration. |
| A confirmation before an action that can't be undone (leaving a meditation session) | `final ok = await ZenConfirmDialog.show(context, title:, message:, confirmLabel:, cancelLabel:)`; `false` when cancelled, tapped beside or dismissed with back. Not for information. |
| "This keeps running in the background" on an icon | `badgeVisible: true` on `ZenIconButton`, or `ZenBadge` |
| Loading inside a screen | `ZenSpinner()`, centred |
| Waiting for app-wide data at start | `ZenLoadingScreen()` |
| The signature ring and states for a new component | `ZenRingedCircle` or `ZenRingedPill`, made tappable with `ZenPressable` |

Components take display-ready values (strings, numbers, `IconData`, `ImageProvider`) and callbacks. Format values in the view model, not in the widget.

States come with the components; never draw them in a screen:
- **Disabled:** `enabled: false` on any ringed control (chip, round button, toggle, time field, tappable avatar, text field, dropdown), and `onPressed: null` on a `ZenIconButton`: 40% opacity, no taps, announced as disabled.
- **Pressed and keyboard focus:** automatic. Pressed darkens the inner shape; focus doubles the inner border and makes it lavender, also on a selected control. Every ringed control can be focused with Tab and activated with Enter or Space.
- **Error:** `ZenTextField(errorText: 'Use at most 20 characters.')` turns its inner border red and shows the text under the field. Use it for text that needs fixing; use a `SnackBar` for a rejected action.

## Screen pattern

```dart
Scaffold(
  appBar: const ZenAppBar(title: 'Stand-up alert'),
  body: SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.all(ZenSpacing.screenPadding),
      child: OrientationBuilder(
        builder: (context, orientation) => orientation == Orientation.portrait
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Flexible(child: Header()),
                  SizedBox(height: ZenSpacing.mainGap),
                  Controls(),
                ],
              )
            : const Row(
                children: [
                  Expanded(child: Center(child: Header())),
                  SizedBox(width: ZenSpacing.mainGap),
                  Expanded(child: Center(child: SingleChildScrollView(child: Controls()))),
                ],
              ),
      ),
    ),
  ),
);
```

- The main element takes the largest square that fits: `Flexible` › `AspectRatio(aspectRatio: 1)` › `LayoutBuilder` › `size: min(maxWidth, maxHeight)`.
- Controls go in a `Column` inside `ConstrainedBox(constraints: BoxConstraints(maxWidth: ZenSizes.maxContentWidth))`, stretched. A section is a `heading` label, `ZenSpacing.s8`, then its control; sections are `ZenSpacing.sectionGap` apart.
- Scrolling screens (lists, grids, settings) use `ZenSpacing.listScreenPadding`.
- Rejected input: `ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('One plain sentence.')))`.
- In a Widgetbook use case, open dialogs and pickers with `useRootNavigator: false`.

## Accessibility

The components label themselves. The screen still has to:
- give every `ZenIconButton` a `tooltip` that also says the state, e.g. "Stand-up alert (on)";
- give every `ZenRoundButton` a `semanticLabel` that says the action, e.g. "Add 200 ml";
- give a `ZenToggleCircle` a `semanticLabel` that names what it switches;
- give a tappable `ZenAvatar` a `semanticLabel` (the avatar's name);
- give every bar of a `ZenBarChart` a `semanticLabel` with its label and value in words, e.g. "Monday 30 November: 15 minutes";
- announce a goal that `ZenConfetti` celebrates with a `Semantics(liveRegion: true)` around its text: the confetti itself isn't read.

## Changing zen_ui itself

zen_ui lives in `packages/zen_ui` of the app's repository. It depends on `flutter`, `material_ui` and `confetti` (for `ZenConfetti`) only and must never import the app (`package:meditate_app`), domain types or English app strings: labels are parameters.

**When a feature needs a component that doesn't exist yet, or a look DESIGN.md doesn't define (a state, color, size or Material part): stop the feature.** Design it first as a proposal: add it to DESIGN.md › Proposed with the next free number, and build a mock-up in `widgetbook/lib/proposed.dart` with `ProposalPage` and `ProposalCompare`. Then ask the developer for approval, saying what the feature needs and where to see the mock-up (Widgetbook, folder "Proposed"), and wait. Don't add it to zen_ui or use it in a screen before approval.

After approval, to add or change a component:
1. Check the table above: a new parameter on an existing component is often enough.
2. One public widget per file in `lib/src/components/zen_<name>.dart`, exported from `lib/zen_ui.dart`. Build the look from `ZenRingedCircle`/`ZenRingedPill` and the tokens, make it tappable with `ZenPressable` (pass its `pressed` and `focused` on to the ringed block), and give it `enabled`.
3. Document every public member (the `public_member_api_docs` lint is on).
4. Add a widget test in `test/components/`, and a golden in `test/goldens/zen_goldens_test.dart` for a new look (`flutter test --update-goldens test/goldens`, then review the images).
5. Add Widgetbook use cases in `widgetbook/lib/components.dart`.
6. Mark the proposal *Adopted* in DESIGN.md › Proposed and remove its mock-up from `widgetbook/lib/proposed.dart`.
7. Update DESIGN.md, and this skill when the public API changes.
8. Run `flutter analyze` and `flutter test` in `packages/zen_ui`, the app root and `widgetbook/`.
