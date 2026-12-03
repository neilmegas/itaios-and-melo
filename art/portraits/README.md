# art/portraits: dialogue portraits

- One subfolder per character: `itaios/`, `melo/`, then `<npc_id>/`.
- Canvas: **64x64 px** per frame. Itaios and Melo always use the same frame size.
- Naming: `<character>_<emotion>.png`, for example `melo/melo_happy.png`, `itaios/itaios_thinking.png`.
- Emotions: `neutral`, `happy`, `surprised`, `thinking`, `worried`, `suspicious`.
- Talking animation: a horizontal strip of two 64x64 frames (128x64 in total).
  The left frame has the mouth closed and the right frame has it open. A single 64x64 frame also works (it bobs while talking).
- Draw every portrait **facing right**. The right-hand dialogue frame mirrors it so both speakers face the middle.
- Every character needs `_neutral` at minimum. Any missing emotion falls back to a labeled placeholder.

See `CLAUDE.md` at the project root for the full contract.
