# src/autoload: global singletons (planned, not written yet)

Registered in Project Settings > Globals > Autoload, **in this order**:

1. `GameState.gd`: progress, flags, inventory, clues (state and signals only)
2. `SaveManager.gd`: save and load GameState and settings under `user://`
3. `AudioManager.gd`: music crossfades, SFX, voice, bus volumes (uses `AssetLoader`)
4. `DialogueManager.gd`: runs `data/chN/dialogue/*.json` conversations
5. `AchievementManager.gd`: unlocks achievements (local backend first)
6. `SceneRouter.gd`: room changes, fades, loading

Rules: autoload scripts do **not** declare `class_name`, because that name would clash with the autoload name.
Each script's file name is its autoload name.

See `CLAUDE.md` at the project root for the full contract.
