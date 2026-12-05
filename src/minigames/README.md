# src/minigames: mini-game scripts

One script per mini-game scene in `scenes/minigames/`, with the same name. Each extends `MiniGame`
(`src/core/MiniGame.gd`). See CLAUDE.md section 20.

- `VaseReconstructionMiniGame.gd`: Chapter 1's Vase Reconstruction (drag the shards onto the outline).
- `AgoraPipeMiniGame.gd`: Chapter 2's Agora Pipe puzzle (turn the pipe tiles; drawn entirely in code, Stage 8).
- `ConstellationDomeMiniGame.gd`: Chapter 3's Sky Dome (turn three bronze star-rings until the constellations match
  Kleobulina's Golden Scroll; drawn entirely in code, Stage 9).

See `CLAUDE.md` at the project root for the full contract.
