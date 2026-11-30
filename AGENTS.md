# For AI-agents
## Architecture
Before making any code changes, read `ARCHITECTURE.md` to understand the project structure, layer responsibilities, naming conventions and design system.

After you have implemented the changes, always check the `ARCHITECTURE.md` file, if you need to change, or add text to one of the existing chapters that are defined there (for example when you add a feature folder, repository, service, storage key, design-system widget or test, or change a convention). Don't copy the patterns listed under its "Known deviations" chapter, and remove an item there once the code no longer deviates.

When a change affects what users see, also check whether the Screens chapter in `README.md` needs to be updated.

## Product requirements
Before changing app behaviour, read `PRD.md` to understand what the app does today, especially the functional (`FR-*`) and non-functional (`NFR-*`) requirements and the known limitations (`KL-*`) of the area you are working on.

After you have implemented the changes, update `PRD.md` so it keeps describing the app as it behaves: edit the affected requirements, add new ones with the next free ID in their area, update or remove the related known limitations, and update the version and date in the document header. Never renumber or reuse an ID: mark a dropped requirement as *Removed* instead.

## Changelog
After you have implemented the changes, summarize the work in one sentence under the `## Next release` heading at the top of `CHANGELOG.md`. If that heading is missing, add it above the latest version.
