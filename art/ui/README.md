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

Stage 6, all optional (the game draws its own until they exist):
- `ui_hud_settings.png`: the Settings gear in the HUD's top-right corner (about 12x12).
- `ui_ach_<achievement_id>.png`: an achievement's picture on its "unlocked" card, **16x16** (a laurel wreath until then).
  An achievement's `icon` key in `data/achievements.json` can name a different file.
- `ui_font_readable.ttf` (and optionally `ui_font_readable_bold.ttf`): the Readable font for Settings > Reading. Use a
  font whose license allows shipping it in a game, for example Atkinson Hyperlegible (SIL Open Font License). Until it
  exists, the game uses a clear sans-serif font installed on the computer (Verdana, Segoe UI, Arial and so on).

Until a file exists, the game draws a built-in pixel icon (or the map blockout) in its place.

Stage 12 (CLAUDE.md §27): `ui_hud_map.png`, `ui_hud_scroll.png`, `ui_hud_melo.png` and `ui_hud_settings.png` (16x16)
are in, from the owner's UI kit. The kit's `ui_panel_parchment.png`, `ui_satchel_bar.png` and `ui_scroll_parchment.png`
are here but not used yet (the interface chrome is drawn in code, §13 Q92). `store_capsule.png` is the store capsule
painting; the game never shows it (§13 Q95). Still missing: the cursors, the City Map and its pins, the satchel icon, the
close button, the title logo and the achievement pictures.

See `CLAUDE.md` at the project root for the full contract.
