# data: all game content as JSON (one folder per chapter)

Each `chN/` folder holds `items.json`, `combinations.json`, `clues.json`, `suspects.json`,
`myths.json`, `hints.json`, `inspections.json`, `rooms.json` and `dialogue/*.json`.

- UTF-8, 2-space indent, no comments, no trailing commas (Godot's JSON parser rejects them).
- IDs are lowercase snake_case and unique across **all** chapters.
- Schemas are locked in the data stage and enforced by `tools/validate_data.py`.

See `CLAUDE.md` at the project root for the full contract.
