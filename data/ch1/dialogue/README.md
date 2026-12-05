# data/ch1/dialogue: Chapter 1 conversations

One JSON file per conversation, named `<conversation_id>.json`. Every line has a unique `line_id`
(for example `ch1_<room>_0001`); its future voice file is `audio/voice/ch1/<line_id>.ogg`.

The full schema (nodes, choices, flags, clues, Present Clue) is in CLAUDE.md section 18, and the
Stage 5 additions (`conditional_starts`, `add_item`, `remove_item`, lists of conditions) in section 20.

- `ch1_meidias.json` (Stage 5): Master Meidias. The first meeting, questions, borrowing his kiln-stamp,
  and, once the decoy is mended, presenting the evidence and the finale that solves the case.
  `conditional_starts` picks where each visit begins.
- `ch1_vase_mended.json` (Stage 5): Itaios and Melo look at the amphora they just mended. It plays
  after the Vase Reconstruction mini-game and gives the Mended Decoy clue.

See `CLAUDE.md` at the project root for the full contract.
