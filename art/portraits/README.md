# art/portraits: dialogue portraits

- One subfolder per character: `itaios/`, `melo/`, then `<npc_id>/`.
- Canvas: **64x64 px** per frame. Itaios and Melo always use the same frame size.
- Naming: `<character>_<emotion>.png`, for example `melo/melo_happy.png`, `itaios/itaios_thinking.png`.
- Emotions: `neutral`, `happy`, `surprised`, `thinking`, `worried`, `suspicious`.
- Talking animation: a horizontal strip of two 64x64 frames (128x64 in total).
  The left frame has the mouth closed and the right frame has it open. A single 64x64 frame also works (it bobs while talking).
- Draw every portrait **facing right**. The right-hand dialogue frame mirrors it so both speakers face the middle.
- Every character needs `_neutral` at minimum. Any missing emotion falls back to a labeled placeholder.

Speakers so far (`data/ui/speakers.json`): `itaios`, `melo`; Chapter 1 `mother`, `meidias`, `hector`, `exekias`,
`sarpedon`; Chapter 2 (Stage 8) `eleni`, `kallias`, `philon`, `kleon`, `argos` (the dog), `herma` (the marble statue)
and `shoppers` (the fleeing crowd); Chapter 3 (Stage 9) `thales`, `kleobulina`, `zenon`, `eudoxus` and `pegasus`
(the winged horse, who only whinnies); Chapter 4 (Stage 10) `hermes`, `apollo`, `hephaestus`, `aphrodite`, `athena`,
`zeus`, `hera` and `eris`; Chapter 5 (Stage 11) `escort_guard` (one of the escort guards) and `guards` (Hector's
whole squad, who speak together once).

**Stage 12:** Itaios and Melo have all six emotions; every other speaker has `_neutral` only, which the game uses for
every emotion (CLAUDE.md §27). Still missing: `shoppers` (`shoppers/shoppers_worried.png`). `herma`, `escort_guard` and
`guards` are stand-ins made from other art.

See `CLAUDE.md` at the project root for the full contract.
