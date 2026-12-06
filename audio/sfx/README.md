# audio/sfx

- OGG Vorbis (WAV is fine for very short clicks). Naming: `sfx_<name>.ogg`; UI sounds `ui_<name>.ogg`.
- Plays on the **SFX** bus through `AudioManager`. A missing sound plays a soft fallback blip, or a built-in chime (below).

Requested so far (all missing for now):

| File | Plays when | While missing |
|---|---|---|
| `ui_interact.ogg` | A partner reaches a clicked hotspot (Stage 1) | Fallback tick |
| `ui_item_get.ogg` | An item drops into the satchel, or two items combine (Stage 2) | Fallback tick |
| `sfx_amphora_boing.ogg` | The giant amphora gag in the courtyard (Stage 2, named by `"sfx"` in `data/ch1/rooms.json`) | Fallback plip |
| `ui_clue_added.ogg` | A new clue or myth is found in a conversation (Stage 3) | Built-in sparkle |
| `ui_aha.ogg` | The right clue is presented (Stage 3) | Built-in rising "Aha!" chime |
| `ui_wrong_clue.ogg` | A clue that does not fit is presented (Stage 3) | Built-in gentle "bwoop bwoop" |
| `ui_hint.ogg` | Melo gives a hint, or helps in a mini-game (Stage 4) | Built-in chime |
| `ui_driada_sense.ogg` | Driada Sense starts (Stage 4) | Built-in chime |
| `ui_mythic_magic.ogg` | Driada Sense finds real magic (Stage 4) | Built-in shimmer |
| `ui_sparkle.ogg` | Sparkles: Send Melo, a Potter's Eye detail (Stage 4) | Built-in sparkle |
| `ui_potters_eye.ogg` | A Potter's Eye close-up opens (Stage 4) | Built-in chime |
| `ui_flashback.ogg` | A storybook flashback opens (Stage 5) | Built-in harp-like chime |
| `ui_page_turn.ogg` | A flashback turns to its next panel (Stage 5) | Built-in soft swish |
| `sfx_piece_lift.ogg` | A mini-game shard is picked up or turned (Stage 5), or a pipe tile turns (Stage 8) | Built-in tick |
| `sfx_clay_clink.ogg` | A shard clicks into its spot (Stage 5), or the echo reaches a pipe further on (Stage 8) | Built-in clay clink |
| `ui_chapter_complete.ogg` | The "Chapter complete!" banner (Stage 5) | Built-in fanfare |
| `ui_achievement.ogg` | The "Achievement unlocked!" card (Stage 6) | Built-in warm chime |
| `ui_menu_select.ogg` | A title-screen or Settings button is chosen, or Settings opens (Stage 6) | Built-in soft tick |
| `ui_menu_back.ogg` | A menu closes or goes back (Stage 6) | Built-in lower tick |
| `sfx_amphora_burp.ogg`, `sfx_amphora_tones.ogg`, `sfx_incense_puff.ogg`, `sfx_goat_bleat.ogg` | Chapter 1's gags (Stage 7, named by `"sfx"` in `data/ch1/rooms.json`) | Fallback plip |
| `sfx_silver_clink.ogg`, `sfx_dog_bark.ogg`, `sfx_water_splash.ogg`, `sfx_water_drip.ogg` | Chapter 2's gags: the silver sack, Argos, the lion spout, the klepsydra (Stage 8, `data/ch2/rooms.json`) | Fallback plip |
| `sfx_scroll_rustle.ogg`, `sfx_sphere_whirr.ogg`, `sfx_tube_squeak.ogg` | Chapter 3's gags: the scrambled riddle scrolls, the celestial sphere, the sighting tube (Stage 9, `data/ch3/rooms.json`). The stone well reuses `sfx_water_splash` | Fallback plip |
| `sfx_star_chord_1.ogg`, `sfx_star_chord_2.ogg`, `sfx_star_chord_3.ogg` | A Sky Dome ring locks into place: the inner, middle and outer ring each sing their own chord (Stage 9) | Built-in lyre-like chords (C, F and G major) |
| `sfx_golden_notes.ogg`, `sfx_mirror_chime.ogg`, `sfx_clockwork_whirr.ogg`, `sfx_owl_hoot.ogg` | Chapter 4's gags: the floating golden notes, Aphrodite's mirror, the clockwork owl, Athena's sacred owl (Stage 10, `data/ch4/rooms.json`) | Fallback plip |
| `sfx_crest_chime_1.ogg` … `sfx_crest_chime_8.ogg` | An Olympian gets their symbol on the Crest Lock: each match rings one step higher up the scale (Stage 10) | Built-in bells (C major, C5 up to C6) |
| `sfx_torch_whoosh.ogg` | Chapter 5's gag: the flickering bronze torch at the Propylaea (Stage 11, `data/ch5/rooms.json`). The Three Owls Harmony Lock reuses the crest bells, the first star chord and the UI chimes | Fallback plip |

Dialogue text blips are generated in code and need no files.

See `CLAUDE.md` at the project root for the full contract.
