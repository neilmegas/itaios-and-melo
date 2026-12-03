# audio/sfx

- OGG Vorbis (WAV is fine for very short clicks). Naming: `sfx_<name>.ogg`; UI sounds `ui_<name>.ogg`.
- Plays on the **SFX** bus. A missing sound plays a soft fallback blip.

UI sounds in use (played by `AudioManager`):

| File | Plays when | While missing |
|---|---|---|
| `ui_interact.ogg` | A partner reaches a clicked object | Fallback tick |
| `ui_clue_added.ogg` | A new clue or myth is found | Built-in sparkle |
| `ui_aha.ogg` | The right clue is presented | Built-in rising "Aha!" chime |
| `ui_wrong_clue.ogg` | A clue that does not fit is presented | Built-in gentle "bwoop bwoop" |

Dialogue text blips are generated in code and need no files.

See `CLAUDE.md` at the project root for the full contract.
