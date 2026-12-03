# data/ui: game-wide interface text

Text that belongs to the interface rather than to one chapter. Chapter content stays in `data/chN/`.

- `cursor.json`: SmartCursor hover labels.
  - Top-level keys are verb IDs (`walk`, `look`, `pick_up`, `talk`, `use`, `send_melo`, `go_to`; `default` has no label).
  - `named`: the same verbs with the target's name, for example `"Pick up {name}"`.
  - `held_item`: labels while an item is held: `alone`, `on` (`"Use {item} on {name}"`), `with` (`"Use {item} with {name}"`).
- `hud.json`: HUD, Item Satchel and City Map text (`hud`, `satchel`, `city_map` sections; `city_map.regions` names the map regions).
- UTF-8, 2-space indent, no comments, no trailing commas.
- A missing file or key never crashes the game: the label is simply left empty and a red error is logged.

See `CLAUDE.md` at the project root for the full contract.
