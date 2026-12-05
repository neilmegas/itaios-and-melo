# tools: Python helper scripts (not part of the game build)

This folder contains a `.gdignore` file, so Godot never imports or exports anything in it.
Python 3.10+, standard library only. Run them from anywhere, for example `python3 tools/validate_data.py`.

- `validate_data.py` (Stage 5): checks every JSON file in `data/` and the room scenes:
  - strict JSON (no comments, no trailing commas, no duplicate keys);
  - unique IDs across all chapters, and unique `line_id`s everywhere;
  - every reference: items, clues, myths, inspections, conversations, flashbacks, mini-games, rooms,
    speakers, and every node a conversation can go to;
  - the shape of each file, and flags that are checked but never set (warnings).

  `--assets` also lists art and audio that is still missing (warnings); `--release` makes those errors.
  The exit code is 1 when there are errors.

Planned:
- `export_voice_sheet.py`: exports every dialogue line with its `line_id`, speaker and text as a recording sheet (CSV) for voice actors.

See `CLAUDE.md` at the project root for the full contract.
