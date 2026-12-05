# data/ch2: Chapter 2 content

Chapter 2, "The Voice of the Herma" (Stage 8). Schemas: CLAUDE.md sections 10, 18, 20 and 23.
The dialogue is the owner's script, word for word; CLAUDE.md §23 lists the 24 connecting lines
that are not in it, waiting for the owner's approval.

- `chapter.json`: the chapter's number, title, `complete_flag` (`ch2_complete`), `first_room` (`ch2_agora_square`,
  where Chapter 1's "On to Chapter 2!" button leads) and the `pronunciation_guide`.
- `items.json`: the four satchel items (`item_olive_oil`, `item_silver_coin`, `item_scroll_weight`,
  `item_pipe_blueprint`).
- `rooms.json`: the five rooms, their City Map pins, and every hotspot's name, sound and lines.
- `clues.json`, `suspects.json`, `myths.json`: the Detective Scroll's three tabs.
- `inspections.json`: the Potter's Eye close-up of the Herma's base (`inspect_herma_base`).
- `hints.json`: Melo's three-tier hints, one objective per step of the case.
- `minigames.json`: the Agora Pipe mini-game (`ch2_agora_pipes`, 30 tiles, its route and tricky tiles).
- `dialogue/`: one JSON file per conversation (see its README).

There is no `combinations.json` (no items combine in this chapter; Chapter 1's "that doesn't work" lines are used) and
no `flashbacks.json`.

Check everything with `python3 tools/validate_data.py`.

See `CLAUDE.md` at the project root for the full contract.
