# For AI-agents
## Architecture
Before making any code changes, read `ARCHITECTURE.md` to understand the project structure, layer responsibilities and naming conventions.

After you have implemented the changes, always check the `ARCHITECTURE.md` file, if you need to change, or add text to one of the existing chapters that are defined there (for example when you add a feature folder, repository, service, storage key, `zen_ui` component or test, or change a convention). Don't copy the patterns listed under its "Known deviations" chapter, and remove an item there once the code no longer deviates.

When a change affects what users see, also check whether the Screens chapter in `README.md` needs to be updated.

## Design
Before you create or change anything users see (a screen, a component in the `zen_ui` package in `packages/zen_ui`, a color, a text style or an icon), read `DESIGN.md`. Build from `zen_ui`: its colors, type roles, spacing and components. Reuse an existing component before you create a new one, and follow the "Building a new component" checklist in `DESIGN.md` for a new one. `zen_ui` never imports the app (`package:meditate_app`): a widget that only one feature uses stays in that feature's `widgets/` folder.

### New components and looks: propose first, then build
When you implement a UI feature and find that it needs a component that doesn't exist yet, or a look that `DESIGN.md` doesn't define (a new state, color, size or Material part), stop the implementation and follow this flow:
1. **Design it first.** Write the proposal in the "Proposed" chapter of `DESIGN.md` with the next free number, and build a mock-up in `widgetbook/lib/proposed.dart` (use `ProposalPage` and `ProposalCompare`). Build it from the existing tokens and the signature look. Don't add it to `packages/zen_ui` and don't use it in a screen yet.
2. **Ask the developer for approval.** Say what the feature needs, what you propose and where to see it in Widgetbook (`cd widgetbook && flutter run -d chrome`, folder "Proposed"), then wait.
3. **Build it only after approval,** with the changes the developer asked for: move it into `packages/zen_ui` following the "Building a new component" checklist in `DESIGN.md`, mark the proposal *Adopted*, move its demo to `widgetbook/lib/components.dart` and remove it from `proposed.dart`. Then continue the feature.

### After the change
After you have implemented the changes, update `DESIGN.md` when you add or change a color, type role, spacing value, icon, component or screen pattern. Every new or changed component in `packages/zen_ui` also needs its use cases in `widgetbook/lib/components.dart` and tests in `packages/zen_ui/test`, and a change to a color or type role also goes in `widgetbook/lib/foundations.dart`. When the public API of `zen_ui` changes, also update its agent skill (`packages/zen_ui/skills/zen-ui-usage/SKILL.md`) and its `CHANGELOG.md`. Run `flutter analyze` and `flutter test` in `packages/zen_ui` and `widgetbook/` as well as in the app root. Don't copy the patterns listed under the "Known deviations" chapter of `DESIGN.md`, and remove an item there once the code no longer deviates.

## Product requirements
Before changing app behaviour, read `PRD.md` to understand what the app does today, especially the functional (`FR-*`) and non-functional (`NFR-*`) requirements and the known limitations (`KL-*`) of the area you are working on.

After you have implemented the changes, update `PRD.md` so it keeps describing the app as it behaves: edit the affected requirements, add new ones with the next free ID in their area, update or remove the related known limitations, and update the version and date in the document header. Never renumber or reuse an ID: mark a dropped requirement as *Removed* instead.

## Changelog
After you have implemented the changes, summarize the work in one sentence under the `## Next release` heading at the top of `CHANGELOG.md`. If that heading is missing, add it above the latest version.
