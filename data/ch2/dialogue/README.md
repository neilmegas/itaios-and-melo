# data/ch2/dialogue: Chapter 2 conversations

One JSON file per conversation, named `<conversation_id>.json`. Every line has a unique `line_id`
(`<conversation_id>_0001` and so on); its future voice file is `audio/voice/ch2/<line_id>.ogg`.

The full schema is in CLAUDE.md section 18, with the additions of sections 20 and 22.

Chapter 2, "The Voice of the Herma" (Stage 8). The words are the owner's script; CLAUDE.md §23
lists the connecting lines that are not in it, waiting for the owner's approval.

| File | Scene | Where it starts |
|---|---|---|
| `ch2_agora_arrival.json` | Scene 1 Part A: the talking Herma | Plays by itself on the first visit to the Agora |
| `ch2_eleni.json` | Scene 1 Part B: Eleni's olive stall (5 topics, the olive oil) | Eleni in the Agora |
| `ch2_kallias.json` | Scene 2: the Mint (4 topics, the silver coin) | Plays by itself in the Mint; Kallias afterwards |
| `ch2_philon.json` | Scene 3: the persuasion, the scroll-weight trade and 4 topics | Plays by itself in the Stoa Poikile; Philon, or the ledge |
| `ch2_fountain_arrival.json` | Scene 4, lines 1–2: the rusted grate | Plays by itself on the first visit to the Fountain House |
| `ch2_echo_pebble.json` | Scene 4, lines 7–11: the Echo-Pebble and the ostrakon | Sending Melo into the clay pipe elbow |
| `ch2_kleon.json` | Scene 5: 4 topics, Present Clue and the confession | Plays by itself in the Bouleuterion; Kleon afterwards |

See `CLAUDE.md` at the project root for the full contract.
