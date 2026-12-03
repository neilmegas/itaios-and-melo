# data/ch1: Chapter 1 content

Expected files (created in the data stage): `items.json`, `combinations.json`, `clues.json`,
`suspects.json`, `myths.json`, `hints.json`, `inspections.json`, `rooms.json`.
Conversations go in `dialogue/` (one JSON file per conversation).

Written so far (working schemas from Stage 3, see CLAUDE.md sections 10 and 17):
- `clues.json`: `{ "<clue_id>": { "name", "description" } }`. Two **test** clues for the Stage 3 conversation.
- `myths.json`: `{ "<myth_id>": { "title", "text" } }`. The Panathenaea.

See `CLAUDE.md` at the project root for the full contract.
