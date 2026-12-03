# scenes/ui: UI scenes

- `SmartCursor.tscn` (CanvasLayer 120). Rooms create one automatically if none exists yet; a later HUD stage will own a single global one.
- One `.tscn` per script in `src/ui/`, with the same PascalCase name.

Textures are assigned at runtime through `AssetLoader`, never baked into the scene as `ext_resource`.

See `CLAUDE.md` at the project root for the full contract.
