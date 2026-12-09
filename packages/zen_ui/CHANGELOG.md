# Changelog

## 0.5.0

- Added `ZenConfirmDialog`: a dialog that asks to confirm an action that can't be undone, with a title, a message and a cancel and a confirm action as ink text buttons; `ZenConfirmDialog.show` returns whether the user confirmed (`false` when they cancel, tap beside it or go back). A screen reader announces its title as its name.
- `ZenTheme.materialTheme()` styles dialogs: the menu surface, flat, with `ZenRadii.menu`, a 1 px canvas border, the `heading` and `body` roles, and at most `ZenSizes.maxContentWidth` wide.

## 0.4.0

- Added `ZenConfetti`: one short burst of oval confetti from the top centre each time `active` turns true, colourful by default (pass `colors` for a calmer burst), never looped, letting taps through, left out of semantics, and drawing nothing with animations turned off. The package now depends on `confetti`.
- Added `ZenMotion.viewChange` (500 ms), for one view of a screen giving way to another, and `ZenMotion.celebration` (1500 ms), the length of a confetti burst.

## 0.3.0

- Added `ZenBarChart`: a bar chart whose bars are compact ringed pills standing square on the baseline, one highlighted in ink, with round axis steps, labels that shrink together to one size, one screen-reader item per bar, and bars that rise in `ZenMotion.valueChange`.
- `ZenIconButton` without `onPressed` is drawn at `ZenOpacity.disabled`, so a disabled button no longer looks tappable.

## 0.2.0

- Added the disabled, pressed, keyboard-focus and error states: `ZenPressable` (tapping, focus, Enter and Space, disabled and semantics for every ringed control), `pressed`, `focused` and `error` on `ZenRingedCircle` and `ZenRingedPill`, `enabled` on every ringed control, and `errorText` on `ZenTextField`.
- Keyboard focus doubles the inner border in canvas, also on a selected control, so it shows on the ink fill; in error it stays attention.
- Added `ZenOpacity`, `ZenMotion.press`, `ZenSizes.focusBorder` and `ZenSpacing.chipRunSpacing`.
- `ZenTextField` shows its hint in ink at 70% (was 50%), and `ZenChip` takes a 48-tall tap area around its 45-tall pill.

## 0.1.0

- First version, extracted from the Meditate app's `lib/ui/core`: design tokens (`ZenColors`, `ZenTypography`, `ZenSpacing`, `ZenRadii`, `ZenMotion`, `ZenSizes`), the theme (`ZenThemeData`, `ZenTheme`), the signature building blocks (`ZenRingedCircle`, `ZenRingedPill`), the migrated components (`ZenAvatar`, `ZenSelectedBadge`, `ZenRoundButton`, `ZenToggleCircle`, `ZenTextField`, `ZenDropdown<T>`, `ZenTimeField`, `ZenChip`, `ZenBadge`, `ZenSpinner`, `ZenLoadingScreen`), the app shell (`ZenAppBar`, `ZenIconButton`, `ZenBackButton`, `ZenProgressRing`), the Nunito font, widget and golden tests, and the `zen-ui-usage` agent skill.
