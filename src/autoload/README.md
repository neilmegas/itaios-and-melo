# src/autoload: global singletons

Registered in Project Settings > Globals > Autoload, **in this order**:

1. `GameState.gd` ✔: progress, flags, inventory, clues, suspects, myths, unlocked rooms, playtime (state and signals only)
2. `SaveManager.gd` (planned): save and load GameState and settings under `user://`
3. `AudioManager.gd` ✔: bus names, music crossfades, SFX, UI chimes, procedural text blips (uses `AssetLoader`)
4. `DialogueManager.gd` ✔: runs `data/chN/dialogue/*.json` conversations and owns the DialogueBox
5. `AchievementManager.gd` (planned): unlocks achievements (local backend first)
6. `SceneRouter.gd` ✔: room changes, fades, entry markers; owns the persistent `scenes/ui/GameUI.tscn`. Keep it **last**, because its UI uses all the others.

Rules: autoload scripts do **not** declare `class_name`, because that name would clash with the autoload name.
Each script's file name is its autoload name.

See `CLAUDE.md` at the project root (sections 4, 17 and 18) for the full contract.
