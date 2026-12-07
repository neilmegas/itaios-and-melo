# data/ch5: Chapter 5 content

Chapter 5, "The Acropolis & The Great Panathenaea" (Stage 11), the game's finale. Schemas: CLAUDE.md sections 10,
18, 20 and 26. The dialogue is the owner's script, word for word; CLAUDE.md §26 lists the connecting lines that are
not in it, waiting for the owner's approval.

- `chapter.json`: the chapter's number, title, `complete_flag` (`ch5_complete`), `first_room` (`ch5_propylaea`,
  where Chapter 4's "On to Chapter 5!" button leads), `finale` (true: the last chapter shows THE END instead of the
  Chapter Complete banner), `start_items` (`item_athena_seal`, which comes along from Chapter 4) and the
  `pronunciation_guide`.
- `items.json`: Zenon's Chalk Note (`item_zenon_slate_note`), picked up after its close-up.
- `rooms.json`: the four rooms on the Acropolis, and every hotspot's name, sound and lines.
- `clues.json`, `suspects.json`, `myths.json`: the Detective Scroll's three tabs.
- `inspections.json`: the Potter's Eye close-up of Zenon's dropped slate note (`inspect_zenon_note`).
- `hints.json`: Melo's three-tier hints, one objective per step of the case.
- `minigames.json`: the Three Owls Harmony Lock (`ch5_three_owls_lock`: the three relics and their niches, the
  olive-leaf ring, Athena's Seal, and the order Melo helps in).
- `dialogue/`: one JSON file per conversation (see its README).

There is no `combinations.json` (no items combine in this chapter; Chapter 1's "that doesn't work" lines are used) and
no `flashbacks.json`.

Check everything with `python3 tools/validate_data.py`.

See `CLAUDE.md` at the project root for the full contract.
