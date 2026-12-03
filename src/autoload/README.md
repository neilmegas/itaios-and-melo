# src/autoload: global singletons

Registered in Project Settings > Globals > Autoload, **in this order**:

1. `GameState.gd` ✔: progress, flags, inventory, clues, suspects, myths, unlocked rooms, playtime (state and signals only)
2. `SaveManager.gd` (planned): save and load GameState and settings under `user://`
3. `AudioManager.gd` (planned): music crossfades, SFX, voice, bus volumes (uses `AssetLoader`)
4. `DialogueManager.gd` (planned): runs `data/chN/dialogue/*.json` conversations
5. `AchievementManager.gd` (planned): unlocks achievements (local backend first)
6. `SceneRouter.gd` ✔: room changes, fades, entry markers; owns the persistent `scenes/ui/GameUI.tscn`. Keep it **last**, because its UI uses all the others.

Rules: autoload scripts do **not** declare `class_name`, because that name would clash with the autoload name.
Each script's file name is its autoload name.

See `CLAUDE.md` at the project root (sections 4 and 17) for the full contract.
