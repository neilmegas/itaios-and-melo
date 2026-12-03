# src/ui: UI scripts

Written:
- `GameUI.gd`: the persistent UI root. SceneRouter creates it once; it wires the pieces below and decides what the cursor shows.
- `SmartCursor.gd`: the contextual mouse cursor (icon + label, or the held item), CanvasLayer 110.
- `HUD.gd`: the top-left City Map button, CanvasLayer 10.
- `Subtitles.gd`: spoken lines shown above the speaker's head, CanvasLayer 20.
- `ItemSatchel.gd`: the bottom inventory bar (select, combine, deselect), CanvasLayer 30.
- `CityMap.gd`: the fast-travel map, CanvasLayer 30.
- `DetectiveScroll.gd`: the Detective Scroll overlay (Clues tab only for now), CanvasLayer 30.
- `DialogueBox.gd`: the dialogue box, CanvasLayer 20 (owned and driven by the DialogueManager autoload).
- `DebugConsole.gd`: the F9 developer panel, CanvasLayer 100, debug builds only.
- `PortraitFrame.gd`: one portrait frame with its name plate. The DialogueBox has two, so Itaios' and Melo's are identical.
- `PixelUI.gd`: the shared parchment, Greek-key, frame and button look, drawn in code at exact pixel sizes.
- `PixelGlyph.gd`: built-in pixel icons drawn while UI art is missing.

Planned: `PottersEye.gd`, `Settings.gd`, `TitleScreen.gd`.

Each script pairs with a scene of the same name in `scenes/ui/` (`PortraitFrame.gd`, `PixelUI.gd` and `PixelGlyph.gd`
are helpers with no scene). UI runs on its own `CanvasLayer` (layer numbers are in CLAUDE.md). Player-facing text comes
from `data/`, never from code; the DebugConsole is the one developer-only exception.

See `CLAUDE.md` at the project root (sections 3, 17 and 18) for the full contract.
