# data/ui: game-wide interface text

Text that belongs to the interface rather than to one chapter: cursor labels now,
menu and settings text later. Chapter content stays in `data/chN/`.

- `cursor.json`: SmartCursor hover labels, keyed by verb ID
  (`walk`, `look`, `pick_up`, `talk`, `use`, `send_melo`, `go_to`; `default` has no label).
- UTF-8, 2-space indent, no comments, no trailing commas.
- A missing file or key never crashes the game: the label is simply left empty and a red error is logged.

See `CLAUDE.md` at the project root for the full contract.
