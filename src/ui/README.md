# src/ui: UI scripts

Written:
- `GameUI.gd`: the persistent UI root. SceneRouter creates it once; it wires the pieces below and decides what the cursor shows.
- `SmartCursor.gd`: the contextual mouse cursor (icon + label, or the held item), CanvasLayer 110.
- `HUD.gd`: the top-left City Map button, CanvasLayer 10.
- `Subtitles.gd`: spoken lines shown above the speaker's head, CanvasLayer 20.
- `ItemSatchel.gd`: the bottom inventory bar (select, combine, deselect), CanvasLayer 30.
- `CityMap.gd`: the fast-travel map, CanvasLayer 30.
- `DebugConsole.gd`: the F9 developer panel, CanvasLayer 100, debug builds only.
- `PixelGlyph.gd`: built-in pixel icons drawn while UI art is missing.

Planned: `DialogueBox.gd`, `DetectiveScroll.gd`, `PottersEye.gd`, `Settings.gd`, `TitleScreen.gd`.

Each script pairs with a scene of the same name in `scenes/ui/` (`PixelGlyph.gd` is a helper with no scene).
UI runs on its own `CanvasLayer` (layer numbers are in CLAUDE.md). Player-facing text comes from `data/`, never from code;
the DebugConsole is the one developer-only exception.

See `CLAUDE.md` at the project root (sections 3 and 17) for the full contract.
