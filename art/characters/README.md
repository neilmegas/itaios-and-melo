# art/characters: in-world character sprite sheets

- One sheet per character: `<id>.png`, for example `itaios.png`, `melo.png`, later `<npc_id>.png`.
- A grid of **48x64 px cells, 8 columns**:
  - Row 0: idle, 4 frames.
  - Row 1: walk (Itaios) or fly (Melo), 8 frames.
  - More rows are added in the stage that needs them.
- Itaios and Melo use the same cell size, because they are equal partners.
- Characters face **right**; the game flips them for left.
- The ground point is **x = 24, row 62** of each cell. For Melo, it is the spot on the ground Melo hovers above.
- PNG with transparency, exact pixel grid.
- While a sheet is missing, the game draws a procedural placeholder (`src/core/PlaceholderArt.gd`) that animates the same way.

See `CLAUDE.md` at the project root for the full contract.
