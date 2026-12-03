# art/ui: interface art

Frames, buttons, cursors, scroll and map parchment, icons.
- Base grid: 16x16 px for icons and cursors. Panels should be 9-slice friendly.
- Naming: `ui_<element>.png`, for example `ui_cursor_look.png`, `ui_panel_scroll.png`.

Cursor icons (SmartCursor), 16x16, transparent background:
`ui_cursor_default.png`, `ui_cursor_walk.png`, `ui_cursor_look.png`, `ui_cursor_pick_up.png`,
`ui_cursor_talk.png`, `ui_cursor_use.png`, `ui_cursor_send_melo.png`, `ui_cursor_go_to.png`.
The click point is the **top-left pixel** of `ui_cursor_default` (an arrow) and the **centre** of every other icon.

Other icons (Stage 2), transparent background:
- `ui_hud_map.png`: the top-left City Map button (about 16x14).
- `ui_satchel.png`: the bag icon at the left end of the Item Satchel bar (about 16x13).
- `ui_map_pin.png` and `ui_map_pin_here.png`: City Map pins (about 10x12). The pin's tip pixel is at x 4, y 10.
- `ui_close.png`: the City Map's close button (about 11x9).
- `ui_city_map.png`: the whole City Map, **480x270**. It replaces the parchment blockout in `CityMap.tscn`.

Until a file exists, the game draws a built-in pixel icon (or the map blockout) in its place.

See `CLAUDE.md` at the project root for the full contract.
