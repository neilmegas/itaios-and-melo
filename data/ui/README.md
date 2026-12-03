# data/ui: game-wide interface text

Text that belongs to the interface rather than to one chapter. Chapter content stays in `data/chN/`.

- `cursor.json`: SmartCursor hover labels, keyed by verb ID
  (`walk`, `look`, `pick_up`, `talk`, `use`, `send_melo`, `go_to`; `default` has no label).
- `dialogue.json`: DialogueBox text: the Clue button, the "new clue" / "new myth" notes
  (`{name}` and `{title}` are filled in), and the "Aha!" and "Hmm..." banners.
- `detective_scroll.json`: Detective Scroll title, tab, prompt, buttons and empty-list messages.
- `speakers.json`: everyone who can speak, keyed by speaker ID: `name` (name plate), `blip`
  (`itaios`, `melo` or `npc`) and optional `blip_pitch` (1.0 = normal, lower = deeper).

- UTF-8, 2-space indent, no comments, no trailing commas.
- A missing file or key never crashes the game: the text is simply left empty and a red error is logged.

See `CLAUDE.md` at the project root for the full contract.
