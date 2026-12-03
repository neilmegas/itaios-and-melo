# scenes/ui: UI scenes (planned)

One `.tscn` per script in `src/ui/`, with the same PascalCase name (for example `DialogueBox.tscn` pairs with `DialogueBox.gd`).
Textures are assigned at runtime through `AssetLoader`, never baked into the scene as `ext_resource`.

See `CLAUDE.md` at the project root for the full contract.
