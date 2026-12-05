# scenes/rooms/ch1: Chapter 1 room scenes

One `.tscn` per room, named by its room ID from `data/ch1/rooms.json`. Every room **inherits**
`scenes/core/BaseRoom.tscn` (Scene > New Inherited Scene) and sets `room_id`. Backgrounds and sounds are
loaded through `AssetLoader`. The look is **blockout** geometry (nodes in the `blockout` group), shown only while
`art/backgrounds/bg_<room_id>.png` is missing.

Chapter 1, "The Case of the Backwards Stamp" (Stage 7, CLAUDE.md §22):

| Scene | Size | Hotspots | Entry markers |
|---|---|---|---|
| `ch1_house.tscn` (start room) | 480 | Mother, cracked bowl, satchel (Driada Sense), apron (Send Melo), door | `Default`, `ch1_olive_lane` |
| `ch1_olive_lane.tscn` | 480 | Melo's olive tree (flashback), Shrine of Athena, two doors | `Default`, `ch1_house`, `ch1_workshop` |
| `ch1_workshop.tscn` | 640 | fresh clay, pigment shelf, wobbly kiln amphora, owl sketch, window, workbench (mini-game), chicken decoy, two doors | `Default`, `ch1_olive_lane`, `ch1_courtyard` |
| `ch1_courtyard.tscn` | 480 | Exekias, clay settling pit, drying amphorae, three exits | `Default`, `ch1_workshop`, `ch1_dipylon_gate`, `ch1_pigment_alley` |
| `ch1_dipylon_gate.tscn` | 480 | Guard Hector, Meidias, two exits | `Default`, `ch1_courtyard`, `ch1_pavilion` |
| `ch1_pavilion.tscn` | 480 | broken shard (Potter's Eye), rafters (magic, Send Melo), banner, incense burner, exit | `Default`, `ch1_dipylon_gate` |
| `ch1_pigment_alley.tscn` | 480 | Sarpedon, blue pigment bowl, sleepy goat, exit | `Default`, `ch1_courtyard` |

The house, workshop and pavilion set `arrival_conversation_id` (a cutscene that starts by itself on the first visit).
The workshop and courtyard reuse the hand-placed blockout art of the Stage 1-5 sample rooms.

See `CLAUDE.md` at the project root (sections 16, 17 and 22) for the full contract.
