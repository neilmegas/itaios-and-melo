# art/ui: interface art

Frames, buttons, cursors, scroll and map parchment, icons.
- Base grid: 16x16 px for icons and cursors. Panels should be 9-slice friendly.
- Naming: `ui_<element>.png`, for example `ui_cursor_look.png`, `ui_panel_scroll.png`.

Cursor icons (SmartCursor), 16x16, transparent background:
`ui_cursor_default.png`, `ui_cursor_walk.png`, `ui_cursor_look.png`, `ui_cursor_pick_up.png`,
`ui_cursor_talk.png`, `ui_cursor_use.png`, `ui_cursor_send_melo.png`, `ui_cursor_go_to.png`.
The click point is the **top-left pixel** of `ui_cursor_default` (an arrow) and the **centre** of every other icon.
Until a file exists, the game draws a built-in pixel icon in its place.

See `CLAUDE.md` at the project root for the full contract.
