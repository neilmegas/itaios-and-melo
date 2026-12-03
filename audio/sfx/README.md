# audio/sfx

- OGG Vorbis (WAV is fine for very short clicks). Naming: `sfx_<name>.ogg`; UI sounds `ui_<name>.ogg`.
- Plays on the **SFX** bus. A missing sound plays a soft fallback blip.

Requested so far (all missing, so they play the fallback blip):
- `ui_interact.ogg`: soft tick when a partner reaches a hotspot (Stage 1).
- `ui_item_get.ogg`: an item drops into the satchel, or two items combine (Stage 2).
- `sfx_amphora_boing.ogg`: the giant amphora gag in the courtyard (Stage 2, named by `"sfx"` in `data/ch1/rooms.json`).

See `CLAUDE.md` at the project root for the full contract.
