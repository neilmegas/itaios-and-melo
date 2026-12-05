# scenes/rooms/ch2: Chapter 2 room scenes

One `.tscn` per room, named by its room ID from `data/ch2/rooms.json`. Every room **inherits**
`scenes/core/BaseRoom.tscn` (Scene > New Inherited Scene) and sets `room_id`. Backgrounds and sounds are
loaded through `AssetLoader`. The look is **blockout** geometry (nodes in the `blockout` group), shown only while
`art/backgrounds/bg_<room_id>.png` is missing.

Chapter 2, "The Voice of the Herma" (Stage 8, CLAUDE.md §23):

| Scene | Size | Hotspots | Entry markers |
|---|---|---|---|
| `ch2_agora_square.tscn` (first room) | 640 | marble Herma (Potter's Eye), Eleni, four doors | `Default`, `ch2_stoa_poikile`, `ch2_bouleuterion`, `ch2_mint`, `ch2_fountain_house` |
| `ch2_mint.tscn` | 480 | Kallias, empty anvil (a clue), sack of silver blanks (gag), door | `Default`, `ch2_agora_square` |
| `ch2_stoa_poikile.tscn` | 480 | Philon, high marble ledge (Send Melo), Argos (gag, a story), door | `Default`, `ch2_agora_square` |
| `ch2_fountain_house.tscn` | 480 | rusted grate (the pipe mini-game), clay pipe elbow (magic, Send Melo), hydria, lion spout (gag), door | `Default`, `ch2_agora_square` |
| `ch2_bouleuterion.tscn` | 480 | Kleon, basket of ostraka, klepsydra (gag), door | `Default`, `ch2_agora_square` |

Every room sets `arrival_conversation_id` (a cutscene that starts by itself on the first visit). The scroll-weight,
the grate's bars and the pipes in the Fountain House pit are separate nodes linked to their hotspots, so they hide or
appear with the story.

See `CLAUDE.md` at the project root (sections 16, 17 and 23) for the full contract.
