# scenes/rooms/ch3: Chapter 3 room scenes

One `.tscn` per room, named by its room ID from `data/ch3/rooms.json`. Every room **inherits**
`scenes/core/BaseRoom.tscn` (Scene > New Inherited Scene) and sets `room_id`. Backgrounds and sounds are
loaded through `AssetLoader`. The look is **blockout** geometry (nodes in the `blockout` group), shown only while
`art/backgrounds/bg_<room_id>.png` is missing.

Chapter 3, "The Backwards Sundial & The Sky Dome" (Stage 9, CLAUDE.md §24):

| Scene | Size | Hotspots | Entry markers |
|---|---|---|---|
| `ch3_sundial_courtyard.tscn` (first room) | 640 | Thales, Sundial of Apollo (Potter's Eye), ancient olive tree, stone well (gag), three doors | `Default`, `ch3_scroll_library`, `ch3_muses_garden`, `ch3_astronomer_study` |
| `ch3_scroll_library.tscn` | 480 | Kleobulina, empty gilded scroll stand, scrambled riddle scrolls (gag), door | `Default`, `ch3_sundial_courtyard` |
| `ch3_muses_garden.tscn` | 480 | bronze mirror on the arch (Send Melo), bronze reflecting pool (magic), bay laurel, statue of Urania (gag), door | `Default`, `ch3_sundial_courtyard` |
| `ch3_astronomer_study.tscn` | 480 | Zenon, cluttered desk (a clue), brass celestial sphere (gag), two doors | `Default`, `ch3_sundial_courtyard`, `ch3_observatory_dome` |
| `ch3_observatory_dome.tscn` | 480 | Eudoxus, brass star-ring table (the mini-game), constellation mural (a story), sighting tube (gag), two doors | `Default`, `ch3_astronomer_study`, `ch3_starlight_overlook` |
| `ch3_starlight_overlook.tscn` | 480 | Shrine of Pegasus, Pegasus (after the summoning), door | `Default`, `ch3_observatory_dome` |

Every room sets `arrival_conversation_id` (a cutscene that starts by itself on the first visit). The study's oil lamps
flicker with an `AnimationPlayer` (`Background/Blockout/LampFlicker`, part of the blockout). The garden's mirror and its
beam, the glowing pool, and Pegasus's Cloud-Bridge are separate nodes linked to their hotspots, so they hide or appear
with the story (the pool and Pegasus use the Stage 9 `show_when_flag`).

See `CLAUDE.md` at the project root (sections 16, 17 and 24) for the full contract.
