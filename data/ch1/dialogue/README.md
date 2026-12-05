# data/ch1/dialogue: Chapter 1 conversations

One JSON file per conversation, named `<conversation_id>.json`. Every line has a unique `line_id`
(`<conversation_id>_0001` and so on); its future voice file is `audio/voice/ch1/<line_id>.ogg`.

The full schema (nodes, choices, flags, clues, Present Clue) is in CLAUDE.md section 18, the
Stage 5 additions (`conditional_starts`, `add_item`, `remove_item`, lists of conditions) in section 20,
and the Stage 7 additions (`item_starts`, conditional clue targets, `pronunciation_notes`, `direction`)
in section 22.

Chapter 1, "The Case of the Backwards Stamp" (Stage 7). The words are the owner's script; CLAUDE.md §22
lists the 67 connecting lines that are not in it, waiting for the owner's approval.

| File | Scene | Where it starts |
|---|---|---|
| `ch1_mother.json` | Scene 0: Mother, the honey-figs | Plays by itself in Itaios's house; Mother afterwards |
| `ch1_lane_shrine.json` | Scene 0.5: the Shrine of Athena, Hector's shout | The shrine on Olive Lane |
| `ch1_arrest.json` | Scene 1 Part A: the arrest | Plays by itself on the first visit to the workshop |
| `ch1_hector.json` | Scene 2 Part A (5 topics) and Scene 7 (the finale) | Guard Hector at the Dipylon Gate |
| `ch1_meidias_gate.json` | Scene 2 Part B (4 topics, the real kiln-stamp) | Meidias at the Dipylon Gate |
| `ch1_pavilion_arrival.json` | Scene 3: arriving at the Pavilion | Plays by itself on the first visit |
| `ch1_sarpedon.json` | Scene 4: the honey-fig trade and 4 topics | Sarpedon in Pigment Alley (or the figs used on him) |
| `ch1_exekias.json` | Scene 5: 3 topics and the confession | Exekias in the Kerameikos Courtyard |
| `ch1_decoy_revealed.json` | Scene 6: the chicken decoy | After the Vase Reconstruction mini-game |

See `CLAUDE.md` at the project root for the full contract.
