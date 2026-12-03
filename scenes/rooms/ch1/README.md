# scenes/rooms/ch1: Chapter 1 room scenes

One `.tscn` per room, named by its room ID from `data/ch1/rooms.json`, for example `ch1_<room>.tscn`.
Every room **inherits** `scenes/core/BaseRoom.tscn` (Scene > New Inherited Scene) and sets `room_id`.
Backgrounds and sounds are loaded through `AssetLoader`.

Both rooms below are **samples**. Their look is **blockout** geometry (nodes in the `blockout` group), shown only
while `art/backgrounds/bg_<room_id>.png` is missing. Their hotspots are test content and will be replaced.

- `ch1_pottery_workshop.tscn`: the start room (640 wide, scrolls). Its street door leads to the courtyard.
  Entry markers: `Default`, `ch1_kerameikos_courtyard`.
- `ch1_kerameikos_courtyard.tscn` (480 wide): lion fountain, sponge ledge (Melo fetches), drying rack, olive tree,
  and the giant amphora gag (a y-sorted prop under `YSortEntities/GiantAmphora`). Entry markers: `Default`, `ch1_pottery_workshop`.

See `CLAUDE.md` at the project root (sections 16 and 17) for the full contract.
