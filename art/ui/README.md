# art/ui: interface art

Frames, buttons, cursors, scroll and map parchment, icons.
- Base grid: 16x16 px for icons and cursors. Panels should be 9-slice friendly.
- Naming: `ui_<element>.png`, for example `ui_panel_scroll.png`.
- **Cursor icons** (16x16): `ui_cursor_<verb>.png` for `pointer`, `walk`, `look`, `pick_up`, `talk`, `use`, `send_melo`, `go_to`.
  - The pointer's tip is its top-left pixel; all other icons are centred on the mouse.
  - Missing icons are drawn procedurally until the art exists.

See `CLAUDE.md` at the project root for the full contract.
