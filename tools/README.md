# tools: Python helper scripts (not part of the game build)

This folder contains a `.gdignore` file, so Godot never imports or exports anything in it.

Planned:
- `validate_data.py`: checks every `data/chN/*.json` file (valid JSON, unique IDs, cross-references, matching asset files).
- `export_voice_sheet.py`: exports every dialogue line with its `line_id`, speaker and text as a recording sheet (CSV) for voice actors.

Python 3.10+, standard library only. Run from the project root, for example `python tools/validate_data.py`.

See `CLAUDE.md` at the project root for the full contract.
