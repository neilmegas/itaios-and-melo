# src/ui: UI scripts

Built:
- `SmartCursor.gd`: contextual cursor (pixel icon and hover label); one left click does what it shows.

Planned: `HUD.gd`, `ItemSatchel.gd`, `DialogueBox.gd`, `DetectiveScroll.gd`, `PottersEye.gd`,
`CityMap.gd`, `Settings.gd`, `TitleScreen.gd`, `DebugConsole.gd`.

Each script pairs with a scene of the same name in `scenes/ui/`. UI runs on its own
`CanvasLayer` (layer numbers are in CLAUDE.md). Player-facing text comes from `data/`, never from code.

See `CLAUDE.md` at the project root for the full contract.
