# data/ch1: Chapter 1 content

Chapter 1, "The Case of the Backwards Stamp" (Stage 7). Schemas: CLAUDE.md sections 10, 18, 20 and 22.
The dialogue is the owner's script, word for word; CLAUDE.md §22 lists the 67 connecting lines
that are not in it, waiting for the owner's approval.

- `chapter.json`: the chapter's number, title, `complete_flag` (`ch1_complete`) and the `pronunciation_guide`.
- `items.json`: the seven satchel items (`item_honey_figs` … `item_shard_bag`).
- `combinations.json`: Meidias's Real Kiln-Stamp + Soft Red Attic Clay = Real Clay Stamp Impression, plus the
  chapter's fallback lines.
- `rooms.json`: the seven rooms, their City Map pins, and every hotspot's name, sound and lines.
- `clues.json`, `suspects.json`, `myths.json`: the Detective Scroll's three tabs.
- `inspections.json`: the Potter's Eye close-up of the Pavilion shard (`inspect_forged_shard`).
- `hints.json`: Melo's three-tier hints, one objective per step of the case.
- `flashbacks.json`: the storybook flashback of how Itaios and Melo met (`ch1_origin_memory`).
- `minigames.json`: the Vase Reconstruction mini-game (`ch1_vase_reconstruction`, the chicken decoy).
- `dialogue/`: one JSON file per conversation (see its README).

Check everything with `python3 tools/validate_data.py`.

See `CLAUDE.md` at the project root for the full contract.
