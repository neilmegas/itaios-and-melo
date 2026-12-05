# data/ch1: Chapter 1 content

The Stage 5 vertical slice, "The Case of the Decoy Amphora" (schemas in CLAUDE.md sections 10 and 20).
It is placeholder-level writing that a real script can replace file by file.

- `chapter.json`: the chapter's number, title and `complete_flag` (the flag that shows the
  Chapter Complete banner).
- `items.json`: the satchel items, including the case items `kiln_stamp`, `red_clay`, `test_print`
  and `painted_shards`.
- `combinations.json`: item + item = result (clay + sponge, kiln-stamp + red clay), plus the chapter's
  witty fallback lines.
- `rooms.json`: the Pottery Workshop and the Kerameikos Courtyard, their City Map pins, and every
  hotspot's name, sound and lines.
- `clues.json`, `suspects.json`, `myths.json`: the Detective Scroll's three tabs.
- `inspections.json`: the Potter's Eye close-ups (the broken amphora and the stamped shard).
- `hints.json`: Melo's three-tier hints, one objective per step of the case.
- `flashbacks.json`: the storybook flashback of how Itaios and Melo met.
- `minigames.json`: the Vase Reconstruction mini-game.
- `dialogue/`: one JSON file per conversation (see CLAUDE.md section 18).

Check everything with `python3 tools/validate_data.py`.

See `CLAUDE.md` at the project root for the full contract.
