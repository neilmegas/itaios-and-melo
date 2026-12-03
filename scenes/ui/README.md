# scenes/ui: UI scenes

One `.tscn` per script in `src/ui/`, with the same PascalCase name (for example `DialogueBox.tscn` pairs with `DialogueBox.gd`).
Textures are assigned at runtime through `AssetLoader`, never baked into the scene as `ext_resource`.

Written:
- `GameUI.tscn`: instances everything below. SceneRouter creates it once and keeps it across room changes, so rooms no longer contain a cursor.
- `SmartCursor.tscn`, `HUD.tscn`, `Subtitles.tscn`, `ItemSatchel.tscn`, `DebugConsole.tscn`.
- `CityMap.tscn`: also holds the map's parchment **blockout** (nodes in the `blockout` group), shown only while `art/ui/ui_city_map.png` is missing.
  Region names are Labels under `Root/RegionLabels`, named by region ID; their text comes from `data/ui/hud.json`.

See `CLAUDE.md` at the project root for the full contract.
