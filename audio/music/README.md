# audio/music

- OGG Vorbis, 44.1 kHz, stereo. Naming: `mus_<name>.ogg`, for example `mus_ch1_agora.ogg`.
- Looping is set in code by `AudioManager` (or in the file's Import settings).
- Plays on the **Music** bus. A missing track plays a gentle two-note fallback blip.

Tracks in use:
- `mus_ch1_meidias.ogg`: crossfades in during conversations with Master Meidias.
- `mus_title.ogg` (Stage 6): the title screen. It fades out when an adventure starts.

See `CLAUDE.md` at the project root for the full contract.
