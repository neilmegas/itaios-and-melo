# data/ch4: Chapter 4 content

Chapter 4, "The Court of Mount Olympus" (Stage 10). Schemas: CLAUDE.md sections 10, 18, 20 and 25.
The dialogue is the owner's script, word for word; CLAUDE.md §25 lists the connecting lines that are not in it,
waiting for the owner's approval.

- `chapter.json`: the chapter's number, title, `complete_flag` (`ch4_complete`), `first_room`
  (`ch4_cloud_gates`, where Chapter 3's "On to Chapter 4!" button leads), `next_title` ("The Acropolis", the
  next adventure named on the banner) and the `pronunciation_guide`.
- `items.json`: the four satchel items (`item_winged_pass`, `item_tuning_key`, `item_laurel_seal`, `item_athena_seal`).
- `rooms.json`: the five rooms (region `olympus`, pinned in the City Map's Mount Olympus inset), and every hotspot's
  name, sound and lines.
- `clues.json`, `suspects.json`, `myths.json`: the Detective Scroll's three tabs.
- `inspections.json`: the Potter's Eye close-up through Hephaestus's Celestial Forge-Lens (`inspect_chaos_trinkets`).
- `hints.json`: Melo's three-tier hints, one objective per step of the case.
- `minigames.json`: the Olympian Crest Lock (`ch4_olympian_symbols`: eight Olympians and their symbols, the order of
  the tray and the order Melo helps in).
- `dialogue/`: one JSON file per conversation (see its README).

There is no `combinations.json` (no items combine in this chapter; Chapter 1's "that doesn't work" lines are used) and
no `flashbacks.json`.

Check everything with `python3 tools/validate_data.py`.

See `CLAUDE.md` at the project root for the full contract.
