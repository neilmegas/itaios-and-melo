# scenes/ui: UI scenes

One `.tscn` per script in `src/ui/`, with the same PascalCase name (for example `DialogueBox.tscn` pairs with `DialogueBox.gd`).
Textures are assigned at runtime through `AssetLoader`, never baked into the scene as `ext_resource`.

Written:
- `GameUI.tscn`: instances everything below except the DialogueBox. SceneRouter creates it once and keeps it across room changes, so rooms no longer contain a cursor or overlays.
- `SmartCursor.tscn`, `HUD.tscn`, `Subtitles.tscn`, `ItemSatchel.tscn`, `DetectiveScroll.tscn`, `DebugConsole.tscn`.
- `PottersEyeOverlay.tscn`: also holds one `PixelBlockout` stand-in picture per inspection (under `Blockouts`), shown only
  while `art/backgrounds/insp_<inspection_id>.png` is missing.
- `FlashbackOverlay.tscn` and `ChapterComplete.tscn` (Stage 5). `GameUI.tscn` also has a `MiniGameManager` node
  (CanvasLayer 30) that loads mini-game scenes from `scenes/minigames/`.
- `CityMap.tscn`: also holds the map's parchment **blockout** (nodes in the `blockout` group), shown only while `art/ui/ui_city_map.png` is missing.
  Region names are Labels under `Root/RegionLabels`, named by region ID; their text comes from `data/ui/hud.json`.
- `DialogueBox.tscn`: created once by the DialogueManager autoload, so it is shared by every room.
- `TitleScreen.tscn` (Stage 6): the main scene. It has its own `SettingsMenu` instance as its last child, so the menu
  draws over the title on the same layer.
- `SettingsMenu.tscn` (Stage 6): the Settings menu. One instance lives in `GameUI.tscn` (Esc or the gear in a game) and one in
  `TitleScreen.tscn`. `GameUI.tscn` also has an `AchievementToast` node (CanvasLayer 10).

See `CLAUDE.md` at the project root for the full contract.
