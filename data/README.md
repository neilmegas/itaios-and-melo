# data: all game content as JSON (one folder per chapter)

`ui/` holds game-wide interface text: cursor labels, HUD/satchel/map text, dialogue box and Detective Scroll text, the
speaker list, and since Stage 6 the title screen (`title_screen.json`) and Settings menu (`settings.json`) text.

`achievements.json` (Stage 6) lists every achievement: its name, description and what unlocks it (CLAUDE.md section 21).

Each `chN/` folder holds `items.json`, `combinations.json`, `clues.json`, `suspects.json`,
`myths.json`, `hints.json`, `inspections.json`, `rooms.json`, `flashbacks.json`, `minigames.json`, `chapter.json` and
`dialogue/*.json`.

- UTF-8, 2-space indent, no comments (Godot's JSON parser rejects them), no trailing commas (Godot tolerates them, but standard JSON and `tools/validate_data.py` do not).
- IDs are lowercase snake_case and unique across **all** chapters.
- Schemas are locked in the data stage and enforced by `tools/validate_data.py`.

See `CLAUDE.md` at the project root for the full contract.
