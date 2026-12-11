# Design

The design rules of the Meditate App: what the app looks like, which components to use, and how to build new components and screens so they fit in. For how the code is organised, see [ARCHITECTURE.md](ARCHITECTURE.md). For what the app does, see [PRD.md](PRD.md).

**Sources of truth.** The design system is the local package **`zen_ui`** in [`packages/zen_ui`](packages/zen_ui). Values live in its code: colors in [`ZenColors`](packages/zen_ui/lib/src/theme/zen_colors.dart), type roles in [`ZenTypography`](packages/zen_ui/lib/src/theme/zen_typography.dart), the theme in [`ZenTheme`](packages/zen_ui/lib/src/theme/zen_theme.dart), spacing, radii, motion and sizes in [`lib/src/foundation`](packages/zen_ui/lib/src/foundation), components in [`lib/src/components`](packages/zen_ui/lib/src/components). [Widgetbook](#widgetbook) shows them live. This document holds the rules for using them. If this document and the code disagree, one of them is wrong: fix it, or list the difference under [Known deviations](#known-deviations). The package's agent skill, [`skills/zen-ui-usage`](packages/zen_ui/skills/zen-ui-usage/SKILL.md), is the short version of this document for writing code.

**Rule words.** *Must* and *never* are hard rules. *Prefer* means: do this unless you have a reason, and write that reason down. *Proposed* marks a look that waits for the developer's approval (see [Proposed](#proposed)).

## Principles

The design follows the product principles in the PRD (*calm, simple, private, free, offline*). In the UI that means:

1. **Calm.** Soft pastel surfaces, one dark ink color, no shadows, no sharp corners. Motion is slow and gentle; nothing flashes, bounces or shakes. Red appears only as a tiny status dot. The one exception is a completed goal (the end of a meditation session): it gets one short burst of colourful confetti (`ZenConfetti`), never looped.
2. **Round.** Everything is a circle or a pill, framed by a light green ring. This is the app's signature (see [The signature look](#the-signature-look)).
3. **Few, large controls.** A screen has one main element (an avatar, the water circle, a toggle) and a handful of controls under or beside it. Prefer showing the options (chips) over hiding them, as long as they fit.
4. **One look everywhere.** Screens are built from the `zen_ui` components. A screen never restyles a component or invents its own colors, sizes or text styles.
5. **Accessible by default.** Every control has a screen-reader name and state, and layouts survive larger text and both orientations (see [Accessibility](#accessibility)).

## Using zen_ui

```dart
import 'package:material_ui/material_ui.dart';
import 'package:zen_ui/zen_ui.dart';

MaterialApp(theme: ZenTheme.materialTheme(), ...); // in main.dart

final zen = ZenTheme.of(context);                  // in a build method
Text(viewModel.greeting, style: zen.typography.display);
const SizedBox(height: ZenSpacing.sectionGap);
```

| Token | Read it with | Varies per theme |
|---|---|---|
| Colors | `ZenTheme.of(context).colors` (a `ZenColors`) | Yes |
| Type roles | `ZenTheme.of(context).typography` (a `ZenTypography`) | Yes |
| Spacing | `ZenSpacing.…` | No (`static const`) |
| Corner radii | `ZenRadii.…` | No |
| Durations and curves | `ZenMotion.…` | No |
| Size limits | `ZenSizes.…` | No |
| Opacities | `ZenOpacity.…` | No |

- `ZenTheme.materialTheme()` builds the Material `ThemeData` from the tokens and carries them as the `ZenThemeData` extension. `ZenTheme.of(context)` reads that extension, and falls back to `ZenThemeData.light` without one.
- There is one theme, `ZenThemeData.light`. A dark theme (KL-14) would be a second `ZenThemeData` with its own `ZenColors`; the structure is ready, the palette isn't.
- Import only `package:zen_ui/zen_ui.dart`, never a file under `src/`.

## Foundations

### Color

Use colors only through `ZenTheme.of(context).colors`. Never write a `Color(0x…)` or `Colors.…` in a screen or component (the one exception is below).

| `ZenColors` | Hex | Role | Use for |
|---|---|---|---|
| `canvas` | `#ADB2D4` | Canvas (lavender) | Background of every screen and app bar. Thin inner border of rings and pills. Dark end of the gradient. |
| `frame` | `#D5E5D5` | Frame (light green) | Outer ring of circles and pills. Fill of `ZenSelectedBadge`. Middle of the gradient. Dial of the time picker. |
| `highlight` | `#EEF1DA` | Light (cream) | Light start of the gradient. |
| `ink` | `#24263D` | Ink (navy) | All text and icons. Fill and border of a selected or active control. Progress indicators. Snack bar background. |
| `onInk` | `#EEF1DA` | Cream on ink | Text and icons on an ink fill (selected or active state, snack bars). The same value as `highlight`. |
| `accent` | `#C7D9DD` | Accent (blue-grey) | Only the wave crest of the water illustration. |
| `menuSurface` | `#FFFFFF` | Menu surface | Popup menus, dropdown lists, the time picker and dialogs. |
| `attention` | `#93000A` | Attention (red) | Small markers only: the `ZenBadge` dot, the inner border of a field in error and its error icon. |
| `attentionSurface` | `#FFDAD6` | Attention surface | Background of something that needs attention. Not used. |

The ring and pill gradients are `colors.circleGradient` and `colors.pillGradient` (see [The signature look](#the-signature-look)).

Contrast (WCAG): ink on lavender 7.1:1, on light green 11.3:1, on cream 12.8:1, on white 14.8:1; cream on ink 12.8:1. So every pairing of ink and surface above passes AAA (7:1) for text. The red dot on lavender is 4.5:1, enough for a non-text marker (3:1).

Rules:
- Text and icons are `ink`, or `onInk` on an ink fill. Never put text on light green or lavender in another color.
- Never use red for text or large areas. To show that something is on, use a badge together with a label or tooltip that says so.
- Need a new color? Add it to `ZenColors` with a role name (not a name like `lightBlue`), including `copyWith`, `lerp`, `==` and `hashCode`; add it to the table above and to the palette in `widgetbook/lib/foundations.dart`. A new color is a proposal until approved (see [Proposed](#proposed)).
- Opacity: only the three `ZenOpacity` values. `hint` (70%) for hint text in ink, at least 4.5:1 on the light end of a pill; `disabled` (40%) for a whole disabled control; `pressedOverlay` (10%) for the ink overlay of a pressed control. Don't add other tints.

**Exception: illustration colors.** `WaterPainter` (in the app, `lib/ui/water_intake/widgets/`) uses four private colors for the water and its white label (`_waterTop`, `_waterBottom`, `_waterBack`, `_lightLabel`), taken one-to-one from its SVG source in `source_images/water_intake_source_files/`. Its ink, wave crest and label font come from the theme. Only an illustration ported from a design file in `source_images/` may do this, with a comment that names the source. Anything users interact with, or that another widget could reuse, gets a `ZenColors` entry.

**Exception: confetti.** `ZenConfetti` draws its particles in the colourful colours of the `confetti` package by default: a completed goal may be festive (P9). It doesn't name a colour itself. A calmer burst passes its own `colors`, taken from `ZenColors`.

**Material parts.** `ZenTheme.materialTheme()` maps the tokens onto the Material `ColorScheme` (`primary` is ink, `error` is attention, and so on) and styles the app bar, snack bar, popup menu, time picker, dialog, progress indicator and icons. A Material widget the theme doesn't style yet (a switch, a bottom sheet) gets generated colors that don't match. Before you use one, style it in `materialTheme()`, as a proposal.

### Typography

The only font is **Nunito**, bundled by `zen_ui`: **Regular (400)**, **Italic (400)** and **Bold (700)**. It is registered as `packages/zen_ui/Nunito`, and every type role sets `package: 'zen_ui'`.

| `ZenTypography` | Size | Weight | Used for |
|---|---|---|---|
| `display` | 28 | Bold | Greeting on Home, water amount, session timer |
| `title` | 24 | Bold | App bar title |
| `value` | 20 | Bold | The time inside a `ZenTimeField` |
| `heading` | 18 | Bold | Section labels (`Active between`), the hint under a toggle |
| `control` | 16 | Bold | Text in a text field or dropdown, the session duration |
| `body` | 16 | Regular | Running text |
| `chip` | 14 | Bold | `ZenChip` label |
| `note` | 14 | Regular | Secondary explanations, such as the "Notifications are blocked" hint |
| `caption` | 12 | Regular | Small label above a value (`From`, `Until` in a `ZenTimeField`) |

Scaled roles: the `ZenToggleCircle` label is `chip` at 9% of the circle's diameter (at least 14). The percentage in `WaterIntakeView` is `display`'s font, Bold, at 46 in the illustration's own coordinates, scaled with the circle.

Rules:
- Use only the roles above, as `zen.typography.<role>`. Never write `TextStyle(fontSize: …)` or `fontFamily: 'Nunito'` in a screen.
- To recolor a role (`onInk` on an ink fill), use `role.copyWith(color: …)`. Never change a role's size or weight in a screen.
- A role sets only size, weight, color and font. Line height and letter spacing still come from the surrounding Material text style, as they always did.
- When you replace the default text style instead of merging with it (`AnimatedDefaultTextStyle`, `TextPainter`), start from a role, so the font comes along.
- Only Regular and Bold are bundled: other weights are drawn with the closest file, so don't use them.
- Italic is bundled but not used yet. Keep it for quotes or similar running text.
- A new role goes in `ZenTypography` (with `roles`, `copyWith`, `lerp`, `==` and `hashCode`), this table and the Typography page in `widgetbook/lib/foundations.dart`.

### Spacing

Use only `ZenSpacing`. Prefer the alias when it names what you're doing.

| `ZenSpacing` | Value | Used for |
|---|---|---|
| `s4` | 4 | Outer ring of a `ZenChip` |
| `s8`, `chipGap` | 8 | Gap between chips (`Wrap` `spacing` and `runSpacing`); section label to its control; vertical padding inside a pill; a note under a hint |
| `s12`, `pairGap` | 12 | Gap between two controls side by side (the two `ZenTimeField`s); icon to text inside a pill |
| `s16`, `listScreenPadding` | 16 | Horizontal padding inside a pill; screen padding of scrolling screens (User settings, Pick an avatar) |
| `s20`, `stackGap` | 20 | Gap between stacked full-width controls (the dropdowns on Home, the fields in User settings); gap between avatars in the grid |
| `s24`, `sectionGap` | 24 | Main element to its label (circle to amount, toggle to hint, avatar to greeting); gap between sections of controls |
| `s32`, `screenPadding`, `mainGap` | 32 | Screen padding of focused screens (Home, Water intake, the alerts); gap between the main element and the controls, in both orientations; chips to buttons |
| `s48`, `buttonPairGap` | 48 | Gap between a pair of round buttons (− and +) |
| `chipRunSpacing` | 5 | The `runSpacing` of a `Wrap` of chips: the one value off the scale. A chip is centred in a 48-tall tap area, 3 px taller than the pill, so 5 shows the same 8 px gap between rows as `chipGap`. |

The ring widths of circles and pills are part of the component, not spacing: see [The signature look](#the-signature-look).

### Sizes

| What | Size |
|---|---|
| Max width of a control or column of controls | `ZenSizes.maxContentWidth` (400) |
| Minimum tap target | `ZenSizes.minTapTarget` (48 × 48) |
| Borders | `ZenSizes.border` (1); `ZenSizes.focusBorder` (2) for the inner border of a focused control |
| `ZenBadge` dot | `ZenSizes.badgeDot` (6) |
| `ZenDropdown` default width | 80% of the screen width, between 100 and 300 |
| Dropdown list height | 200 |
| `ZenRoundButton` | At most 120, its icon `min(size × 0.4, 40)`. A pair of − / + buttons is 80. On Home it fills the height left. |
| `ZenChip` | The pill is 45 tall, centred in a tap area of 48 |
| `ZenProgressRing` | At most 300 |
| `ZenConfetti` particles | Soft ovals from 10 × 7 to 18 × 12 (`ZenConfetti.minimumParticleSize`, `maximumParticleSize`) |
| Start again button in the session's completion view | A `ZenRoundButton` of 80, the size of a − / + pair |
| `ZenBarChart` | Fills its parent; 240 high (`ZenBarChart.defaultHeight`) when the height is unbounded. A bar is 60% of its slot, at most 40 wide, and at least a quarter of its width high. On the History screen it is at least 240 high in portrait. |
| `ZenConfirmDialog` | At least 280 and at most `ZenSizes.maxContentWidth` (400) wide |
| Avatar in the Pick an avatar grid | 40% of the screen width, at most 160. Its selected badge is a quarter of that. |
| Icons in app bars and pills | 24 (the default) |

Circular components take their diameter as `size` and derive everything else from it, with a cap, so they work from small to tablet sizes: for example the ring is `min(size × 0.04, 16)`. The main element of a screen takes the largest square that fits (see [Screen layout](#screen-layout)).

### Shape and elevation

- **Circles** (`BoxShape.circle`) for main elements and round buttons. **Pills** for everything else: `ZenRadii.pillOuter` (40) and `ZenRadii.pillInner` (30). Menus, dropdown lists, the time picker and dialogs use `ZenRadii.menu` (30).
- Never use square corners or small radii.
- Borders are `ZenSizes.border` (1 px): `canvas` by default, `ink` on a selected or active control and on `ZenSelectedBadge`, `attention` on a field in error. With keyboard focus, the inner border doubles to `ZenSizes.focusBorder` (2 px) and is `canvas`, also on a selected control; on a field in error it stays `attention`.
- **Flat.** No shadows and no elevation. The theme keeps app bars flat (`elevation: 0`, `scrolledUnderElevation: 0`), also when content scrolls under them. Depth comes from the ring and the gradient.

### Motion

| Kind | `ZenMotion` | Curve | Example |
|---|---|---|---|
| State change | `stateChange` (200 ms) | Linear (the `AnimatedContainer` default) | Chip selected, toggle on or off, focus |
| Press | `press` (100 ms) | Linear | The pressed overlay fading in and out |
| Value change | `valueChange` (900 ms) | `ZenMotion.rise` | Water level after + or − |
| Intro | `intro` (2500 ms), starts after `introDelay` (300 ms) | `ZenMotion.rise` | Water rising when the screen opens |
| View change | `viewChange` (500 ms) | `ZenMotion.rise` | The session's timer ring cross-fading into its completion view (`AnimatedSwitcher`) |
| Celebration | `celebration` (1500 ms of new particles, which then drift down for a few seconds) | — | `ZenConfetti` at the end of a session |
| Ambient loop | 2.4 to 6.5 s per cycle | — | Waves, bubbles and the pulsing drop in `WaterPainter` |
| Shared element | Flutter default | — | `Hero(tag: 'avatar')` from Home to the session |

Rules:
- Animate a component's state change with `AnimatedContainer` and `AnimatedDefaultTextStyle` in `ZenMotion.stateChange`. `ZenRingedCircle` and `ZenRingedPill` already do this for the selected state.
- Ambient loops belong only in illustrations.
- Confetti (`ZenConfetti`) only marks a completed goal, once: never as decoration, never looped.
- Anything longer than a state change must respect the system setting to remove animations: read `MediaQuery.maybeDisableAnimationsOf(context)` and jump to the end state (see `WaterIntakeView`).
- The tag `'avatar'` is taken: use a new `Hero` tag only for another element that really moves between two screens.

### Icons

Use Material icons from `material_ui`, in ink (or `onInk` on ink). Prefer the `_rounded` variant, or `_outlined` for line icons. Use the same icon for the same concept everywhere:

| Concept | Icon |
|---|---|
| Back | `Icons.arrow_back_ios_new_rounded` (use `ZenBackButton`) |
| Menu (Home) | `Icons.menu` |
| Stand-up alert | `Icons.accessibility_new_rounded` |
| Water intake, water goal | `Icons.water_drop_outlined` |
| Water alert | `Icons.notifications_none_rounded` |
| Meditation duration | `Icons.timer_outlined` |
| Meditation sound | `Icons.music_note_rounded` |
| Name | `Icons.self_improvement_rounded` |
| Start, pause | `Icons.play_arrow_rounded`, `Icons.pause_rounded` |
| Start again (a session that ended) | `Icons.replay_rounded` |
| Add, remove | `Icons.add_rounded`, `Icons.remove_rounded` |
| Start time, end time | `Icons.wb_sunny_outlined`, `Icons.nights_stay_outlined` |
| Selected | `Icons.check` |
| Dropdown | `Icons.keyboard_arrow_down_rounded` |
| Previous, next (week) | `Icons.chevron_left_rounded`, `Icons.chevron_right_rounded` |
| History (which habit it shows) | `Icons.bar_chart_rounded` |

Add a row when you give a new concept an icon.

## The signature look

Every circle and pill is built the same way:

```
┌─ outer ring: frame (light green) fill ────────────────────┐
│  ┌─ inner shape: 1 px canvas border ───────────────────┐  │
│  │  gradient highlight → frame → canvas,                │  │
│  │  from top left to bottom right                       │  │
│  │                   ink content                        │  │
│  └──────────────────────────────────────────────────────┘  │
└────────────────────────────────────────────────────────────┘
```

Two building blocks in `zen_ui` draw it, **`ZenRingedCircle`** and **`ZenRingedPill`**, and a third, **`ZenPressable`**, makes it a control. Never rebuild this look or these states by hand: use a component, or build a new one on these three.

| | `ZenRingedCircle` | `ZenRingedPill` |
|---|---|---|
| Outer shape | Circle, diameter `size` | `ZenRadii.pillOuter` |
| Ring width (outer padding) | `ZenRingedCircle.ringWidth(size)` = `min(size × 0.04, maxRingWidth)`; `maxRingWidth` is 16 (8 in `ZenRoundButton`) | `ZenRingedPill.ringWidth` (5), or `ZenSpacing.s4` with `compact: true` |
| Inner shape | Circle, 1 px `canvas` border | `ZenRadii.pillInner`, 1 px `canvas` border |
| Gradient | `colors.circleGradient`: highlight, frame, canvas | `colors.pillGradient`: highlight, highlight, frame, frame, canvas (stays light longer across the width) |
| Content padding | `innerPadding`, proportional (15% of `size` in `ZenToggleCircle`) | `padding`, usually 16 horizontal and 8 vertical |
| Options | `image` instead of the gradient (avatars); `ringBasis` to compute the ring from another size | `bordered: false` when a Material input draws the same border itself (text field, dropdown) |
| States | `selected`, `pressed`, `focused` | `selected`, `pressed`, `focused`, `error` |
| Used by | `ZenAvatar`, `ZenRoundButton`, `ZenToggleCircle`, `ZenProgressRing`, `WaterIntakeView` | `ZenTextField`, `ZenDropdown`, `ZenTimeField`, `ZenChip`, the bars of `ZenBarChart` |

States:

| State | Look | Animation |
|---|---|---|
| Default | Gradient, 1 px `canvas` inner border, `ink` content | — |
| Selected or active | Solid `ink` fill and border, no gradient, `onInk` content | `stateChange` |
| Pressed | While a finger is down, the inner shape darkens with ink at `ZenOpacity.pressedOverlay` (10%), under the content. No ripple, no movement. | `press` |
| Focus | With a keyboard or switch access, the inner border doubles to 2 px and is canvas (lavender), also on a selected control, where it stands out on the ink fill (7.1:1). In error it stays red. No extra outline. Never shown after a touch. A text field and a dropdown show it while they are focused. | `stateChange` |
| Error | The inner border turns `attention` (red). The outer ring stays `frame`. A text field shows what to fix under it (see [`ZenTextField`](#zentextfield)). | `stateChange` |
| Disabled | The whole control at `ZenOpacity.disabled` (40%), not tappable, not focusable, announced as disabled | — |

No state changes a component's size: the focus border is drawn over the inner shape's edge.

Don't invent a state in a screen: a new state is a proposal first, then goes into the building blocks, this table and Widgetbook.

## Components

All components live in [`packages/zen_ui/lib/src/components`](packages/zen_ui/lib/src/components), one per file, and each has a page in Widgetbook. Reuse them before creating something new.

### Choosing a component

| You need… | Use |
|---|---|
| A screen's app bar | `ZenAppBar` |
| Navigation or a shortcut in the app bar | `ZenIconButton` |
| A back button outside an app bar | `ZenBackButton` |
| The screen's main on/off switch | `ZenToggleCircle` |
| A round action with an icon (start, add, remove) | `ZenRoundButton` |
| One choice out of a few short options (up to about 6) that fit on screen | `ZenChip`s in a centred `Wrap` |
| One choice out of a longer list, or options with long labels | `ZenDropdown` |
| Free text | `ZenTextField` |
| A time of day | `ZenTimeField`, which opens `showTimePicker` |
| The user's avatar, also in a picker | `ZenAvatar` |
| A check mark on a chosen item that isn't an avatar | `ZenSelectedBadge` |
| Progress of a timer, with content inside | `ZenProgressRing` |
| Values per day or category, compared as bars (minutes per day of a week) | `ZenBarChart` |
| A short celebration when a goal is reached (a session ran to its end) | `ZenConfetti`, over the screen |
| A confirmation before an action that can't be undone (leaving a meditation session) | `ZenConfirmDialog` |
| "This keeps running in the background" on an icon | `ZenIconButton(badgeVisible: true)`, or `ZenBadge` around another child |
| Loading inside a screen | `ZenSpinner` |
| Waiting for app-wide data at start | `ZenLoadingScreen` |
| The signature look and states for a new component | `ZenRingedCircle`, `ZenRingedPill`, `ZenPressable` |
| Progress toward the daily water goal | `WaterIntakeView` (a feature widget in the app) |

Every ringed control (`ZenChip`, `ZenRoundButton`, `ZenToggleCircle`, `ZenTimeField`, a tappable `ZenAvatar`, `ZenTextField` and `ZenDropdown`) takes **`enabled`** (default `true`) for the disabled state. A `ZenIconButton` is disabled without `onPressed`, at the same 40%.

### `ZenAppBar`

The flat app bar on the canvas: a back button, a title in the `title` role, and actions. [`zen_app_bar.dart`](packages/zen_ui/lib/src/components/zen_app_bar.dart)
- **Use for:** every screen's app bar: `Scaffold(appBar: const ZenAppBar(title: 'User settings'))`.
- **Parameters:** `title` (sentence case), `leading` (replaces the back button), `actions` (`ZenIconButton`s), `showBack` (default `true`).
- **Layout:** Home passes its menu as `leading` and has no title. The meditation session has no app bar (see [Scaffold and app bar](#scaffold-and-app-bar)).
- **Accessibility:** the back button reads "Back".

### `ZenIconButton`

An ink icon button with a tooltip and an optional red dot. [`zen_icon_button.dart`](packages/zen_ui/lib/src/components/zen_icon_button.dart)
- **Use for:** actions in an app bar, and small icon actions such as play and pause in the session.
- **Parameters:** `icon`, `tooltip` (required), `onPressed`, `badgeVisible`.
- **States:** without `onPressed` it is disabled: drawn at `ZenOpacity.disabled` (40%), not tappable. Use it for an action that can't be used now, such as › at the current week.
- **Accessibility:** the tooltip is its name, so it must also say the state the badge shows: "Stand-up alert (on)". A disabled button is announced as disabled.

### `ZenBackButton`

The back arrow, in ink. [`zen_icon_button.dart`](packages/zen_ui/lib/src/components/zen_icon_button.dart)
- **Use for:** going back where there is no `ZenAppBar`, such as at the top left of the meditation session.
- **Parameters:** `onPressed` (defaults to `Navigator.maybePop`).
- **Accessibility:** reads "Back" (the localized back tooltip).

### `ZenToggleCircle`

A large on/off circle with an icon above a label. [`zen_toggle_circle.dart`](packages/zen_ui/lib/src/components/zen_toggle_circle.dart)
- **Use for:** the main on/off switch of a feature screen (the stand-up and water alerts).
- **Parameters:** `size`, `active`, `icon`, `label` (the state, e.g. "On"), `onTap`, `semanticLabel` (what it turns on or off; the screen title), `enabled`.
- **States:** off has the gradient and ink content; on is ink with `onInk` content, in `ZenMotion.stateChange`.
- **Accessibility:** announced as a toggle button with `semanticLabel` and its state. Content scales down to fit small sizes.

### `ZenRoundButton`

A circular button with the signature ring and an icon. At most 120. [`zen_round_button.dart`](packages/zen_ui/lib/src/components/zen_round_button.dart)
- **Use for:** a round action: start the session, add or remove water.
- **Parameters:** `size`, `icon`, `semanticLabel` (required: the action, e.g. "Add 200 ml"), `onTap`, `enabled`.
- **Layout:** the icon is sized by the component: `min(size × 0.4, 40)`. A pair sits `ZenSpacing.buttonPairGap` apart.
- **Accessibility:** the whole circle is tappable and is announced as a button with `semanticLabel`.

### `ZenChip`

A compact pill that can be selected. [`zen_chip.dart`](packages/zen_ui/lib/src/components/zen_chip.dart)
- **Use for:** a single choice out of a few short options that all fit on screen (water volumes, alert intervals). Put the chips in a centred `Wrap` with `spacing: ZenSpacing.chipGap` and `runSpacing: ZenSpacing.chipRunSpacing`.
- **Parameters:** `label`, `selected`, `onTap`, `enabled`.
- **States:** selected turns the inner pill ink with `onInk` text, in `ZenMotion.stateChange`.
- **Layout:** the pill is 45 tall, centred in a 48-tall tap area.
- **Accessibility:** a button that announces its selected state.

### `ZenDropdown<T>`

A pill dropdown with a leading icon; the list opens on `menuSurface` with a 1 px canvas border and `ZenRadii.menu`. [`zen_dropdown.dart`](packages/zen_ui/lib/src/components/zen_dropdown.dart)
- **Use for:** one choice out of a longer list (duration, sound, water goal). Also for the habit on the History screen, which has only two options today: chosen by the developer, because the list grows with every habit the app adds.
- **Parameters:** `entries` (`DropdownMenuEntry<T>`s), `leadingIcon`, `initialSelection`, `onSelected` (`ValueChanged<T?>`), `expand`, `enabled`.
- **Layout:** 80% of the screen (100 to 300) by default. With `expand: true` it fills its parent: put it in a `ConstrainedBox(maxWidth: ZenSizes.maxContentWidth)` to line up with a `ZenTextField`.
- **Accessibility:** reads its selected value only (see [Known deviations](#known-deviations)).

### `ZenTextField`

A pill text field with a leading icon. At most 400 wide. [`zen_text_field.dart`](packages/zen_ui/lib/src/components/zen_text_field.dart)
- **Use for:** free text, such as the name in User settings.
- **Parameters:** `leadingIcon`, `hintText`, `controller` (owned and disposed by the view model), `onChanged`, `errorText`, `enabled`.
- **States:** the hint is ink at 70%. While focused, the inner border is 2 px. With an `errorText`, the inner border turns red, and under the field a `note` text in ink says how to fix it, after a 16 px `Icons.error_outline_rounded` in `attention`; the outer ring stays light green.
- **Accessibility:** the hint is read while the field is empty. The error text is announced when it appears.

### `ZenTimeField`

A tappable pill with an icon, a small caption and a time. [`zen_time_field.dart`](packages/zen_ui/lib/src/components/zen_time_field.dart)
- **Use for:** choosing a time of day. It only displays `value`: the screen opens `showTimePicker` from `onTap` and passes the result to the view model. The theme styles the picker: `menuSurface` with `ZenRadii.menu`, the hour, minute and dial on `frame`, the hand and the selected values in `ink` with `onInk` text, ink buttons.
- **Parameters:** `leadingIcon`, `caption`, `value` (display-ready, `HH:mm`), `onTap`, `enabled`.
- **Layout:** a start and end time sit side by side, each in an `Expanded`, `ZenSpacing.pairGap` apart.
- **Accessibility:** read as one button, "caption value" (e.g. "From 08:00").

### `ZenAvatar`

A circle with the signature ring around an avatar image, with a check mark when selected. [`zen_avatar.dart`](packages/zen_ui/lib/src/components/zen_avatar.dart)
- **Use for:** the user's avatar on Home, in the session and in the Pick an avatar grid.
- **Parameters:** `size` (diameter), `image` (an `ImageProvider`, e.g. `AssetImage(avatar.imagePath)`), `selected`, `onTap`, `semanticLabel`, `enabled` (in a picker).
- **States:** selected adds a `ZenSelectedBadge` of a quarter of `size` at the bottom right.
- **Layout:** Home and the session share it through `Hero(tag: 'avatar')`.
- **Accessibility:** with `onTap`, a button named `semanticLabel` (the avatar's name) that announces its selected state. Without `onTap` it is decorative, unless you give it a `semanticLabel`.

### `ZenSelectedBadge`

A round check mark: light green fill, 1 px ink border, an ink check at two thirds of its size. [`zen_selected_badge.dart`](packages/zen_ui/lib/src/components/zen_selected_badge.dart)
- **Use for:** marking the chosen item in a grid of options, at the bottom right of the item, a quarter of its size. `ZenAvatar` adds it by itself.
- **Parameters:** `size` (diameter).

### `ZenProgressRing`

A signature circle with a round-capped ink progress arc along the inside of its ring, and content in the middle. At most 300. [`zen_progress_ring.dart`](packages/zen_ui/lib/src/components/zen_progress_ring.dart)
- **Use for:** the session controls: play/pause, the time passed and the duration.
- **Parameters:** `size`, `progress` (0 to 1), `child`.
- **Layout:** the session puts a `ZenIconButton`, a `display` text and a `control` text in a `Column` with `MainAxisAlignment.spaceEvenly`.

### `ZenBarChart`

A bar chart whose bars are ringed pills standing on the baseline, with round axis steps and texts in the `caption` role. [`zen_bar_chart.dart`](packages/zen_ui/lib/src/components/zen_bar_chart.dart)
- **Use for:** comparing a few values side by side, such as the minutes meditated on each day of a week. Not for a single value (use text) or progress toward a goal (`ZenProgressRing`, `WaterIntakeView`).
- **Parameters:** `values` (one per bar, 0 or more), `labels` (under each bar, "Mon"), `valueLabels` (display-ready, above each bar, "15"; an empty string shows nothing), `semanticLabels` (one per bar), `highlightedIndex` (null for none), `axisLabel` (the unit above the axis, "min").
- **Look:** each bar is a `ZenRingedPill` with the compact 4 px ring, sunk a whole width below the baseline and clipped there: its top is round and its bottom stands square on the baseline. A bar of 0 draws nothing; a bar with a value is at least a quarter of its width high, so a short one still shows the top of its dome. The axis uses whole, round steps (1, 2, 5, 10, 20, 50 …), the smallest that needs at most 5 gridlines, drawn 1 px in `frame`, without a label at 0. The axis label is left out while every value is 0.
- **States:** the highlighted bar is in the selected look (ink), such as today. Highlight only a bar that has a value: an empty bar has nothing to show it on.
- **Text size:** every text is `caption`. When a label doesn't fit its slot, all labels shrink to the size the widest one needs, so they keep one size; the value labels do the same.
- **Motion:** the bars rise from the baseline when they first appear and move to a new height in `ZenMotion.valueChange` with `ZenMotion.rise`; with animations turned off, they jump.
- **Layout:** it fills its parent, so give it a height: `Expanded` in a `Column`, or a `SizedBox`. See the History screen in [Screen layout](#screen-layout).
- **Accessibility:** each bar, with its texts, is one screen-reader item read as its `semanticLabel`: say the label and the value in words, and what the highlight means ("Thursday 3 December, today: 12 minutes"). The axis isn't read.

### `ZenConfetti`

One short burst of confetti that marks a completed goal: soft oval particles that spread out from the top centre and drift down slowly. [`zen_confetti.dart`](packages/zen_ui/lib/src/components/zen_confetti.dart)
- **Use for:** the moment a goal is reached, such as the end of a meditation session. Never as decoration, and never for something the user does often.
- **Parameters:**
  - `active`: whether the goal is reached. Each change from false to true plays one burst, and so does a confetti that starts out active.
  - `alignment`: where the burst starts (default `Alignment.topCenter`).
  - `colors`: the particle colours. The default, null, uses the colourful colours of the [`confetti`](https://pub.dev/packages/confetti) package; pass colours from `ZenColors` for a calmer burst.
- **Look:**
  - Particles are ovals of 10 × 7 to 18 × 12.
  - One burst of `ZenMotion.celebration` (1500 ms): explosive, blast force 3 to 12, gravity 0.06, drag 0.06, 8 particles per emission at a frequency of 0.06, about 50 in all. It never loops.
  - The tuning is fixed in the component, so every celebration looks the same.
- **Layout:** it fills its parent. Put it over the screen in a `Stack` with `Positioned.fill`, under controls that must stay on top (such as `ZenBackButton`).
- **Motion:** with animations turned off it draws nothing, and a burst asked for then is skipped, not played later.
- **Accessibility:** taps go through it, and screen readers skip it. The screen announces the goal itself, such as with a live region.
- **Tests:** it has no golden, because its particles are random and move by the wall clock. Its widget test checks when it plays and with which look.

### `ZenConfirmDialog`

A dialog that asks to confirm an action that can't be undone: the Material dialog as the theme styles it, on the menu surface. [`zen_confirm_dialog.dart`](packages/zen_ui/lib/src/components/zen_confirm_dialog.dart)
- **Use for:** a question before something the user can't take back, such as leaving a running meditation session. Never for information (see [Feedback](#feedback)), and not for a choice that can simply be changed back.
- **Parameters:** `title` (the question, sentence case: "Leave this session?"), `message` (what happens, one or two plain sentences), `confirmLabel` ("Leave"), `cancelLabel` ("Keep meditating"). Open it with `ZenConfirmDialog.show(context, …)`, which returns `true` when the user confirmed and `false` otherwise; pass `useRootNavigator: false` in Widgetbook.
- **Look:** `menuSurface` with `ZenRadii.menu` and a 1 px `canvas` border, flat (no elevation or shadow), the title in `heading` and the message in `body`, 24 around them and 8 between them. The actions are ink text buttons in `control`, at the bottom right: cancel, then confirm. When they don't fit side by side they stack, cancel on top. The barrier is Material's.
- **Layout:** at least 280 and at most `ZenSizes.maxContentWidth` wide, centred over the screen.
- **States:** tapping beside it or going back cancels.
- **Accessibility:** announced as a dialog named after its `title` (also on Android, where Material would say "Alert"). The actions are buttons named by their labels.

### `ZenBadge`

A small red dot inside the top-right corner of its child, where an icon leaves space, so it doesn't cover the icon. [`zen_badge.dart`](packages/zen_ui/lib/src/components/zen_badge.dart)
- **Use for:** showing that something keeps running in the background, such as an alert that is on. In an app bar, use `ZenIconButton(badgeVisible: …)`, which wraps it.
- **Parameters:** `child` (usually an `Icon`), `visible`, `size` (default `ZenSizes.badgeDot`; keep it small).
- **Accessibility:** the dot isn't announced: the button's tooltip must say the state.

### `ZenSpinner` and `ZenLoadingScreen`

An ink spinner, and a canvas screen with the spinner in the middle. [`zen_spinner.dart`](packages/zen_ui/lib/src/components/zen_spinner.dart)
- **Use for:** `ZenLoadingScreen` at the app start, until the user preferences have loaded. While a single screen loads its own data, put `const Center(child: ZenSpinner())` in its body instead.

### `ZenRingedCircle`, `ZenRingedPill` and `ZenPressable`

The building blocks of the signature look and its states; see [The signature look](#the-signature-look). [`zen_ringed_circle.dart`](packages/zen_ui/lib/src/components/zen_ringed_circle.dart), [`zen_ringed_pill.dart`](packages/zen_ui/lib/src/components/zen_ringed_pill.dart), [`zen_pressable.dart`](packages/zen_ui/lib/src/components/zen_pressable.dart)
- **Use for:** building a new component or a feature widget. Screens use the components above instead.
- **How they fit:** `ZenPressable` handles tapping (the whole area), keyboard focus and activation (Enter or Space), the disabled state and the semantics, and rebuilds with `(pressed:, focused:)`. Pass those on to the ringed circle or pill, which draws them:

  ```dart
  ZenPressable(
    onTap: onTap,
    enabled: enabled,
    semanticLabel: semanticLabel,
    excludeSemantics: true,
    builder: (context, states) => ZenRingedCircle(
      size: size,
      pressed: states.pressed,
      focused: states.focused,
      child: ...,
    ),
  )
  ```

### Feature widgets

A widget that only one feature uses stays in that feature's `widgets/` folder in the app, built from `zen_ui` parts, and has a page under "Feature widgets" in Widgetbook.

**`WaterIntakeView`** ([`water_intake_view.dart`](lib/ui/water_intake/widgets/water_intake_view.dart)): the animated water circle, water rising inside a `ZenRingedCircle`, with the percentage in the middle, drawn by `WaterPainter`.
- **Parameters:** `size`, `progress` (intake ÷ goal; above 1 keeps the circle full while the label keeps counting).
- **Motion:** rises from empty on first show (`ZenMotion.intro`), moves to a new level on change (`ZenMotion.valueChange`), waves and bubbles loop; all of it stops when animations are turned off.
- **Accessibility:** read as an image, "Water intake N% of daily goal".

## Screen patterns

### Scaffold and app bar

Every screen is a `Scaffold` with a `ZenAppBar`. Don't set a `backgroundColor`: the theme puts the screen and the app bar on the canvas.

```dart
Scaffold(
  appBar: ZenAppBar(
    title: 'Water intake', // sentence case
    actions: [
      ZenIconButton(
        icon: Icons.notifications_none_rounded,
        tooltip: 'Water alert',
        onPressed: () => Navigator.pushNamed(context, WaterAlertScreen.routeName),
      ),
    ],
  ),
  body: const WaterIntakeBody(),
)
```

- **Home** has no title and no back arrow: `ZenAppBar(leading: HomeMenuButton(), actions: [...])`. The menu is a `PopupMenuButton` with an ink icon; the theme gives it the white surface and radius.
- **The meditation session** has no app bar, so the avatar can fill the screen: a `ZenBackButton` floats at the top left inside the `SafeArea`, above a `ZenConfetti` that fills the screen.
- Shortcuts to other features go in `actions`, with `badgeVisible: true` when that feature runs in the background.

### Screen layout

- Wrap the body in `SafeArea(top: false)` (the app bar already handles the top), then `Padding`: `ZenSpacing.screenPadding` on focused screens with one main element, `ZenSpacing.listScreenPadding` on scrolling lists and grids.
- **Orientation.** Use an `OrientationBuilder`. In portrait, stack the main element and the controls in a `Column`; in landscape, put them side by side in a `Row`. Both have a gap of `ZenSpacing.mainGap`:

  ```dart
  // Portrait
  Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [Flexible(child: Header()), SizedBox(height: ZenSpacing.mainGap), Controls()],
  )
  // Landscape
  Row(
    children: [
      Expanded(child: Center(child: Header())),
      SizedBox(width: ZenSpacing.mainGap),
      Expanded(child: Center(child: SingleChildScrollView(child: Controls()))),
    ],
  )
  ```

- **The main element** takes the largest square that fits: `Flexible` › `AspectRatio(aspectRatio: 1)` › `LayoutBuilder` › `size: min(constraints.maxWidth, constraints.maxHeight)`. Put its label `ZenSpacing.sectionGap` below it.
- **Controls** go in a `Column` of at most `ZenSizes.maxContentWidth` (`ConstrainedBox`), with `crossAxisAlignment: CrossAxisAlignment.stretch`. A section is a `heading` label, `ZenSpacing.s8`, then its control; sections are `ZenSpacing.sectionGap` apart.
- Content that might not fit (landscape controls, settings, grids) scrolls with a `SingleChildScrollView`.
- **A chart screen** (History) has no square main element. In portrait, the habit `ZenDropdown` (default width, `Icons.bar_chart_rounded`) sits on top, with the week switcher (‹ and › `ZenIconButton`s around the week in `heading`) `ZenSpacing.sectionGap` below it; the app bar's title follows the chosen habit ("Hydration history"). Below them the `ZenBarChart` fills the height that is left, and the total sits `ZenSpacing.sectionGap` below it in `display`. The chart is at least `ZenBarChart.defaultHeight` high: when large text leaves less, the screen scrolls instead (`LayoutBuilder` › `SingleChildScrollView` › `ConstrainedBox(minHeight: constraints.maxHeight)` › `IntrinsicHeight` › `Column`, with the chart in `Expanded` › `SizedBox(height: ZenBarChart.defaultHeight)`). In landscape, the chart keeps the full height on the left, and the dropdown, the switcher and the total sit on the right, `ZenSpacing.sectionGap` apart, in a `SingleChildScrollView`.
- **A completion view** (the end of a meditation session) replaces a screen's controls in place, without a dialog or a new route.
  - **Content.** "Well done, {name}" in `display`, `ZenSpacing.s8`, the summary in `body` ("You meditated for 15 minutes"), `ZenSpacing.sectionGap`, then a `ZenRoundButton` of 80 (`Icons.replay_rounded`, "Start again"). The title and the summary are one `Semantics(liveRegion: true)`.
  - **Motion.** The controls cross-fade into it with an `AnimatedSwitcher` in `ZenMotion.viewChange` with `ZenMotion.rise` (no fade with animations turned off), and `ZenConfetti` bursts over the screen at the same moment.
  - **Layout.** The main element (the avatar) stays outside the switcher, so its `Hero` is never duplicated. In portrait the view takes the space under the avatar, never over it; in landscape, the controls' half. It fills that space and scales down with `FittedBox(fit: BoxFit.scaleDown)` when large text doesn't fit, wrapping long text first.
- Never use fixed pixel positions or a size based on the whole screen when a `LayoutBuilder` can give the space that is really available.

### Feedback

- **Rejected input** (e.g. an end time before the start time): a `SnackBar` with one plain sentence. The theme makes it ink with cream text; don't set colors.
- **Settings that couldn't be loaded** at launch: a `SnackBar` with one plain sentence, shown once (see `AppHome` in `main.dart`).
- **A change that couldn't be saved** (a setting, a + or −, a recorded session): a `SnackBar` with one plain sentence that says what is lost, at most one at a time (see `SaveFailureMessenger` in `main.dart`). It reports a moment, so it may go away.
- **Text that needs fixing** while the user types: `ZenTextField(errorText: …)`, one plain sentence that says how to fix it.
- **A lasting problem** (e.g. notifications blocked): a `note` text, centred, under the element it concerns, as long as the problem lasts. Data that couldn't be loaded, so the screen shows a fallback, is one too: a note under the amount on Water intake, under the total in History (`ZenSpacing.s8` below), and under the interval chips of an alert (`ZenSpacing.sectionGap` below, so it doesn't read as one more row of chips). Never a snack bar there: it would go away while the wrong numbers stay.
- **State** (on, selected) shows in the component itself (ink fill), not in a message.
- **A completed goal** (a session that ran to its end): a completion view in the screen itself, with `ZenConfetti` (see [Screen layout](#screen-layout)).
- **An action that can't be undone** (leaving a running session): ask first with a `ZenConfirmDialog`. Ask only when something would be lost: the session's completion view leaves without asking.
- Don't use dialogs for information. A picker (`showTimePicker`) is fine for input.

## Accessibility

- **Every control has a name.** The components label themselves; the screen supplies the words: a `tooltip` on every `ZenIconButton`, a `semanticLabel` on every `ZenRoundButton`, `ZenToggleCircle` and tappable `ZenAvatar`. A new tappable component is built on `ZenPressable`, which announces it as a button. When its content has several parts, give it `excludeSemantics: true` and one `semanticLabel` that reads naturally ("From 08:00").
- **Keyboard and switch access.** Every ringed control can take focus and is activated with Enter or Space; focus shows as a doubled, lavender inner border.
- **States are announced:** `selected:` on choices, `toggled:` on switches.
- **Never rely on color alone.** The red dot always comes with a tooltip or label that says the same.
- **Meaningful drawings** get `Semantics(image: true, label: …)` with the value they show.
- **Charts:** every bar of a `ZenBarChart` gets a `semanticLabel` that says its label and value in words. A text that changes after a tap elsewhere, such as the week between ‹ and ›, is a `Semantics(liveRegion: true)`, so it is announced.
- **Something that happens by itself**, such as the end of a session, is announced with a `Semantics(liveRegion: true)` around its text. Decoration such as `ZenConfetti` isn't read.
- **Motion:** respect the setting to remove animations (see [Motion](#motion)).
- **Text size:** layouts must survive a larger system text size; check with Widgetbook's text-scale addon. Inside a fixed circle, scale the content down with `FittedBox(fit: BoxFit.scaleDown)`. Only text that is part of an illustration (the percentage in `WaterPainter`) may ignore text scaling.
- **Tap targets:** make the whole visible shape tappable (`ZenPressable` does), and keep it at least `ZenSizes.minTapTarget`. When the look must stay smaller, add invisible margin to the tap area, as `ZenChip` does.
- **Contrast:** stick to the color pairs in [Color](#color), which pass WCAG AAA.

## Writing UI text

- Use sentence case for titles, labels and menu items: "User settings", "Pick an avatar", "Remind me every".
- Keep it short and calm: no exclamation marks, no urgency, no blame. "The start time must be before the end time."
- Write units with a space: "200 ml", "1.20 L / 2.00 L", "5 minutes". Write times in 24-hour `HH:mm`: "08:00".
- Texts are prepared by the view model (`amountLabel`, `statusLabel`, `playButtonTooltip`). Components only display strings: they never format values themselves.

## Building a new component

First check [Choosing a component](#choosing-a-component): often a new parameter on an existing component is enough. Only something more than one feature could use belongs in `zen_ui`; otherwise make a [feature widget](#feature-widgets).

**Propose before you build.** When a feature needs a component that doesn't exist yet, stop the feature: design the component as a [proposal](#proposed), show it in Widgetbook, and ask the developer for approval. Build it only after approval, with the changes asked for, using the checklist below. The same goes for a new state, color, size or Material part.

The checklist:

1. **File:** `packages/zen_ui/lib/src/components/zen_<name>.dart`, one public widget per file, named `Zen<Name>`. Export it from `lib/zen_ui.dart`, in alphabetical order.
2. **Imports:** `package:material_ui/material_ui.dart` (or `package:flutter/widgets.dart` when it needs no Material widget) and relative imports of other `src/` files. Never `package:flutter/material.dart`, and never anything from the app (`package:meditate_app`).
3. **Kind:** a `StatelessWidget`, unless it owns an animation or controller. `const` constructor, required parameters first, `super.key` last.
4. **Data in, events out:** take display-ready values (`String`, `double`, `bool`, `IconData`, `ImageProvider`) and callbacks. Never read a provider, view model or repository, and never take a domain enum: `zen_ui` doesn't know the app. Labels are parameters, never English strings in the component. Use typed parameters (a type parameter where it helps, as in `ZenDropdown<T>`), never `dynamic`.
5. **Callbacks** are nullable and named like Flutter's: `onTap`, `onChanged`, `onSelected`, `onPressed`.
6. **Size:** a circular widget takes its diameter as `size` and derives the rest proportionally, with caps. A pill fills its parent's width up to `ZenSizes.maxContentWidth`, or wraps its content.
7. **Look:** read colors and type roles from `ZenTheme.of(context)` and use the `ZenSpacing`, `ZenRadii`, `ZenMotion`, `ZenSizes` and `ZenOpacity` constants. Build the ring on `ZenRingedCircle` or `ZenRingedPill`. A look this document doesn't define yet is a [proposal](#proposed) first.
8. **States:** make it tappable with `ZenPressable`, pass its `pressed` and `focused` on to the ringed block, and give it `enabled`. Animate other state changes in `ZenMotion.stateChange`.
9. **Accessibility:** follow [Accessibility](#accessibility) inside the component, so screens only supply the words.
10. **Doc comments:** a `///` comment on the class and on every public member (the package's `public_member_api_docs` lint checks this). Say what it is, its look in the terms of this document, its states, and what the screen must do (e.g. "open a time picker from [onTap]").
11. **Widgetbook:** add a component to `widgetbook/lib/components.dart` (see [Widgetbook](#widgetbook)).
12. **Tests:** a widget test in `packages/zen_ui/test/components/` for its states, semantics and size rules, using `zenHost` from `test/helpers.dart`, and a golden in `test/goldens/zen_goldens_test.dart`. List the test in the Testing chapter of ARCHITECTURE.md.
13. **This document:** add it to [Choosing a component](#choosing-a-component) and give it a section under [Components](#components), using the template below. Update the table in the package skill, `packages/zen_ui/skills/zen-ui-usage/SKILL.md`, and the package's CHANGELOG.
14. **Check:** run `flutter analyze` and `flutter test` in `packages/zen_ui`, the app root and `widgetbook/`.

```markdown
### `ZenComponentName`

One sentence: what it is and what it looks like. [`zen_file_name.dart`](packages/zen_ui/lib/src/components/zen_file_name.dart)
- **Use for:** when to pick it (and, if it helps, when not to).
- **Parameters:** each parameter, with its unit or format.
- **States:** how each state looks. (Leave out if it has none.)
- **Layout:** how screens place it, e.g. gaps or max width. (Leave out if nothing special.)
- **Accessibility:** what a screen reader announces.
```

## Proposed

Looks that the rules above don't define yet, proposed for the developer's approval. They are shown as mock-ups in Widgetbook's **Proposed** folder (`widgetbook/lib/proposed.dart`), and are not built into `zen_ui` or used in a screen until they are approved.

How a proposal moves on:
1. **Propose.** When a feature needs a new component, or a look this document doesn't define (a state, color, size or Material part), the feature stops. The proposal is added here with the next free number and as a mock-up in `widgetbook/lib/proposed.dart`, built with `ProposalPage` and `ProposalCompare`.
2. **Ask.** The developer is asked for approval, with what the feature needs and where to see the mock-up.
3. **Decide.** Approved, with or without changes: build it into `zen_ui`, move its rules into the chapters above, show it in `components.dart`, remove its mock-up, and mark it *Adopted* here with the date and any changes. Rejected: mark it *Rejected* with the reason, and remove its mock-up. Numbers are never reused.

| # | Proposal | Status |
|---|---|---|
| P1 | States: disabled, pressed, focus and error | *Adopted* 2026-12-05. Disabled and pressed as proposed. Changed by the developer: focus only doubles the inner border (no outline around the ring), and error is a red inner border only (no light red outer ring). See [The signature look](#the-signature-look). |
| P2 | Hint text at 70% ink instead of 50% (4.5:1) | *Adopted* 2026-12-05 |
| P3 | Chips with a 48-tall tap area, `runSpacing` 5 | *Adopted* 2026-12-05 |
| P4 | Round button icon `min(size × 0.4, 40)` | *Adopted* 2026-12-05 |
| P5 | Time picker styled by the theme | *Adopted* 2026-12-05 |
| P6 | Focus border always canvas, also on a selected control | *Adopted* 2026-12-06 |
| P7 | `ZenBarChart`: a bar chart with ringed-pill bars, for the meditation history | *Adopted* 2026-12-06. Changed by the developer: the bars stand square on the baseline (a pill sunk below it) and are at least half their top's radius high, and the labels and value labels shrink as a group to one size. A highlighted bar without a value shows nothing, so the history screen highlights today only once it has minutes. See [`ZenBarChart`](#zenbarchart). |
| P8 | A `ZenIconButton` without `onPressed` at `ZenOpacity.disabled` (40%) | *Adopted* 2026-12-06, as proposed. See [`ZenIconButton`](#zeniconbutton). |
| P9 | A completion view at the end of a meditation session, with a burst of confetti (`ZenConfetti`), for KL-02 | *Adopted* 2026-12-07. Changed by the developer: the confetti is colourful by default (the `confetti` package's colours) instead of the Zen palette, which a screen can still pass as `colors`; the ring cross-fades into the completion view in 500 ms (the new `ZenMotion.viewChange`) instead of 900. See [`ZenConfetti`](#zenconfetti) and the completion view in [Screen layout](#screen-layout). |
| P10 | A confirmation dialog, for leaving a meditation session (KL-06): the Material dialog styled in `materialTheme()` on the menu surface (white, `ZenRadii.menu`, 1 px `canvas` border, flat), the title in `heading`, the message in `body`, and a cancel and a confirm action. **A** (recommended): ink text buttons in `control`, like the time picker. **B**: two full-width ringed pills. Tapping beside it or going back cancels. In `zen_ui` it would become `ZenConfirmDialog` (labels as parameters, returns true or false). | *Adopted* 2026-12-09, as variant A. The dialog is named after its title for screen readers. See [`ZenConfirmDialog`](#zenconfirmdialog). |

## Widgetbook

[Widgetbook](https://widgetbook.io) shows the foundations and every component with live knobs. It's the place to design and check a component before using it in a screen, and to review proposals. Run it with `cd widgetbook && flutter run -d chrome`. How the project is set up (and why it's a separate project) is described in the [Widgetbook chapter of ARCHITECTURE.md](ARCHITECTURE.md#widgetbook).

- **Foundations** (`widgetbook/lib/foundations.dart`): the color palette, the type roles and the spacing scale. Update them with every change to [Color](#color), [Typography](#typography) or [Spacing](#spacing).
- **Components** (`widgetbook/lib/components.dart`): one `WidgetbookComponent` per `zen_ui` component, named exactly like the class, in alphabetical order.
  - A **`Default`** use case with a knob for every parameter that changes the look: a `size` slider with a realistic range, a boolean per state, a string per label.
  - Extra use cases **named after the real situation** (`Volume picker`, `Avatar picker`, `Tap to toggle`) that show the component as a screen uses it. Interactive demos are private `StatefulWidget`s at the bottom of the file.
  - Use real values from the app's domain enums (`WaterVolume.values`, `MeditationDuration.values`), not placeholder text. Load avatar images with `AssetImage(path, package: 'meditate_app')`.
  - Give a component that fills its parent's width a `Padding(16)` and `ConstrainedBox(maxWidth: 400)`, as on the screens.
- **Feature widgets** (`widgetbook/lib/feature_widgets.dart`): the app's feature widgets, such as `WaterIntakeView`.
- **Proposed** (`widgetbook/lib/proposed.dart`): one component per open [proposal](#proposed), named after its number, built with `ProposalPage` and usually `ProposalCompare` to show the current and the proposed look side by side. The folder is hidden while nothing waits for approval.
- **Dialogs and pickers** in a use case must open with `useRootNavigator: false`: the root navigator belongs to Widgetbook's own app, which doesn't provide `material_ui`'s localizations (see the `ZenTimeField` use case "Opens the time picker").
- **Before you're done**, check the component on each device viewport (iPhone 13, Galaxy S20, iPad), at a larger text scale, and in every state.

## Known deviations

Places where the code doesn't follow the rules above yet. Don't copy them into new code. When you fix one, remove it from this list.

- **Icon buttons are Material's.** `ZenIconButton`, `ZenBackButton` and the Home menu button use Material's ripple and focus highlight instead of the Zen pressed and focus looks.
- **Dropdowns without a name.** `ZenDropdown` has no label of its own: a screen reader reads only the selected value, not what the choice is for (KL-13). Fix: a `semanticLabel` parameter.
