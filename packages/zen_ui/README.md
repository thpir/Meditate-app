# zen_ui

Zen, the design system of the Meditate app: design tokens, a Material theme and `Zen*` components with a calm, round, pastel look. Every circle and pill wears the same light green ring around a soft gradient.

It is a local package (`publish_to: none`) inside the app's repository. The rules for using it, such as which component to pick, screen patterns and accessibility, are in [DESIGN.md](../../DESIGN.md) at the repository root. Widgetbook shows every component live: `cd widgetbook && flutter run -d chrome`.

## Use it

Add it as a path dependency (the app uses `path: packages/zen_ui`), then:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:zen_ui/zen_ui.dart';

MaterialApp(theme: ZenTheme.materialTheme(), home: const HomeScreen());
```

In a build method:

```dart
final zen = ZenTheme.of(context);
Column(
  children: [
    ZenAvatar(size: 200, image: AssetImage(avatar.imagePath)),
    const SizedBox(height: ZenSpacing.sectionGap),
    Text('Welcome Gimli', style: zen.typography.display),
  ],
);
```

`zen_ui` uses `material_ui`, not `package:flutter/material.dart`. Never import the framework's Material library next to it.

## What's inside

| | |
|---|---|
| **Theme** | `ZenTheme.materialTheme()` (the `ThemeData`), `ZenTheme.of(context)` (the tokens), `ZenThemeData` (a `ThemeExtension` with `ZenColors` and `ZenTypography`) |
| **Tokens** | `ZenColors` (9 role colors and 2 gradients), `ZenTypography` (9 type roles in Nunito), `ZenSpacing`, `ZenRadii`, `ZenMotion`, `ZenSizes`, `ZenOpacity` |
| **Building blocks** | `ZenRingedCircle`, `ZenRingedPill`: the signature ring and its states (selected, pressed, focus, error); `ZenPressable`: tapping, keyboard focus, disabled and semantics |
| **Components** | `ZenAppBar`, `ZenIconButton`, `ZenBackButton`, `ZenToggleCircle`, `ZenRoundButton`, `ZenChip`, `ZenDropdown<T>`, `ZenTextField`, `ZenTimeField`, `ZenAvatar`, `ZenSelectedBadge`, `ZenProgressRing`, `ZenBarChart`, `ZenConfetti`, `ZenBadge`, `ZenSpinner`, `ZenLoadingScreen` |
| **Font** | Nunito Regular, Italic and Bold, registered as `packages/zen_ui/Nunito` |

## Agent skill

The package ships an [Agent Skill](https://agentskills.io) in `skills/zen-ui-usage/` that teaches coding agents to build UI with zen_ui. Install it into an app that depends on this package:

```bash
dart run skills@ get zen_ui
```

Run it again after the skill changes. Check the skill with `dart run skills_lint@ -d skills`.

## Develop

- The package depends on `flutter`, `material_ui` and `confetti` (for `ZenConfetti`) only. It never imports the app: no domain types, repositories or English app strings (labels are parameters).
- One public widget per file in `lib/src/components/`, exported from `lib/zen_ui.dart`. Every public member has a doc comment (`public_member_api_docs`).
- A new component, or a look that DESIGN.md doesn't define yet, is a proposal first: design it as a mock-up in `widgetbook/lib/proposed.dart`, ask the developer for approval, and build it here only after approval (see DESIGN.md › Proposed).
- Run `flutter analyze` and `flutter test` here. The golden tests in `test/goldens/` are made on macOS. `ZenConfetti` has no golden, because its particles are random. After an intended visual change, run `flutter test --update-goldens test/goldens` and review the images. Elsewhere, skip them with `flutter test --exclude-tags golden`.
- Note each change in [CHANGELOG.md](CHANGELOG.md), and update the skill when the public API changes.
