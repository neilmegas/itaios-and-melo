# scenes/rooms/ch1: Chapter 1 room scenes

- `ch1_pottery_workshop.tscn`: Itaios' sunlit pottery workshop. This is the Stage 1 walking sandbox and the current main scene.

Each room is an **inherited scene** of `scenes/core/BaseRoom.tscn`, named by its room ID (`ch1_<room>.tscn`).
How to build one (layers, floor, obstacles, hotspots, depth markers) is in CLAUDE.md, section 11.
Backgrounds and sounds are loaded through `AssetLoader`; until the art exists, rooms use `Polygon2D` blockout shapes.

See `CLAUDE.md` at the project root for the full contract.
