# art/characters: in-world character sprites

- One subfolder per character: `itaios/`, `melo/`, then `<npc_id>/`.
- Default frame canvas: **48x64 px**, identical for Itaios and Melo (they are equal partners).
- Animations are horizontal strips, with frames left to right: `<character>_<animation>.png`, for example `itaios/itaios_walk_side.png`.
  The frame count is the strip width divided by 48.
- Draw every frame **facing right**. The game flips it for left.
- The character's feet touch the **bottom-centre** of the frame (that point sits on the floor).
- Do not draw a floor shadow; the game adds one.
- PNG with transparency, exact pixel grid.

Animations used now:

| File | Plays when |
|---|---|
| `itaios/itaios_idle.png` | Itaios stands still |
| `itaios/itaios_walk_side.png` | Itaios walks |
| `melo/melo_idle.png` | Melo hovers in place (the game adds the up-down bob) |
| `melo/melo_fly_side.png` | Melo flies somewhere |
| `<npc_id>/<npc_id>_idle.png` | An NPC stands in a room (for example `meidias/meidias_idle.png`) |

NPCs who stand in rooms so far: Chapter 1 `mother`, `meidias`, `hector`, `exekias`, `sarpedon`; Chapter 2 (Stage 8)
`eleni`, `kallias`, `philon`, `kleon`; Chapter 3 (Stage 9) `thales`, `kleobulina`, `zenon`, `eudoxus`, and `pegasus`;
Chapter 4 (Stage 10) `hermes`, `apollo`, `hephaestus`, `aphrodite`, `athena`, `zeus`, `hera`, `eris`, and `pegasus`
again (in the Cloud Gates' stable); Chapter 5 (Stage 11) `escort_guard` (one Acropolis Guard, used for every guard
in the chapter), and `pegasus`, `hector`, `zenon` and every returning friend again.

**Pegasus is bigger:** his frames are **96x72 px** (the `frame_size` on his nodes in `ch3_starlight_overlook.tscn` and
`ch4_cloud_gates.tscn` and `ch5_propylaea.tscn`), so a
winged horse fits; the frame count is the strip width divided by 96. Everyone else keeps 48x64.

**Stage 12:** every character above has a painted `<id>_idle.png`, one still pose each (the owner's pack has no
multi-frame sheets), so the game moves them in code: breathing, a nod while they talk, and a step bob while walking or
flying (CLAUDE.md §27). Each NPC is drawn at its own size (adults 72-86 px tall, Pegasus 97x100, Argos 43x34), and its
`frame_size` in the room scenes matches. Itaios and Melo stay 48x64. Their `walk_side` and `fly_side` strips are still
missing; until they exist they walk and fly in their idle pose. `escort_guard` is a stand-in (Hector, recoloured).

See `CLAUDE.md` at the project root for the full contract.
