# src/autoload: global singletons

Registered in Project Settings > Globals > Autoload, **in this order**:

1. `GameState.gd` ✔: flags, clues, myth entries (state and signals only; in memory until SaveManager exists)
2. `SaveManager.gd` (planned): save and load GameState and settings under `user://`
3. `AudioManager.gd` ✔: bus names, music crossfades, SFX, UI chimes, procedural text blips (uses `AssetLoader`)
4. `DialogueManager.gd` ✔: runs `data/chN/dialogue/*.json` conversations and owns the DialogueBox
5. `AchievementManager.gd` (planned): unlocks achievements (local backend first)
6. `SceneRouter.gd` (planned): room changes, fades, loading

Rules: autoload scripts do **not** declare `class_name`, because that name would clash with the autoload name.
Each script's file name is its autoload name.

See `CLAUDE.md` at the project root for the full contract (dialogue: section 17).
