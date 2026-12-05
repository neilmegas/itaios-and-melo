# src/autoload: global singletons

Registered in Project Settings > Globals > Autoload, **in this order**:

1. `GameState.gd` ✔: progress, flags, inventory, clues, suspects, myths, unlocked rooms, playtime (state and signals only)
2. `AudioManager.gd` ✔: bus names, music crossfades, SFX, UI chimes, procedural text blips (uses `AssetLoader`)
3. `SaveManager.gd` ✔ (Stage 6): the three profile slots in `user://saves/`, silent auto-save, and `user://settings.cfg`.
   It comes after AudioManager so it can set the volumes as soon as the game starts.
4. `DialogueManager.gd` ✔: runs `data/chN/dialogue/*.json` conversations and owns the DialogueBox
5. `AchievementManager.gd` ✔ (Stage 6): achievements from `data/achievements.json`, per profile; Steam and Epic stubs
6. `SceneRouter.gd` ✔: room changes, fades, entry markers; owns the persistent `scenes/ui/GameUI.tscn`. Keep it **last**, because its UI uses all the others.

Rules: autoload scripts do **not** declare `class_name`, because that name would clash with the autoload name.
Each script's file name is its autoload name.

See `CLAUDE.md` at the project root (sections 4, 17, 18 and 21) for the full contract.
