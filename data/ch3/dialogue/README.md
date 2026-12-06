# data/ch3/dialogue: Chapter 3 conversations

One JSON file per conversation, named `<conversation_id>.json`. Every line has a unique `line_id`
(`ch3_<speaker or place>_0001` and so on); its future voice file is `audio/voice/ch3/<line_id>.ogg`.

The full schema is in CLAUDE.md section 18, with the additions of sections 20 and 22.

Chapter 3, "The Backwards Sundial & The Sky Dome" (Stage 9). The words are the owner's script; CLAUDE.md §24
lists the connecting lines that are not in it, waiting for the owner's approval.

| File | Scene | Where it starts |
|---|---|---|
| `ch3_thales.json` | Scene 1: Thales and the backwards sundial (4 topics) | Plays by itself on the first visit to the courtyard; Thales afterwards |
| `ch3_kleobulina.json` | Scene 2: the Scroll Library (4 topics, the riddle) | Plays by itself in the library; Kleobulina afterwards |
| `ch3_garden_arrival.json` | Scene 3, lines 1–2: the mirror on the arch | Plays by itself on the first visit to the Muses' Garden |
| `ch3_sun_spark_prism.json` | Scene 3, lines 6–8: the Sun-Spark Prism and the Gear Key | The glowing reflecting pool, after Driada Sense |
| `ch3_zenon.json` | Scene 4: Zenon's study (3 topics, and the owl sketch) | Plays by itself in the study; Zenon afterwards |
| `ch3_eudoxus.json` | Scene 5: Eudoxus (3 topics, Present Clue, the Golden Scroll) | Plays by itself in the Observatory; Eudoxus afterwards |
| `ch3_dome_starlight.json` | After the Sky Dome is aligned: the starlight beam | The Constellation Dome mini-game's follow-up |
| `ch3_overlook_arrival.json` | Scene 6, lines 1–5: the view over Athens | Plays by itself on the first visit to the Starlight Overlook |
| `ch3_pegasus.json` | Scene 6, lines 6–15: the inscription and Pegasus | The Shrine of Pegasus |

See `CLAUDE.md` at the project root for the full contract.
