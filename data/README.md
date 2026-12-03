# data: all game content as JSON

- `ui_text.json`: global UI text (cursor hover labels for now).
- One folder per chapter, `chN/`, with `items.json`, `combinations.json`, `clues.json`, `suspects.json`,
  `myths.json`, `hints.json`, `inspections.json`, `rooms.json` and `dialogue/*.json`.

Rules:
- UTF-8, 2-space indent, no comments, no trailing commas (Godot's JSON parser rejects them).
- IDs are lowercase snake_case and unique across **all** chapters.
- Always load through `DataLoader` (`src/core/DataLoader.gd`), so a missing or broken file never crashes the game.
- Schemas are locked in the data stage and enforced by `tools/validate_data.py`.

See `CLAUDE.md` at the project root for the full contract.
