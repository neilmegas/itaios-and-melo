# scenes/minigames: mini-game scenes

One scene per mini-game, PascalCase, for example `VaseReconstructionMiniGame.tscn`. Its root is a
full-screen `Control` whose script extends `MiniGame` (`src/core/MiniGame.gd`) and lives in
`src/minigames/` under the same name (owner-approved in Stage 5, CLAUDE.md section 20).

`data/chN/minigames.json` names the scene (without `.tscn`) and holds all its text and settings.
`MiniGameManager` (in the persistent `GameUI`) opens it as an overlay on CanvasLayer 30.

See `CLAUDE.md` at the project root for the full contract.
