# data/ch3: Chapter 3 content

Chapter 3, "The Backwards Sundial & The Sky Dome" (Stage 9). Schemas: CLAUDE.md sections 10, 18, 20 and 24.
The dialogue is the owner's script, word for word; CLAUDE.md §24 lists the connecting lines that are not in it,
waiting for the owner's approval.

- `chapter.json`: the chapter's number, title, `complete_flag` (`ch3_complete`), `first_room`
  (`ch3_sundial_courtyard`, where Chapter 2's "On to Chapter 3!" button leads), `next_title` ("Mount Olympus", the
  next adventure named on the banner) and the `pronunciation_guide`.
- `items.json`: the three satchel items (`item_bronze_mirror`, `item_gear_key`, `item_muses_scroll`).
- `rooms.json`: the six rooms, their City Map pins, and every hotspot's name, sound and lines.
- `clues.json`, `suspects.json`, `myths.json`: the Detective Scroll's three tabs.
- `inspections.json`: the Potter's Eye close-up of the Sundial of Apollo (`inspect_sundial_base`).
- `hints.json`: Melo's three-tier hints, one objective per step of the case.
- `minigames.json`: the Constellation Dome mini-game (`ch3_constellation_dome`: three star-rings, where each one
  starts and where its constellations belong).
- `dialogue/`: one JSON file per conversation (see its README).

There is no `combinations.json` (no items combine in this chapter; Chapter 1's "that doesn't work" lines are used) and
no `flashbacks.json`.

Check everything with `python3 tools/validate_data.py`.

See `CLAUDE.md` at the project root for the full contract.
