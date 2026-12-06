# scenes/rooms/ch4: Chapter 4 room scenes

One `.tscn` per room, named by its room ID from `data/ch4/rooms.json`. Every room **inherits**
`scenes/core/BaseRoom.tscn` (Scene > New Inherited Scene) and sets `room_id`. Backgrounds and sounds are
loaded through `AssetLoader`. The look is **blockout** geometry (nodes in the `blockout` group), shown only while
`art/backgrounds/bg_<room_id>.png` is missing.

Chapter 4, "The Court of Mount Olympus" (Stage 10, CLAUDE.md §25):

| Scene | Size | Hotspots | Entry markers |
|---|---|---|---|
| `ch4_cloud_gates.tscn` (first room) | 640 | Hermes, Pegasus in the cloud stable, cloud balcony overlook, golden gates (door) | `Default`, `ch4_apollo_terrace` |
| `ch4_apollo_terrace.tscn` | 480 | Apollo, high cloud-pillar (Send Melo), floating music stand, floating golden notes (gag), two doors | `Default`, `ch4_cloud_gates`, `ch4_sky_forge` |
| `ch4_sky_forge.tscn` | 480 | Hephaestus, Aphrodite, Celestial Forge-Lens (Potter's Eye), rose-petal mirror (gag), clockwork owl (gag), two doors | `Default`, `ch4_apollo_terrace`, `ch4_athena_sanctuary` |
| `ch4_athena_sanctuary.tscn` | 480 | Athena, Olympian Crest Lock (the mini-game), sacred owl (gag), cloud-rim overlook, the Crest Gate and a door | `Default`, `ch4_sky_forge`, `ch4_banquet_balcony` |
| `ch4_banquet_balcony.tscn` | 480 | Zeus, Hera, Eris (leaves once exposed), door | `Default`, `ch4_athena_sanctuary` |

Every room sets `arrival_conversation_id` (a cutscene that starts by itself on the first visit). The forge's fire
flickers with an `AnimationPlayer` (`Background/Blockout/RoomAnimation`, part of the blockout). The tuning key on the
pillar, the crest and bars of the Crest Gate and Eris's purple glow are separate nodes linked to their hotspots, so they
go with the story. Pegasus's in-world frames are 96×72, as in Chapter 3.

The scenes were written by a small generator (whole-pixel rects and row-strip circles), so they can be edited in
Godot like any other room.

See `CLAUDE.md` at the project root (sections 16, 17 and 25) for the full contract.
