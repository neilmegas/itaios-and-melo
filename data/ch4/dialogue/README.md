# data/ch4/dialogue: Chapter 4 conversations

One JSON file per conversation, named `<conversation_id>.json`. Every line has a unique `line_id`
(`ch4_<conversation>_0001` and so on); its future voice file is `audio/voice/ch4/<line_id>.ogg`.

The full schema is in CLAUDE.md section 18, with the additions of sections 20, 22 and 25 (a line may open a close-up
or a mini-game once the conversation ends: `open_inspection`, `open_minigame`).

Chapter 4, "The Court of Mount Olympus" (Stage 10). The words are the owner's script; CLAUDE.md §25 lists the
connecting lines that are not in it, waiting for the owner's approval.

| File | Scene | Where it starts |
|---|---|---|
| `ch4_hermes.json` | Scene 1: Hermes at the Cloud Gates (the Herma, Hermes & the Olympians, the Visitor's Pass) | Plays by itself on arrival; Hermes afterwards |
| `ch4_apollo.json` | Scene 2: Apollo (the sundial, the lyre, the Trojan War), and the Golden Tuning Key returned | Plays by itself on the terrace; Apollo afterwards; after Melo fetches the key |
| `ch4_sky_forge.json` | Scene 3: Hephaestus & Aphrodite (the forge-lens, their marriage, the automatons) | Plays by itself in the forge; either of them afterwards. The forge-lens topic opens Potter's Eye |
| `ch4_athena.json` | Scene 4: Athena (the Vault of Wisdom, wisdom, the Crest Gate), and her Olive-Leaf Seal | Plays by itself in the sanctuary; Athena afterwards. The gate topic opens the Crest Lock; the seal follows it |
| `ch4_banquet.json` | Scene 5: Zeus, Hera and Eris (Xenia, the peacock, Present Clue, Eris exposed, Zenon named) | Plays by itself on the balcony; any of the three afterwards |

See `CLAUDE.md` at the project root for the full contract.
