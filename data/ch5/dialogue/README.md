# data/ch5/dialogue: Chapter 5 conversations

One JSON file per conversation, named `<conversation_id>.json`. Every line has a unique `line_id`
(`ch5_<conversation>_0001` and so on); its future voice file is `audio/voice/ch5/<line_id>.ogg`.

The full schema is in CLAUDE.md section 18, with the additions of sections 20, 22, 25 and 26 (a line may open a
close-up, a mini-game or, since Stage 11, the THE END screen once the conversation ends: `open_inspection`,
`open_minigame`, `open_ending`).

Chapter 5, "The Acropolis & The Great Panathenaea" (Stage 11). The words are the owner's script; CLAUDE.md §26 lists
the connecting lines that are not in it, waiting for the owner's approval.

| File | Scene | Where it starts |
|---|---|---|
| `ch5_hector.json` | Scene 1: Hector and his guards at the Propylaea, and Athena's Olive-Leaf Seal | Plays by itself on arrival; Hector afterwards; using the Seal on Hector |
| `ch5_erechtheion_arrival.json` | Scene 2, lines 1–6: the Sacred Olive Tree, the Delian League, the chalk | Plays by itself at the Erechtheion |
| `ch5_vault_stairs.json` | Scene 2, lines 9–10: the owl-latch opens the hidden stairs | After Melo flips the latch on the cornice |
| `ch5_zenon.json` | Scene 3: Zenon's three bluffs (Present Clue), his confession, the jammed lock | Plays by itself in the vault; Zenon afterwards. Its last line opens the Three Owls Harmony Lock |
| `ch5_vault_gift.json` | Scene 3, lines 11–14: Athena's gift, and Zenon led away | After the Three Owls Harmony Lock (`follow_up_conversation`) |
| `ch5_reunion_*.json` | Scene 4, lines 1–9: one reunion per friend at the festival | Clicking that friend at the Parthenon Sunrise |
| `ch5_curtain_call.json` | Scene 4, lines 10–15: the Final Curtain Call | The Sunlit Acropolis Overlook. Its last line opens THE END |

See `CLAUDE.md` at the project root for the full contract.
