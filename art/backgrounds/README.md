# art/backgrounds: room backgrounds

- Canvas: **480x270 px** (rooms that scroll may be wider; the height stays 270).
- PNG, exact pixel grid, no blurry edges or anti-aliasing against transparency.
- Naming: `bg_<chapter>_<room>.png`, for example `bg_ch1_agora.png`. Foreground overlay: `bg_ch1_agora_fg.png`.
- Potter's Eye close-ups (Stage 4): `insp_<inspection_id>.png`, 256x192, for example `insp_ch1_broken_amphora.png`.
- Flashback panels (Stage 5): `fb_<flashback_id>_<panel number>.png`, 320x180, for example `fb_ch1_origin_memory_1.png`.
  A panel's `"image"` in `data/chN/flashbacks.json` can name another file.
- Mini-game pictures (Stage 5): `mg_<minigame_id>.png`, for example `mg_ch1_vase_reconstruction.png`: the whole pot on a
  transparent background, up to 280x176. The Vase Reconstruction mini-game cuts it into shards by itself.
- Title screen (Stage 6): `bg_title.png`, 480x270. Until it exists, the title screen paints its own evening view of
  Athens in code. Optional title logo: `art/ui/ui_title_logo.png` (up to 300x64) replaces the "Itaios & Melo" text.
- A missing file shows up in game as a labeled checkerboard placeholder. The game never crashes.

See `CLAUDE.md` at the project root for the full contract.
