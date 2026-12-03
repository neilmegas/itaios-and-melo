# data/ch1/dialogue: Chapter 1 conversations

One JSON file per conversation, named `<conversation_id>.json`. Every line has a unique `line_id`
(for example `ch1_<room>_0001`); its future voice file is `audio/voice/ch1/<line_id>.ogg`.

The full schema (nodes, choices, flags, clues, Present Clue) is in CLAUDE.md section 17.

- `ch1_meidias_test.json`: the Stage 3 **test** conversation with Master Meidias. It shows branching
  choices, clue unlocking and presenting a clue. It is replaced by real Chapter 1 content later.

See `CLAUDE.md` at the project root for the full contract.
