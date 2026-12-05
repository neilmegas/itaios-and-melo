# data/ui: game-wide interface text

Text that belongs to the interface rather than to one chapter. Chapter content stays in `data/chN/`.

- `cursor.json`: SmartCursor hover labels.
  - Top-level keys are verb IDs (`walk`, `look`, `pick_up`, `talk`, `use`, `send_melo`, `go_to`, `inspect`; `default` has no label).
  - `named`: the same verbs with the target's name, for example `"Pick up {name}"`.
  - `held_item`: labels while an item is held: `alone`, `on` (`"Use {item} on {name}"`), `with` (`"Use {item} with {name}"`).
- `hud.json`: HUD, Item Satchel and City Map text (`hud`, `satchel`, `city_map` sections; `city_map.regions` names the map regions).
- `dialogue.json`: DialogueBox text: the Clue button, the "new clue" / "new myth" notes
  (`{name}` and `{title}` are filled in), and the "Aha!" and "Hmm..." banners.
- `detective_scroll.json`: Detective Scroll title, tab, prompt, buttons and empty-list messages.
- `potters_eye.json` (Stage 4): Potter's Eye text.
- `flashback.json` (Stage 5): the flashback viewer's title (`{title}` is filled in), help line and Skip button.
- `minigames.json` (Stage 5): text every mini-game shares: the Ask Melo for Help, Turn pieces, Leave and Continue
  buttons, and the progress line (`{placed}` and `{total}` are filled in).
- `chapter_complete.json` (Stage 5): the banner's heading (`{number}`), clue and story counts (`{found}`, `{total}`),
  time played (`{time}`), the "next chapter" line and its two buttons.
- `speakers.json`: everyone who can speak in a conversation, keyed by speaker ID: `name` (name plate),
  `blip` (`itaios`, `melo` or `npc`) and optional `blip_pitch` (1.0 = normal, lower = deeper).

- UTF-8, 2-space indent, no comments, no trailing commas.
- A missing file or key never crashes the game: the text is simply left empty and a red error is logged.

See `CLAUDE.md` at the project root for the full contract.
