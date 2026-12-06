# scenes/minigames: mini-game scenes

One scene per mini-game, PascalCase, for example `VaseReconstructionMiniGame.tscn`. Its root is a
full-screen `Control` whose script extends `MiniGame` (`src/core/MiniGame.gd`) and lives in
`src/minigames/` under the same name (owner-approved in Stage 5, CLAUDE.md section 20).

`data/chN/minigames.json` names the scene (without `.tscn`) and holds all its text and settings.
`MiniGameManager` (in the persistent `GameUI`) opens it as an overlay on CanvasLayer 30.

Mini-games so far:

| Scene | Mini-game ID | Chapter |
|---|---|---|
| `VaseReconstructionMiniGame.tscn` | `ch1_vase_reconstruction` | 1: mend the chicken decoy amphora (Stage 5, Stage 7) |
| `AgoraPipeMiniGame.tscn` | `ch2_agora_pipes` | 2: turn 30 clay pipe tiles until the echo reaches the Herma (Stage 8) |
| `ConstellationDomeMiniGame.tscn` | `ch3_constellation_dome` | 3: turn three bronze star-rings until Orion, Pegasus, Lyra and the Great Bear match the Golden Scroll (Stage 9) |
| `OlympianSymbolsMiniGame.tscn` | `ch4_olympian_symbols` | 4: give Zeus, Hera, Athena, Hermes, Apollo, Hephaestus, Aphrodite and Poseidon their symbols on Athena's golden Crest Lock (Stage 10) |

See `CLAUDE.md` at the project root for the full contract.
