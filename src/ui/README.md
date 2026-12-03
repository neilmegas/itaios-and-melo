# src/ui: UI scripts

Written:
- `SmartCursor.gd`: the contextual mouse cursor (icon + short label), on CanvasLayer 110.
- `DialogueBox.gd`: the dialogue box on CanvasLayer 20 (driven by the DialogueManager autoload).
- `DetectiveScroll.gd`: the Detective Scroll overlay on CanvasLayer 30 (Clues tab only for now).
- `PortraitFrame.gd`: one portrait frame with its name plate. The DialogueBox has two, so Itaios' and Melo's are identical.
- `PixelUI.gd`: the shared parchment, Greek-key, frame and button look, drawn in code at exact pixel sizes.

`PortraitFrame` and `PixelUI` are helpers used inside other UI, so they have no scene of their own.

Planned: `HUD.gd`, `ItemSatchel.gd`, `PottersEye.gd`, `CityMap.gd`, `Settings.gd`, `TitleScreen.gd`, `DebugConsole.gd`.

Each script pairs with a scene of the same name in `scenes/ui/`. UI runs on its own
`CanvasLayer` (layer numbers are in CLAUDE.md). Player-facing text comes from `data/`, never from code.

See `CLAUDE.md` at the project root for the full contract.
