# scenes/rooms/ch1: Chapter 1 room scenes

One `.tscn` per room, named by its room ID from `data/ch1/rooms.json`, for example `ch1_<room>.tscn`.
Every room **inherits** `scenes/core/BaseRoom.tscn` (Scene > New Inherited Scene) and sets `room_id`.
Backgrounds and sounds are loaded through `AssetLoader`.

- `ch1_pottery_workshop.tscn`: the Stage 1 walking sandbox. Its look is **blockout** geometry
  (nodes in the `blockout` group), shown only while `art/backgrounds/bg_ch1_pottery_workshop.png`
  is missing. Its six hotspots are Stage 1 test objects and will be replaced by real content.

See `CLAUDE.md` at the project root for the full contract.
