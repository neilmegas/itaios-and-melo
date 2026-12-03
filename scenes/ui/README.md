# scenes/ui: UI scenes

One `.tscn` per script in `src/ui/`, with the same PascalCase name (for example `DialogueBox.tscn` pairs with `DialogueBox.gd`).
Textures are assigned at runtime through `AssetLoader`, never baked into the scene as `ext_resource`.

Written:
- `SmartCursor.tscn`: instanced by `scenes/core/BaseRoom.tscn`, so every room has it.
- `DialogueBox.tscn`: created once by the DialogueManager autoload, so it is shared by every room.
- `DetectiveScroll.tscn`: instanced by `scenes/core/BaseRoom.tscn`, so every room has it.

See `CLAUDE.md` at the project root for the full contract.
