# src/ui: UI scripts

Written:
- `GameUI.gd`: the persistent UI root. SceneRouter creates it once; it wires the pieces below and decides what the cursor shows.
- `SmartCursor.gd`: the contextual mouse cursor (icon + label, or the held item), CanvasLayer 110.
- `HUD.gd`: the City Map and Scroll buttons, the Melo button and its hint pips, and notes, CanvasLayer 10.
- `Subtitles.gd`: spoken lines shown above the speaker's head, CanvasLayer 20.
- `ItemSatchel.gd`: the bottom inventory bar (select, combine, deselect), CanvasLayer 30.
- `CityMap.gd`: the fast-travel map, CanvasLayer 30.
- `DetectiveScroll.gd`: the Detective Scroll overlay (Clues, Suspects, Myth & History), CanvasLayer 30.
- `PottersEyeOverlay.gd`: Itaios's Potter's Eye close-ups, CanvasLayer 30 (Stage 4).
- `FlashbackOverlay.gd`: the storybook flashback viewer (three panels with captions), CanvasLayer 30 (Stage 5).
- `ChapterComplete.gd`: the "Chapter complete!" banner, CanvasLayer 40 (Stage 5).
- `TitleScreen.gd`: the title screen (New Adventure, Continue, Profiles, Settings, Quit) and its profile, name and
  confirm panels, CanvasLayer 40. It is the main scene (Stage 6).
- `SettingsMenu.gd`: the Settings menu (volumes, text speed, readable font, display), CanvasLayer 40 (Stage 6).
- `AchievementToast.gd`: the "Achievement unlocked!" card, CanvasLayer 10, in GameUI (Stage 6).
- `TitleBackdrop.gd`: the title screen's evening picture over Athens, painted in code until `bg_title.png` exists (Stage 6).
- `DialogueBox.gd`: the dialogue box, CanvasLayer 20 (owned and driven by the DialogueManager autoload).
- `DebugConsole.gd`: the F9 developer panel, CanvasLayer 100, debug builds only.
- `PortraitFrame.gd`: one portrait frame with its name plate. The DialogueBox has two, so Itaios' and Melo's are identical.
- `PixelUI.gd`: the shared parchment, Greek-key, frame and button look, drawn in code at exact pixel sizes.
- `PixelGlyph.gd`: built-in pixel icons drawn while UI art is missing.
- `PixelBlockout.gd`: a pixel-grid stand-in picture (Potter's Eye close-ups while their art is missing).
- `RemarkStrip.gd`: a parchment strip that shows Itaios's and Melo's remarks one line at a time (mini-games, flashback captions).

Planned: a Pause menu.

Each script pairs with a scene of the same name in `scenes/ui/` (`PortraitFrame.gd`, `PixelUI.gd`, `PixelGlyph.gd`,
`PixelBlockout.gd`, `RemarkStrip.gd` and `TitleBackdrop.gd` are helpers with no scene; `AchievementToast.gd` is a node
inside `GameUI.tscn`). UI runs on its own `CanvasLayer` (layer numbers are in CLAUDE.md). Player-facing text comes
from `data/`, never from code; the DebugConsole is the one developer-only exception.

See `CLAUDE.md` at the project root (sections 3, 17, 18, 19, 20 and 21) for the full contract.
