# CLAUDE.md: Itaios & Melo

This is the design and tech contract for every AI session and human contributor.
**Read this whole file before changing anything.** Sections marked **LOCKED** change only
with the project owner's explicit approval. If a request conflicts with a LOCKED rule,
stop and ask.

---

## 0. Current Status

| | |
|---|---|
| Current stage | **Stage 13, fixes from the owner's Godot 4.7.2 test: complete, run in Godot 4.3 and 4.7.2** (see §15 and §28): the title screen says **Blame the Gods!**, its menu buttons are bronze-framed parchment, and every window on it (the name box, Profiles, Settings) is centred by a full-screen dim and a CenterContainer; Enter in the name box starts the adventure. Every character is drawn bigger: adults are 85–101 pixels, about a third of the room's height at mid-floor, and the partners' canvas is 52×70, about three quarters of an adult. The depth scale runs from 0.86 to 1.14. Portraits are anchored inside their frames, and the closed satchel bar is fully off screen. Walking, hovering and talking got more procedural motion, all in whole pixels: a stride bob and squash, a 1-pixel lean and Melo's wing flutter. Before that: **Stage 12, art integration: complete, run in Godot** (see §15 and §27): the owner's 77 generated pictures are wired into the game. Every room has its painting (all 27 rooms re-laid to match it, so they are now 480 wide and none scrolls), every character stands as a painted sprite with procedural breathing, talking nods and walking bob, every speaker has a portrait, every item and clue has an icon, the five close-ups, the flashback panels and the title picture are in, and the five mini-games use painted parts. `tools/import_raw_art.py` made the 153 files in `art/` from them; `raw_gpt_assets/` is gone. Before that: **Stage 11, Full Chapter 5 and the game's ending: complete, run in Godot** (see §15 and §26): "The Acropolis & The Great Panathenaea" in four rooms on the Acropolis, built from the owner's QA'd script and JSON pack, with the Three Owls Harmony Lock mini-game, a sunrise festival where every returning friend can be talked to, and the **THE END** screen with **Return to Title** (no credits roll). Chapter 4's banner now leads into it, and Athena's Olive-Leaf Seal comes along. Chapters 1–4 (§22–§25) are unchanged. Stage 11 ran in Godot 4.3: the whole of Chapter 5, from Chapter 4's banner to THE END and back to the title, plays with no red errors. Chapter 4 itself has still not been played through live (§12). |
| Gameplay code | Rooms, movement and cursor (§16). The interaction loop (§17): GameState, hotspot actions, spoken lines as subtitles, the Item Satchel with combining, door and City Map travel with fades, and the F9 DebugConsole. Conversations (§18): AudioManager, DialogueManager and the DialogueBox with two equal portrait frames, choices, flags, clues and Present Clue, plus the Detective Scroll. The signature mechanics (§19): a three-tab Detective Scroll (Clues, Suspects, Myth & History), Potter's Eye close-ups, and Melo's toolkit (3-tier hints, Send Melo, Driada Sense). Stage 5 (§20): storybook flashbacks, mini-games (the Vase Reconstruction), the Chapter Complete banner and `tools/validate_data.py`. (Its two-room Chapter 1 slice was replaced in Stage 7.) Stage 6 (§21): `SaveManager` (three profile slots plus silent auto-save), `TitleScreen`, `SettingsMenu` (volumes, text speed, readable font, display), `AchievementManager` with its toast, and the export guide. Stage 7 (§22): **Chapter 1, "The Case of the Backwards Stamp", plays from start to finish** in seven blockout rooms, from Itaios's House to the Dipylon Gate, with the owner's script and placeholder art. The engine gained arrival cutscenes, item trades, Driada Sense discoveries, conditional Present Clue targets and NPCs who leave a room. Stage 8 (§23): **Chapter 2, "The Voice of the Herma", plays from start to finish** in five blockout rooms around the Agora, with the Agora Pipe mini-game (`AgoraPipeMiniGame`). The Chapter Complete banner gained **On to Chapter N!**, the City Map shows only the current chapter's rooms, and an item used on a mini-game hotspot can say its lines first. Stage 9 (§24): **Chapter 3, "The Backwards Sundial & The Sky Dome", plays from start to finish** in six blockout rooms, with the Constellation Dome mini-game (`ConstellationDomeMiniGame`). Hotspots gained `show_when_flag`, and the banner can name the next chapter before it is built (`next_title`). Stage 10 (§25): **Chapter 4, "The Court of Mount Olympus", is built from start to finish** in five blockout rooms, with the Olympian Crest Lock mini-game (`OlympianSymbolsMiniGame`). A conversation line can open a Potter's Eye close-up or a mini-game once the conversation ends (`open_inspection`, `open_minigame`). Stage 11 (§26): **Chapter 5, "The Acropolis & The Great Panathenaea", plays from start to finish** in four blockout rooms, with the Three Owls Harmony Lock (`AcropolisVaultMiniGame`), and ends the game with the **THE END** screen (`TheEnd`, opened by a line's `open_ending`). A chapter can bring earlier items along (`start_items`) and be the game's last (`finale`). Stage 13 (§28): centred title-screen windows and Enter in the name box, bigger characters, portraits anchored in their frames, the satchel bar hidden when closed, and a livelier pixel-safe walk, hover and talk. |
| Main scene | `res://scenes/ui/TitleScreen.tscn` (since Stage 6). F5 opens the title screen: **New Adventure** starts Chapter 1 in a profile slot (in Itaios's House since Stage 7), **Continue** picks up the last game. Chapter 2 starts from Chapter 1's banner (**On to Chapter 2!**, Stage 8), Chapter 3 from Chapter 2's (**On to Chapter 3!**, Stage 9), Chapter 4 from Chapter 3's (**On to Chapter 4!**, Stage 10), and Chapter 5 from Chapter 4's (**On to Chapter 5!**, Stage 11). Chapter 5 ends with THE END, whose **Return to Title** goes back to the title screen. A room scene run on its own with F6 still starts a fresh, unsaved game. The Stage 0 self-test still runs with F6 on `scenes/core/Diagnostics.tscn`. |
| Engine target | Godot **4.3** stable (minimum), GL Compatibility renderer. Also checked in **4.7.2** stable (the owner's editor): every script compiles and every scene runs with no red errors (§13 Q96) |

---

## 1. Project Snapshot

| | |
|---|---|
| Title | **Itaios & Melo** |
| Genre | 2D bright pixel-art point-and-click detective adventure |
| Audience | Ages 8–12. Family-friendly, readable, never scary or gory |
| Length | 6+ hours across 5 chapters |
| Setting | Classical Athens and Mount Olympus |
| Platforms | Windows and macOS, sold on Steam and the Epic Games Store |
| Engine | Godot 4.3+, GDScript only |

---

## 2. Golden Rules (LOCKED)

1. **GDScript only, zero third-party plugins.** No `addons/` folder, no GDExtensions, no Asset Library code, no C#.
2. **Zero-crash assets.** Every texture and audio file loads through `AssetLoader` (§7). A missing `.png` or `.ogg` must never crash the game, stop a scene from opening, or stall dialogue.
3. **Strict code / data / asset separation.**
   - Logic goes in `src/`, scene trees in `scenes/`, and content (text, items, clues, puzzles, dialogue) in `data/**/*.json`.
   - Binary files go in `art/` and `audio/`.
   - Player-facing text never appears in `.gd` files. Developer-only tools such as Diagnostics and DebugConsole are the one exception.
4. **Itaios and Melo are equal partners** (§6).
5. **Pixel-perfect world.** The game renders at 480x270 with Nearest filtering and integer scaling (§3).
6. **Every scene must open and run with `art/` and `audio/` completely empty.**
7. **Stage discipline.** Do only what the current stage asks. End every stage by updating §15 with test steps a non-coder can follow by pressing F5.
8. **Kid-safe content.** Myths are retold for ages 8–12: no gore, no frightening jump-scares, and gentle stakes.

---

## 3. Engine & Display (LOCKED)

All of these are set in `project.godot`:

| Setting | Value | Why |
|---|---|---|
| `config/features` | `"4.3", "GL Compatibility"` | 4.3 is the minimum version |
| `rendering/renderer/rendering_method` | `gl_compatibility` | Runs on the widest range of family PCs and Macs. 2D only. |
| `display/window/size/viewport_width × height` | **480 × 270** | Native pixel-art resolution, 16:9 |
| `display/window/size/window_*_override` | 1440 × 810 | Default window is 3× (development and windowed mode) |
| `display/window/stretch/mode` | **`canvas_items`** | Pixel art stays sharp (Nearest + integer scale), and UI text is drawn at full screen resolution, so subtitles are crisp. `viewport` mode would draw text at 480×270 and make it blocky. |
| `display/window/stretch/aspect` | `keep` | Always 16:9, with bars if needed |
| `display/window/stretch/scale_mode` | **`integer`** | Whole-number scaling only: 1080p = ×4, 1440p = ×5 (thin bars), 4K = ×8, 720p and Steam Deck = ×2 (bars) |
| `rendering/textures/canvas_textures/default_texture_filter` | **Nearest** (`0`) | Sharp pixels at every resolution |
| `rendering/2d/snap/snap_2d_transforms_to_pixel` | `true` | Prevents blurry half-pixel placement |
| `rendering/environment/defaults/default_clear_color` | deep night blue `#12172A` | Color behind letterbox areas and the boot screen |
| `application/config/custom_user_dir_name` | `ItaiosAndMelo` | Saves go to `%APPDATA%\ItaiosAndMelo\` (Windows) and `~/Library/Application Support/ItaiosAndMelo/` (macOS) |

**Godot 4.3 API limits.** Do not use features added after 4.3 unless the owner raises the minimum version. Examples:
`Image.create_empty()` (use `Image.create()`), typed dictionaries `Dictionary[K, V]`, `@abstract`, and the `InputEventKey.location` property.

**Pixel rules for world code:**
- Sprite, character and camera positions are whole pixels. Base classes round them.
- Never rotate or scale pixel art by non-integer amounts. Flipping is fine.
  - **Exception: character depth scaling** (owner-approved in Stage 1). Characters (Itaios, Melo, later NPCs)
    scale with depth, from 0.86 at the back wall to 1.14 in the foreground by default (§16; 0.78 and 1.05 before Stage
    13, §28). The scale is snapped so
    the drawn height is always a whole number of pixels, and filtering stays Nearest. Backgrounds, props and UI never scale.
- Imported PNGs use Godot's default 2D import: Lossless, no mipmaps. Never use VRAM compression on pixel art.

**CanvasLayer order (LOCKED).** UI is always on its own `CanvasLayer`, never inside the world.

| Layer | Contents |
|---|---|
| 0 | World: room background, characters, hotspots |
| 10 | HUD |
| 20 | DialogueBox and subtitles |
| 30 | Overlays: ItemSatchel, DetectiveScroll, CityMap, PottersEye |
| 40 | Menus: TitleScreen, Pause, Settings |
| 50 | Scene-transition fades |
| 100 | DebugConsole (debug builds only) |
| 110 | SmartCursor: always on top (added in Stage 1, owner-approved) |

In use since Stage 2: `HUD` (10), `Subtitles` (20), `ItemSatchel` and `CityMap` (30), SceneRouter's fade (50), `DebugConsole` (100) and `SmartCursor` (110).
They all live in the persistent `GameUI` scene, which SceneRouter keeps alive across room changes (§17).
In use since Stage 3: `DialogueBox` (20, owned by the DialogueManager autoload) and `DetectiveScroll` (30, in `GameUI`) (§18).
In use since Stage 4: `PottersEyeOverlay` (30, in `GameUI`) (§19). Driada Sense and sparkle bursts are part of the room
(layer 0) with a high `z_index`, so they draw over the room but under every UI layer.
In use since Stage 5: `FlashbackOverlay` and `MiniGameManager` (30, in `GameUI`) and `ChapterComplete` (40, in `GameUI`) (§20).
In use since Stage 6: `TitleScreen` (40, the main scene), `SettingsMenu` (40: one in `GameUI`, and one inside
`TitleScreen`, its last child so it draws over the title) and `AchievementToast` (10, in `GameUI`) (§21).
In use since Stage 11: `TheEnd` (40, in `GameUI`), the game's last screen (§20, §26).

UI is laid out in 480×270 coordinates. The minimum font size is **8 px at base resolution** (32 px on a 1080p screen).
Settings (Stage 6) offers a text speed and a Readable font; a text *size* option is not built (§13 Q7).

**Integer scaling can be switched off** (owner-approved in the Stage 6 request): Settings > Display > Integer pixel scale
sets `Window.content_scale_stretch` to fractional, so the picture fills the screen on 720p screens and the Steam Deck.
The default stays **On**, so the project setting above is unchanged.

---

## 4. Folder Structure (LOCKED)

```
project.godot              Engine config: display, input, audio bus layout
default_bus_layout.tres    Audio buses: Master, Music, SFX, Voice
CLAUDE.md                  This contract
src/
  autoload/                Singletons, registered in this order (src/autoload/README.md):
                           GameState.gd       ✔ progress, flags, inventory, clues, myths (§17)
                           AudioManager.gd    ✔ buses, music crossfades, SFX, chimes, text blips (§18)
                           SaveManager.gd     ✔ profile slots, auto-save, settings.cfg, F11 (after AudioManager, §21)
                           DialogueManager.gd ✔ runs dialogue JSON, owns the DialogueBox (§18)
                           AchievementManager.gd ✔ achievements, Steam/Epic stubs (before SceneRouter, §21)
                           SceneRouter.gd     ✔ room changes, fades, the persistent GameUI (always last, §17)
  core/                    Reusable base classes: room, character, hotspot, cursor, mini-game
                           AssetLoader.gd     ✔ zero-crash texture/audio/font loader
                           GameFonts.gd       ✔ the Readable font setting (Stage 6, §21)
                           DataLoader.gd      ✔ zero-crash JSON loader
                           GameData.gd        ✔ read-only content index over data/ (§17, §18)
                           TextFormat.gd      ✔ the [greek] text tag and plain-text helper (§18)
                           BaseRoom.gd        ✔ room layers, floor, depth, camera, clicks (§16)
                           CharacterSprite.gd ✔ shared character renderer (equal partners)
                           Itaios.gd          ✔ walks on the floor (NavigationAgent2D)
                           Melo.gd            ✔ flies beside Itaios, or anywhere
                           Npc.gd             ✔ a standing NPC, such as Guard Hector; can leave a room (§18, §22)
                           SparkleBurst.gd    ✔ whole-pixel star bursts (Send Melo, Potter's Eye, magic, §19)
                           HintSystem.gd      ✔ picks Melo's current hint objective and tier (§19)
                           DriadaSense.gd     ✔ the olive-leaf ring and hotspot outlines (§19)
                           MiniGame.gd        ✔ base class of every mini-game scene (§20)
                           MiniGameManager.gd ✔ opens a mini-game as a modal overlay, in GameUI (§20)
                           Hotspot.gd         ✔ clickable area with 8 interaction types (§17)
                           EntryMarker.gd     ✔ where the partners appear on entering a room
                           Diagnostics.gd     ✔ dev self-test (not gameplay)
                           ArtProp.gd         ✔ a painted prop over a room painting, shown by a flag (Stage 12, §27)
  ui/                      GameUI.gd ✔ (persistent UI root), SmartCursor.gd ✔, HUD.gd ✔,
                           Subtitles.gd ✔, ItemSatchel.gd ✔, CityMap.gd ✔, DebugConsole.gd ✔,
                           DialogueBox.gd ✔, DetectiveScroll.gd ✔ (three tabs), PottersEyeOverlay.gd ✔,
                           FlashbackOverlay.gd ✔, ChapterComplete.gd ✔ (Stage 5),
                           TitleScreen.gd ✔, SettingsMenu.gd ✔, AchievementToast.gd ✔ (Stage 6),
                           TheEnd.gd ✔ (the game's last screen, Stage 11)
                           helpers with no scene: PixelGlyph.gd ✔, PixelUI.gd ✔, PortraitFrame.gd ✔,
                           PixelBlockout.gd ✔ (pixel-grid stand-in pictures, §19),
                           RemarkStrip.gd ✔ (parchment remark strip, §20),
                           TitleBackdrop.gd ✔ (the title screen's painted background, §21)
                           planned: a Pause menu
  minigames/               One script per mini-game scene, same name (owner-approved in Stage 5, §13 Q2):
                           VaseReconstructionMiniGame.gd ✔, AgoraPipeMiniGame.gd ✔ (Stage 8, §23),
                           ConstellationDomeMiniGame.gd ✔ (Stage 9, §24),
                           OlympianSymbolsMiniGame.gd ✔ (Stage 10, §25),
                           AcropolisVaultMiniGame.gd ✔ (Stage 11, §26)
scenes/
  core/                    Diagnostics.tscn ✔, BaseRoom.tscn ✔, Itaios.tscn ✔, Melo.tscn ✔
  ui/                      One scene per src/ui script: GameUI ✔, SmartCursor ✔, HUD ✔,
                           Subtitles ✔, ItemSatchel ✔, CityMap ✔, DebugConsole ✔,
                           DialogueBox ✔, DetectiveScroll ✔, PottersEyeOverlay ✔,
                           FlashbackOverlay ✔, ChapterComplete ✔, TitleScreen ✔ (the main scene),
                           SettingsMenu ✔ (Stage 6), TheEnd ✔ (Stage 11)
  rooms/ch1/ … ch5/        Room scenes, named by room ID; they inherit BaseRoom.tscn
                           ch1 (Stage 7, §22): ch1_house.tscn ✔, ch1_olive_lane.tscn ✔, ch1_workshop.tscn ✔,
                           ch1_courtyard.tscn ✔, ch1_dipylon_gate.tscn ✔, ch1_pavilion.tscn ✔,
                           ch1_pigment_alley.tscn ✔
                           ch2 (Stage 8, §23): ch2_agora_square.tscn ✔, ch2_mint.tscn ✔, ch2_stoa_poikile.tscn ✔,
                           ch2_fountain_house.tscn ✔, ch2_bouleuterion.tscn ✔
                           ch3 (Stage 9, §24): ch3_sundial_courtyard.tscn ✔, ch3_scroll_library.tscn ✔,
                           ch3_muses_garden.tscn ✔, ch3_astronomer_study.tscn ✔, ch3_observatory_dome.tscn ✔,
                           ch3_starlight_overlook.tscn ✔
                           ch4 (Stage 10, §25): ch4_cloud_gates.tscn ✔, ch4_apollo_terrace.tscn ✔, ch4_sky_forge.tscn ✔,
                           ch4_athena_sanctuary.tscn ✔, ch4_banquet_balcony.tscn ✔
                           ch5 (Stage 11, §26): ch5_propylaea.tscn ✔, ch5_erechtheion.tscn ✔,
                           ch5_parthenon_vault.tscn ✔, ch5_panathenaea_sunrise.tscn ✔
  minigames/               Mini-game scenes: VaseReconstructionMiniGame.tscn ✔, AgoraPipeMiniGame.tscn ✔ (Stage 8),
                           ConstellationDomeMiniGame.tscn ✔ (Stage 9), OlympianSymbolsMiniGame.tscn ✔ (Stage 10),
                           AcropolisVaultMiniGame.tscn ✔ (Stage 11)
data/
  ui/                      Game-wide interface text: cursor.json ✔ (added in Stage 1, owner-approved),
                           hud.json ✔ (Stage 2), dialogue.json ✔, detective_scroll.json ✔, speakers.json ✔ (Stage 3),
                           potters_eye.json ✔ (Stage 4), flashback.json ✔, minigames.json ✔,
                           chapter_complete.json ✔ (Stage 5), title_screen.json ✔, settings.json ✔ (Stage 6),
                           the_end.json ✔ (Stage 11)
  achievements.json        Every achievement and what unlocks it (Stage 6, §21) ✔
  ch1/ … ch5/              items.json, combinations.json, clues.json, suspects.json, myths.json,
                           hints.json, inspections.json, rooms.json, dialogue/*.json, and since Stage 5
                           flashbacks.json, minigames.json, chapter.json (§20)
                           ch1: every file ✔ (the full chapter, Stage 7), and nine conversations in
                           dialogue/ ✔ (§22 lists them)
                           ch2: every file except combinations.json and flashbacks.json (the chapter has
                           none) ✔ (Stage 8), and seven conversations in dialogue/ ✔ (§23 lists them)
                           ch3: every file except combinations.json and flashbacks.json ✔ (Stage 9), and nine
                           conversations in dialogue/ ✔ (§24 lists them)
                           ch4: every file except combinations.json and flashbacks.json ✔ (Stage 10), and five
                           conversations in dialogue/ ✔ (§25 lists them)
                           ch5: every file except combinations.json and flashbacks.json ✔ (Stage 11), and
                           fifteen conversations in dialogue/ ✔ (§26 lists them)
art/
  backgrounds/ characters/ portraits/ items/ ui/
audio/
  music/ sfx/ voice/ch1/ … ch5/
tools/                     Python helpers: validate_data.py ✔ (Stage 5, §20), import_raw_art.py ✔ (Stage 12, §27),
                           export_voice_sheet.py (planned)
                           Contains .gdignore, so Godot never imports or exports this folder.
EXPORT_GUIDE.md            How to export Windows and macOS builds and upload them to Steam and Epic (Stage 6) ✔
```

Saves and settings are not in the project. They live in the user data folder (§3, §21): `saves/slot_1.json` …
`slot_3.json` and `settings.cfg`.

Empty folders hold a `README.md` describing what goes there, because Git does not track empty folders.

---

## 5. Naming Conventions

| What | Style | Example |
|---|---|---|
| Scripts and the scenes that pair with them | PascalCase, same name | `src/ui/DialogueBox.gd` ↔ `scenes/ui/DialogueBox.tscn` |
| Content identified by a data ID | lowercase snake_case = the ID | `scenes/rooms/ch1/ch1_agora.tscn`, `art/items/clay_shard.png` |
| Backgrounds | `bg_<chapter>_<room>.png` | `bg_ch1_agora.png` |
| Potter's Eye close-ups | `insp_<inspection_id>.png` in `art/backgrounds/`, 256×192 (Stage 4, §13 Q22) | `insp_ch1_broken_amphora.png` |
| Clue pictures | `<clue_id>.png` in `art/items/`, 24×24 (Stage 4, §13 Q20) | `art/items/clue_fresh_break.png` |
| Flashback panels | `fb_<flashback_id>_<panel number>.png` in `art/backgrounds/`, 320×180, numbered from 1 (Stage 5, §13 Q26) | `fb_ch1_origin_memory_1.png` |
| Mini-game pictures | `mg_<minigame_id>.png` in `art/backgrounds/`, up to 280×176, transparent background (Stage 5, §13 Q26) | `mg_ch1_vase_reconstruction.png` |
| Painted props (Stage 12) | `prop_<room_id>_<thing>.png` in `art/backgrounds/`, drawn over the room painting by an `ArtProp` node (§27) | `prop_ch1_workshop_decoy.png` |
| Mini-game scenes and scripts | PascalCase, the same name in `scenes/minigames/` and `src/minigames/` | `VaseReconstructionMiniGame.tscn` ↔ `.gd` |
| Flashback and mini-game IDs | `<chapter>_<what>` | `ch1_origin_memory`, `ch1_vase_reconstruction` |
| Character sprites | `<character>/<character>_<anim>.png`. Animations in use: `idle` (everyone), `walk_side` (Itaios), `fly_side` (Melo) | `art/characters/itaios/itaios_walk_side.png` |
| Cursor icons | `ui_cursor_<verb>.png` | `art/ui/ui_cursor_pick_up.png` |
| Other UI art | `ui_<element>.png` | `art/ui/ui_hud_map.png`, `ui_hud_scroll.png`, `ui_hud_melo.png`, `art/ui/ui_city_map.png` |
| Hotspot IDs | `<chapter>_<room short name>_<thing>` | `ch1_workshop_potters_wheel` |
| Story flags | `<chapter>_<what happened>` | `ch1_took_clay_lump` |
| Line IDs | `<chapter>_<topic>_<4-digit number>` | `ch1_workshop_owl_0002` |
| Inspections and their details | Inspection IDs follow `<chapter>_<thing>`. Detail IDs are short and only unique inside their inspection | `ch1_broken_amphora`, `fresh_break` |
| Entry markers | Node name = the room ID the partners come **from**, or `Default` | `EntryMarkers/ch1_kerameikos_courtyard` |
| Portraits | `<character>/<character>_<emotion>.png`, emotions as in §18 | `art/portraits/melo/melo_happy.png` |
| Music, SFX, UI sounds | `mus_`, `sfx_`, `ui_` prefix | `mus_ch1_agora.ogg`, `sfx_door_creak.ogg` |
| Achievement IDs and pictures | snake_case ID; picture `art/ui/ui_ach_<id>.png`, 16×16 (Stage 6). Chapter achievements start with the chapter | `ch1_clear`, `art/ui/ui_ach_ch1_clear.png` |
| Store achievement names | Steam API name `ACH_<ID IN CAPITALS>`, Epic ID = the ID (both can be overridden in the data) | `ACH_CH1_CLEAR` |
| Voice lines | `<line_id>.ogg` | `audio/voice/ch1/ch1_agora_0001.ogg` |
| Input actions, JSON keys, IDs | snake_case | `toggle_satchel`, `"line_id"` |
| GDScript | `snake_case` functions and variables, `_private` with a leading underscore, `CONSTANT_CASE`, `PascalCase` for `class_name`, signals in past tense (`item_added`) | |

**Chapter 1's IDs (Stage 7).** The owner's Chapter 1 pack names items `item_<name>` (`item_kiln_stamp`), clues
`clue_<name>`, myths `myth_<name>`, the close-up `inspect_forged_shard` and its details `hs_<name>`. They are used as
given (§13 Q37). Item icons keep short file names through each item's `icon` (`art/items/kiln_stamp.png`). The pack's
story flags got the `ch1_` prefix (`has_real_impression` is `ch1_has_real_impression`).

**Chapter 2's IDs (Stage 8)** follow the same pattern: `item_olive_oil`, `clue_hollow_herma`, `myth_agora`, the
close-up `inspect_herma_base` and its detail `hs_herma_mortar`, as the pack gives them (§13 Q37 covers both
chapters). Its two unprefixed flags got the `ch2_` prefix (`inspected_herma_base` is `ch2_inspected_herma_base`).

**Chapter 3's IDs (Stage 9)** follow the same pattern: `item_gear_key`, `clue_mirror_prism`, `myth_pegasus`, the
close-up `inspect_sundial_base` and its detail `hs_reflected_beam`, as the pack gives them (§13 Q37). Its four unprefixed
flags got the `ch3_` prefix (`inspected_sundial`, `found_mirror_prism`, `eudoxus_cleared` and `saw_three_owls_sketch`
became `ch3_inspected_sundial` and so on).

**Chapter 4's IDs (Stage 10)** follow the same pattern: `item_winged_pass`, `clue_eris_apple_crest`, `myth_hermes`, the
close-up `inspect_chaos_trinkets` and its detail `hs_golden_apple`, as the pack gives them (§13 Q37). Its five unprefixed
flags got the `ch4_` prefix (`has_winged_pass`, `has_laurel_seal`, `found_eris_crest`, `has_athena_seal` and
`eris_exposed` became `ch4_has_winged_pass` and so on). The pack's joint suspect `hephaestus_aphrodite` uses
Hephaestus's portrait (`"portrait": "hephaestus"`, §13 Q75).

**Chapter 5's IDs (Stage 11)** follow the same pattern: `item_zenon_slate_note`, `clue_vault_latch`, `myth_acropolis`,
the close-up `inspect_zenon_note` and its detail `hs_caryatid_latch`, as the pack gives them (§13 Q37). Its four
unprefixed flags got the `ch5_` prefix (`found_vault_latch`, `propylaea_open`, `vault_stairs_open` and `zenon_confessed`
became `ch5_found_vault_latch` and so on). The pack's suspect `zenon` would clash with Chapter 3's suspect of the same
ID (IDs are unique across chapters), so it is `zenon_mastermind`, with Zenon's portrait (`"portrait": "zenon"`,
§13 Q78). The mini-game is `ch5_three_owls_lock`, and the escort guards' NPC and speaker ID is `escort_guard`.

---

## 6. Characters (LOCKED)

**Itaios** (data ID `itaios`): a 10-year-old Athenian potter's apprentice with warm chestnut-brown, softly wavy hair, a linen tunic and a clay-smudged apron.

**Melodeia, "Melo"** (data ID `melo`): a curly honey-blonde fairy Dryad with olive-leaf wings who floats gracefully beside Itaios. Melo is equal-partner-sized, never a tiny sidekick sprite.

**Equal-partner rules:**
- **Same in-world canvas.** Both use the same sprite canvas (52×70 since Stage 13, 48×64 before, §28) and similar visible height. Melo floats with a gentle bob that moves in whole pixels.
- **Identical dialogue portrait frames.** Both frames have the same size (64×64 canvas), border, name plate and text size. Neither frame is ever larger, smaller or lower in priority.
  - **Speaking state** (owner-approved in Stage 3): the frame that is listening dims slightly while the speaker's frame
    animates. The dim is the same for every character, so Itaios dims when Melo talks exactly as Melo dims when he talks.
    It is the only way the two frames may differ. Both frames are one script (`PortraitFrame`), so they cannot drift apart.
  - In a conversation with an NPC, Itaios and Melo share the partner frame (left): whoever speaks takes it.
- **Shared detective work.** Both contribute ideas, deductions and puzzle solutions. Neither is written or framed as the other's helper.

**Art canvas sizes.** These are provisional defaults used by placeholders; the art stage confirms them.

| Folder | Canvas |
|---|---|
| `art/backgrounds/` | 480×270 (scrolling rooms are wider; height stays 270) |
| `art/characters/` | 52×70 per frame for the partners (Stage 13); every NPC at its own size (§28) |
| `art/portraits/` | 64×64 |
| `art/items/` | 24×24 |
| `art/ui/` | 16×16 grid |

---

## 7. Zero-Crash Asset Fallback (LOCKED)

`src/core/AssetLoader.gd` (`class_name AssetLoader`, static functions, no autoload needed):

```gdscript
AssetLoader.load_texture(path, placeholder_size := Vector2i.ZERO) -> Texture2D   # never null
AssetLoader.load_audio(path, kind := AssetLoader.AudioKind.AUTO) -> AudioStream  # never null
AssetLoader.has_texture(path) -> bool
AssetLoader.has_audio(path) -> bool
AssetLoader.resolve_path(path, extensions) -> String       # "" if nothing loadable
AssetLoader.get_missing_assets() -> Dictionary             # {requested_path: "texture"/"audio"}
AssetLoader.clear_cache()
AssetLoader.make_placeholder_texture(label, size, seed_text) -> ImageTexture
AssetLoader.make_fallback_blip(kind) -> AudioStreamWAV
AssetLoader.load_font(path) -> Font                         # Stage 6: null if absent, never "missing"
```

`load_font` is for optional fonts (the Readable font, §21): a missing font file is not an error and is not listed in
`get_missing_assets()`, because the game has a built-in choice.

**What happens when a file is missing:**
- **Texture:** you get a bright checkerboard with a 1px frame and a tiny pixel-font label such as `MISSING / CLAY_SHARD`. It is built with `Image.create()` and `ImageTexture`. The size comes from the folder (§6 table) unless you pass one, and the color comes from the path, so different missing files look different.
- **Audio:** you get a short, soft, click-free tone built as `AudioStreamWAV`. Each kind sounds different:

  | Kind | Sound |
  |---|---|
  | SFX | Falling "plip" |
  | MUSIC | Gentle two notes |
  | VOICE | "Mm-hm" chirp |
  | UI | Tiny tick |

  AUTO picks the kind from the folder or a `ui_` prefix.
- **Logging:** a yellow warning is printed once per path, and the path is added to `get_missing_assets()`.
- **Alternate formats:** the loader tries other extensions automatically: `.png` → `.webp`, and `.ogg` → `.wav` → `.mp3`.

**Rules:**
1. Never use `load()`, `preload()` or `ResourceLoader.load()` directly for anything in `art/` or `audio/`. A `preload` of a missing file is a parse error that breaks the whole script.
2. Never put art or audio inside a `.tscn` or `.tres` as an `ext_resource`, because a missing dependency can stop the scene from loading. Scenes store **paths** (for example `@export_file("*.png") var texture_path: String`), and code assigns them at runtime through `AssetLoader`.
3. Check existence with `ResourceLoader.exists()`, never `FileAccess.file_exists()`. Exported builds remap imported files, so `file_exists` returns false for real assets.
4. A missing voice line plays the chirp and the subtitle still shows. Dialogue advances on player input or a timer, never only when the voice finishes.
5. Call AssetLoader from the main thread only (for now).
6. The same principle applies to data. When the data loader is built, missing or malformed JSON must log an error and fall back to safe empty defaults, never crash.
7. **Release builds must report zero missing assets** (§12 release checklist).

---

## 8. Audio Buses (LOCKED)

`default_bus_layout.tres` (linked from `audio/buses/default_bus_layout` in `project.godot`):

| Bus | Sends to | Volume | Used for |
|---|---|---|---|
| `Master` | n/a | 0 dB | Everything |
| `Music` | Master | 0 dB | Music tracks |
| `SFX` | Master | 0 dB | Sound effects and UI sounds |
| `Voice` | Master | 0 dB | Spoken dialogue |

- Always set the `bus` of every `AudioStreamPlayer`. Never leave sounds on Master.
- AudioManager (Stage 3) owns the bus names as constants: `AudioManager.BUS_MUSIC`, `BUS_SFX`, `BUS_VOICE`.
- Dialogue text blips play on **SFX** for now (`AudioManager.TEXT_BLIP_BUS`). Voice acting will use Voice.
- Room sounds (the interaction tick, `GameUI.play_sound()`) play through `AudioManager` on SFX. Stage 2's `Subtitles` plays hotspot voice clips on Voice with its own player, until AudioManager takes voice over.
- Stage 4's sounds (`ui_hint`, `ui_driada_sense`, `ui_mythic_magic`, `ui_sparkle`, `ui_potters_eye` in `audio/sfx/`) play
  through `AudioManager.play_ui()` on SFX, with built-in chimes while the files are missing. Potter's Eye remarks play
  their voice clips on Voice with the overlay's own player, the same way as `Subtitles`.
- Stage 5's sounds (`ui_flashback`, `ui_page_turn`, `ui_chapter_complete`, `sfx_piece_lift`, `sfx_clay_clink` in
  `audio/sfx/`) also play through `AudioManager.play_ui()` on SFX, with built-in chimes while missing. Flashback captions
  and mini-game remarks play their voice clips on Voice with their own players, like Potter's Eye.
- Stage 6's sounds (`ui_achievement`, `ui_menu_select`, `ui_menu_back` in `audio/sfx/`) play through
  `AudioManager.play_ui()` on SFX, with built-in chimes while missing. The title screen plays `audio/music/mus_title.ogg`.
- Stage 9's ring chords (`sfx_star_chord_1` … `_3` in `audio/sfx/`, `AudioManager.SOUND_STAR_CHORDS`) play through
  `AudioManager.play_ui()` on SFX when a Sky Dome ring locks, with built-in lyre-like chords (C, F and G major) while missing.
- Stage 10's crest chimes (`sfx_crest_chime_1` … `_8` in `audio/sfx/`, `AudioManager.SOUND_CREST_CHIMES`) play through
  `AudioManager.play_ui()` on SFX when a symbol is matched on the Olympian Crest Lock, one bell per match, rising up a
  C-major scale, with built-in bells while missing. A wrong match plays the gentle `ui_wrong_clue` chime.
- Stage 11 adds no new sound for its mini-game: the Three Owls Harmony Lock reuses the crest bells (a relic's bell
  rises C, E, G; the seal plays the high C), the first star chord when the olive-leaf ring locks, and `ui_wrong_clue`,
  `ui_hint`, `ui_aha` and `sfx_piece_lift`. THE END plays `ui_chapter_complete` once it has faded in. The Propylaea's
  torch gag uses a new file name, `sfx_torch_whoosh` (a room `sfx`, missing for now, so the built-in plip plays).
- The Settings volume sliders (Master, Music, Sound effects) call `AudioManager.set_bus_volume(bus, 0.0–1.0)` through
  `SaveManager`, which stores them in `settings.cfg` and applies them at start-up (§21). There is no Voice slider yet; the
  Voice bus follows Master. Ducking music under voice is AudioManager's job (planned, with voice acting). No bus effects yet.

---

## 9. Input Map

Letter keys use the **key label** (keycode), so they always match the letter printed on the key: I = satchel, J = journal scroll, M = map, E = Potter's Eye, H = hint.
Other keys use the **physical position**. Godot's built-in `ui_*` actions stay available for menu navigation.

| Action | Keyboard | Mouse | Gamepad |
|---|---|---|---|
| `interact` | | Left click | A |
| `examine` | | Right click | X |
| `advance_dialogue` | Space, Enter, Keypad Enter | | A |
| `pause_menu` | Esc | | Start |
| `toggle_satchel` | I | | Y |
| `toggle_scroll` | J | | Back / View |
| `toggle_map` | M | | D-pad Up |
| `potters_eye` | E | | RB |
| `show_hotspots` | Tab | | LB |
| `hint` | H | | D-pad Down |
| `toggle_fullscreen` | F11, Alt+Enter | | |
| `toggle_debug_console` | F9, `` ` `` (key left of 1) | | |
| `cursor_left` / `right` / `up` / `down` | | | Left stick (virtual cursor, planned) |

Note: Alt+Enter also matches `advance_dialogue`'s Enter. The DialogueBox and Subtitles both ignore Enter while Alt is held.

In use:
- `interact` (Stage 1): performs whatever the SmartCursor shows: walk, the hotspot's verb, use the held item, or pick an item in the satchel. While a line is on screen, a click skips it.
- `examine` (Stage 2): right-click puts the held item back, or closes the City Map. It does not Look yet (§13).
- `advance_dialogue`: Space or Enter skips the current line.
- `pause_menu`: Esc closes the City Map or the DebugConsole (the pause menu itself is planned).
- `toggle_satchel`: I pins the satchel open or closes it. `toggle_map`: M opens or closes the City Map.
- `toggle_debug_console`: F9 or `` ` ``, debug builds only.

In use since Stage 3 (§18):
- `advance_dialogue` and `interact` (left click anywhere, Space, Enter, gamepad A) finish the typing line, or go to the next one.
- `toggle_scroll` (J) opens the Detective Scroll to read clues while a room is on screen (it closes the City Map first).
  During a suspect conversation's choices it opens it to present a clue.
- `pause_menu` (Esc) closes the Scroll. Godot's `ui_up` / `ui_down` / `ui_accept` move between and pick choices.
- During a conversation, M, I, H, E and Tab do nothing, and so does J outside the choices.

In use since Stage 4 (§19):
- `hint` (H), or a left click on the Melo button (top right): Melo's next hint.
- `show_hotspots` (Tab, gamepad LB), or a right click on the Melo button: Driada Sense. It is a press, not a hold;
  the outlines last 3.5 s.
- Space and Enter only skip a subtitle line or advance dialogue. Since Stage 5 (owner decision, §13 Q23) Space never
  starts Driada Sense; Tab and a right click on the Melo button do.
- `potters_eye` (E) reopens the last close-up of this session. Inside Potter's Eye, E, Esc or a right click closes it,
  and Space or Enter skips a remark.
- `toggle_scroll` (J), or the Scroll button (top left), opens the Detective Scroll.
- While the Scroll or Potter's Eye is open, the room's keys (M, I, J, H, E, Tab, Space) do nothing. While the City Map
  is open, Melo's keys (H, Tab) and E wait until it closes.

In use since Stage 5 (§20):
- **Flashbacks:** a left click anywhere, Space or Enter finishes the typing caption, then goes on (the last caption
  closes the book). `pause_menu` (Esc) or the Skip button closes it at once; it still counts as watched.
- **Mini-games:** drag with the left mouse button. `pause_menu` (Esc) or Leave goes back to the room (the pieces stay
  where they are), and Continue once it is solved. Space or Enter skips a remark, then continues once solved. In the
  Vase Reconstruction, while "Turn pieces" is on, a right click or **R** turns a shard (R is a fixed key, not an action).
- **Chapter Complete banner:** `pause_menu` (Esc) closes it, like Keep exploring.
- While a flashback, mini-game or the banner is open, the room's keys do nothing (`GameUI.is_modal_open()`).

In use since Stage 6 (§21):
- `pause_menu` (Esc) in a room opens the **Settings menu** (also during a conversation) when nothing else that Esc
  closes is open (the City Map, Scroll, Potter's Eye, a flashback, a mini-game or the banner close first, as before).
  The gear button at the top right of the HUD does the same. Inside Settings, Esc, Back or a click outside the scroll
  closes it. While it is open, nothing behind it reacts to keys or clicks.
- `toggle_fullscreen` (F11, Alt+Enter) is handled by `SaveManager` everywhere (title screen, menus, rooms, Diagnostics),
  and the choice is remembered in `settings.cfg`.
- On the title screen, `pause_menu` (Esc) closes the open dialog or the Profiles panel. `ui_up` / `ui_down` /
  `ui_accept` move between and press buttons; Enter in the name box starts the adventure (since Stage 13 also in
  Godot 4.4 and later, where the name box keeps Enter for itself, §28).

In use since Stage 11 (§20, §26):
- **The Three Owls Harmony Lock:** drag a relic or the seal with the left mouse button, or click it and then click a
  niche or the middle; a right click puts it back. A left click on the olive-leaf ring turns it one step clockwise;
  a right click on it, or **R** over it, turns it back (R is a fixed key, as in the other mini-games). Esc or Leave
  goes back to the room, Space or Enter skips a remark, then continues once solved.
- **THE END:** a left click, Space or Enter during the fade shows the whole screen at once; then only **Return to
  Title** reacts. Esc does nothing there (the Settings menu does not open over it).

---

## 10. Data Conventions

The purposes below are working assumptions. Each file's exact schema is locked in the data stage.

| File (per `data/chN/`) | Purpose |
|---|---|
| `items.json` | Item Satchel items: id, name, description, icon |
| `combinations.json` | Item + item (or item + hotspot) → result |
| `clues.json` | Clues recorded in the Detective Scroll |
| `suspects.json` | Suspects and their profiles |
| `myths.json` | Myth and lore entries unlocked during play |
| `hints.json` | Tiered hints per puzzle |
| `inspections.json` | Close-up inspection content (Potter's Eye) |
| `rooms.json` | Rooms, exits, hotspots, City Map info |
| `dialogue/*.json` | One conversation per file; every line has `line_id`, `speaker`, `text` |
| `flashbacks.json` | Storybook flashbacks: panels and captions (Stage 5) |
| `minigames.json` | Mini-games: scene, text, rewards and settings (Stage 5) |
| `chapter.json` | The chapter's number, title and the flag that completes it (Stage 5) |

Game-wide files live in `data/ui/`:

| File | Purpose |
|---|---|
| `ui/cursor.json` | SmartCursor hover labels, keyed by verb ID (`walk`, `look`, `pick_up`, `talk`, `use`, `send_melo`, `go_to`, and `inspect` since Stage 4; `default` stays empty). Since Stage 2 also `named` (for example `"Pick up {name}"`) and `held_item` (`"Use {item} on {name}"`, `"Use {item} with {name}"`) templates |
| `ui/hud.json` | HUD, Item Satchel and City Map text, in `hud`, `satchel` and `city_map` sections (Stage 2). Since Stage 4 also the Scroll and Melo button labels and the HUD's "new clue" / "new story" notes |
| `ui/dialogue.json` | DialogueBox text: the Clue button, the "new clue" and "new myth" notes (`{name}` and `{title}` are filled in), and the "Aha!" and "Hmm..." banners (Stage 3) |
| `ui/detective_scroll.json` | Detective Scroll text: title, tab, prompt and button labels, empty-list messages (Stage 3), plus the suspect labels and the Myth / History labels (Stage 4) |
| `ui/potters_eye.json` | Potter's Eye text: title, checklist, "Found {found} of {total}", help line, and the "new clue" / "new story" notes (Stage 4) |
| `ui/speakers.json` | Everyone who can speak in a conversation, keyed by speaker ID: `name` (name plate), `blip` (`itaios`, `melo` or `npc`) and optional `blip_pitch` (1.0 = normal) (Stage 3) |
| `ui/flashback.json` | Flashback viewer text: `title` (`"A memory: {title}"`), `help` and `skip_button` (Stage 5) |
| `ui/minigames.json` | Text every mini-game shares: `help_button`, `rotate_on`, `rotate_off`, `leave_button`, `continue_button`, `progress` (`{placed}`, `{total}`) and `all_done` (Stage 5) |
| `ui/chapter_complete.json` | The Chapter Complete banner: `heading` (`{number}`), `clues` and `myths` (`{found}`, `{total}`), `time` (`{time}`), `next`, `keep_exploring` and `play_again` (Stage 5) |
| `ui/title_screen.json` | Title screen text: the menu, the Profiles panel (`slot_number`, `chapter_line`, `room_line` and so on), the name and confirm dialogs, `last_adventure` (`{name}`, `{room}`) and `version` (`{version}`) (Stage 6) |
| `ui/settings.json` | Settings menu text: headings, row labels, choices, `volume_value` (`{percent}`) and the `preview` line (BBCode and `[greek]` allowed) (Stage 6) |
| `ui/the_end.json` | THE END screen: `heading` ("THE END") and `return_button` ("Return to Title") (Stage 11) |

Since Stage 6, `ui/hud.json`'s `hud` section also has `settings_button` (the gear's hover label) and
`achievement_heading` ("Achievement unlocked!"). `data/achievements.json` is the one game-wide file outside `ui/` (§21).

- Files are UTF-8 with 2-space indentation. No comments (Godot's JSON parser rejects them) and no trailing commas (Godot 4.3 tolerates them, but standard JSON and Python's `json`, used by `validate_data.py`, do not).
- Load JSON with `DataLoader.load_dictionary(path)` (§16). A missing or broken file logs one red error and returns `{}`.
- IDs are lowercase snake_case and **unique across all chapters**. Files refer to each other by ID only.
- Voice file = `audio/voice/chN/<line_id>.ogg`. Item icon = `art/items/<item_id>.png`.
- `tools/validate_data.py` (Stage 5, §20) checks syntax, unique IDs and `line_id`s, cross-references, the room scenes'
  hotspots, `project.godot`'s autoloads and main scene and, with `--assets`, asset presence. Run
  `python3 tools/validate_data.py` after every data change.

**Stage 2 schemas.** These hold the sample content. The data stage may add keys, but should keep these working.
`GameData` (§17) merges every `data/ch1/` … `data/ch5/` folder; a chapter file that does not exist yet is skipped quietly.

- `items.json`: `{"items": [{"id", "name", "description", "icon"?}]}`. `icon` defaults to the ID, so the icon is `art/items/<id>.png`.
- `combinations.json`:
  - `{"combinations": [{"id", "items": [a, b], "result", "consumes"?, "lines"}], "fallback_lines": {...}}`.
  - The order of the two items does not matter. `consumes` lists which inputs are used up; the default is both.
  - `fallback_lines` holds the chapter's witty "that doesn't work" lines: `item_with_item` (two items that don't combine) and `item_on_hotspot` (an item used on the wrong object).
- `rooms.json`:
  - `{"start_room", "rooms": [{"id", "name", "region", "map_position": [x, y], "unlocked_at_start", "hotspots": [...]}]}`.
  - `region` is `athens` or `olympus`. `map_position` is where the pin's tip goes on the 480×270 City Map.
  - Each hotspot entry is `{"id", "name"?, "sfx"?, "lines": {...}}`, with the player-facing text and sounds only. Its behaviour (type, items, flags, door target) is set on the Hotspot node in the room scene (§17).
  - `sfx` is a file name in `audio/sfx/` without `.ogg`.
- **Lines and beats.**
  - A *line* is `{"line_id", "speaker", "text"}`. `speaker` is `itaios`, `melo`, or any other ID such as `owl`; other speakers' text appears over the hotspot.
  - A *beat* is one line, or an array of lines played in a row.
  - Every `lines` value is an array of beats. Each click plays the next beat and loops back, so a second click gets a new remark.
- **Line situations** (the keys of a hotspot's `lines`):

  | Key | Plays when |
  |---|---|
  | `default` | A normal click, after the action (pick up, gag and so on) |
  | `success` | The right item is used on a `USE_TARGET` |
  | `wrong_item` | Any other item is used on it. If there is no `wrong_item`, the chapter's `item_on_hotspot` fallback plays |
  | `locked` | Its `required_flag` is not met yet |
  | `done` | It is clicked again after its `sets_flag` is already set. If there is no `done`, `default` plays |

**Stage 3 schemas.** Same rules: the data stage may add keys, but should keep these working.

- `clues.json`: `{"clues": [{"id", "name", "description"}]}`. Shown in the Detective Scroll.
- `myths.json`: `{"myths": [{"id", "title", "text"}]}`. Unlocked by conversations; their encyclopedia view is planned.
- `ui/speakers.json`: `{"<speaker_id>": {"name", "blip", "blip_pitch"?}}`. Every conversation speaker must be listed.
  Subtitle lines in `rooms.json` may use other speakers (such as `owl`).
- `dialogue/<conversation_id>.json`: see §18. The file name must equal `conversation_id`.
- Text in conversations, clues and myths may use Godot BBCode (`[b]`, `[i]`, `[color]`) plus the house tag for Greek words:
  `[greek]agora[/greek]` (blue italics) or `[greek=marketplace]agora[/greek]` (adds a soft "(marketplace)" after it).

**Stage 4 schemas.** Same rules. Every file is checked on load: a mistake logs one red error naming the file and the
entry, and that entry (or key) is skipped.

- `clues.json` gains two optional keys:
  - `summary`: one short line, shown in italics under the clue's name in the Scroll;
  - `icon`: the picture's file name, default the clue ID (`art/items/<icon>.png`, 24×24).
  - A clue that a Potter's Eye detail gives gets an **Examine Again** button in the Scroll automatically.
- `myths.json` gains `kind`: `"myth"` (the default: gods and heroes) or `"history"` (real Classical Athens).
- `suspects.json`: `{"suspects": [{"id", "name", "role", "alibi", "portrait"?, "appears_when"?, "notes": [{"id", "text", "required_flag"?}]}]}`.
  - `portrait` is a portrait character ID (default: the suspect ID), so the art is `art/portraits/<portrait>/<portrait>_neutral.png`.
  - A suspect joins the Suspects tab once `appears_when` holds (a flag condition, as in §17), or once
    `GameState.add_suspect_note(suspect_id)` is called.
  - A note shows once its `required_flag` holds (no flag = always), or once `GameState.add_suspect_note(suspect_id, note_id)`
    is called. Notes stay in file order.
- `inspections.json`: `{"inspections": [{"id", "title", "image"?, "sets_flag"?, "intro_lines", "complete_lines", "details": [...]}]}`.
  - `image` defaults to `res://art/backgrounds/insp_<id>.png` (256×192, drawn at that size, never scaled).
  - `intro_lines` are beats: the first plays on the first visit, and the others take turns on later visits.
    `complete_lines` play when the last detail is found, and then `sets_flag` is set.
  - A detail is `{"id", "label", "x", "y", "radius", "clue"?, "myth"?, "sets_flag"?, "lines"}`.
    - `x` and `y` are the centre of its hidden circle, as fractions (0–1) of the picture's width and height.
      `radius` is a fraction of the width (above 0, at most 0.5).
    - `label` shows in the checklist once it is found ("Something odd..." until then).
    - Finding it gives `clue` and `myth`, sets `sets_flag` and plays `lines` (beats).
- `hints.json`: `{"objectives": [...], "all_done": [beats], "driada_sense": {"magic": [beats]}}`.
  - An objective is `{"id", "available_when"?, "done_when", "tiers": [beat, beat, beat]}`, with exactly three tiers:
    a playful nudge, a mythology clue and the clear next step.
  - `available_when` and `done_when` are one flag condition or a list of them (all must hold). The current objective is
    the first one, in file order, that is available and not done.
  - `all_done` plays when no objective is left. `driada_sense.magic` holds Melo's "real magic" barks, played in turn.
    A chapter without these falls back to chapter 1's.

**Stage 5 schemas.** Same rules (each mistake is one red error naming the file and entry; that entry is skipped).
`tools/validate_data.py` checks all of them.

- `flashbacks.json`: `{"flashbacks": [{"id", "title", "sets_flag"?, "myth"?, "panels": [{"image"?, "lines"}]}]}`.
  - `panels` are shown in order (3 for a storybook flashback). `image` defaults to
    `res://art/backgrounds/fb_<id>_<panel number>.png` (320×180); a missing picture shows AssetLoader's checkerboard.
  - `lines` are the panel's captions (beats, as in `rooms.json`). The speaker `narrator` is the storyteller: no name,
    soft italics. Every other speaker shows their name, in Itaios's and Melo's colours.
  - When the last caption is read (or Skip is pressed), `sets_flag` is set and `myth` is unlocked, with a HUD note.
- `minigames.json`: `{"minigames": [{"id", "scene", "title", "instructions"?, "image"?, "sets_flag"?, "consumes_item"?,
  "gives_clue"?, "gives_myth"?, "follow_up_conversation"?, "settings"?, "lines"?}]}`.
  - `scene` is a scene name in `scenes/minigames/` without `.tscn`. `image` defaults to
    `res://art/backgrounds/mg_<id>.png`. `instructions` must fit the top bar (about 36 characters).
  - When it is solved: `sets_flag` is set and `consumes_item` leaves the satchel at once. When the player presses
    Continue: `gives_clue` and `gives_myth` are awarded with HUD notes, then `follow_up_conversation` starts.
  - `settings` and the `lines` situations belong to the mini-game (§20). Each situation is a list of beats, played in turn.
- `chapter.json`: `{"id", "number", "title", "complete_flag"}`. When `complete_flag` becomes set, the Chapter Complete
  banner shows as soon as no conversation or overlay is open. The title screen's profile rows show the chapter's
  number and title (Stage 6).
- `combinations.json` entries may add `sets_flag`, set when the two items combine.
- Conversations (§18) may add:
  - `conditional_starts`: `[{"required_flag", "node"}]`. The first entry whose condition holds is where the conversation
    begins; otherwise `start_node`. This is how one NPC says different things on later visits.
  - line keys `add_item` and `remove_item` (one item ID or a list), applied when the line appears;
  - a list of conditions in a choice's `required_flag` or `hide_if_flag` (all must hold), the same rule as hints.

**Stage 6 schema.** `data/achievements.json`: `{"achievements": [{"id", "name", "description", "trigger", "icon"?,
"hidden"?, "steam_api_name"?, "epic_id"?}]}`. §21 describes the triggers. Same rules: one red error per mistake, and
`tools/validate_data.py` checks it.

**Stage 7 additions.** Same rules, and `tools/validate_data.py` checks all of them. §22 shows them in use.

- `rooms.json` hotspot `lines` gain the situation `sensed`. It plays once, the first time Melo's Driada Sense reaches the
  hotspot. A plain hotspot needs a `sensed_flag` on its node (§17). On a `has_mythic_magic` hotspot it replaces the
  chapter's "real magic" bark the first time.
- Every line (in `rooms.json`, conversations, flashbacks, inspections, mini-games, hints and combinations) may carry two
  notes that the game never shows:
  - `pronunciation_notes`: `{"Meidias": "MEE-thee-ahs"}`, for voice actors;
  - `direction`: a stage direction, for example `"laughing"`, or the flashback panel a caption belongs to.
- Conversations (§18) may add:
  - `item_starts`: `{"<item_id>": "<node_id>"}`. Using that satchel item on the speaker's `TALK` (or `EXAMINE`) hotspot
    opens the conversation at that node, for example a trade.
  - A `present_clue_targets` value may be a list instead of one node: `[{"required_flag"?, "node"}]`. The first entry
    whose conditions all hold is the target. When none holds, the clue gets a wrong-clue reaction.
- `chapter.json` may add `pronunciation_guide`: `{"<word>": "<how to say it>"}`, for voice actors.
- The Vase Reconstruction's `settings` may add `motif`: `"apple"` (the default) or `"chicken"`, the painting on its
  built-in stand-in amphora.

**Stage 8 additions.** Same rules, and `tools/validate_data.py` checks all of them. §23 shows them in use.

- `chapter.json` may add `first_room`: the room the chapter starts in. When the next chapter's `chapter.json` names
  one, the previous chapter's banner offers **On to Chapter N!** (§20). It must be one of that chapter's own rooms.
- A chapter may leave out `combinations.json`: using two items that don't combine then plays Chapter 1's
  `fallback_lines`, as before (a chapter without its own falls back to chapter 1's).
- `data/ui/chapter_complete.json`: `next` now has `{next}` (the next chapter's number), and two new keys:
  `next_ready` (`{next}`, `{title}`: shown when the next chapter exists) and `next_chapter` (`{next}`: the button).
- `data/ui/minigames.json` gains `pipes_progress` (`{placed}`, `{total}`) and `pipes_done`, for the Agora Pipe puzzle.
- The Agora Pipe mini-game's `settings` (§20): `columns`, `rows`, `inlet_row`, `outlet_row`, `path` (the solution
  route as `[column, row]` cells, from `[0, inlet_row]` to `[columns − 1, outlet_row]`), `tricky_tiles` (cells on the
  path that **Ask Melo for Help** locks first) and `help_locks` (how many tiles one press locks, default 2).
- A hotspot whose `required_item_id` opens a mini-game may now have `success` lines and a `sets_flag`: the first use
  says the lines, then opens the mini-game (§17).

**Stage 9 additions.** Same rules, and `tools/validate_data.py` checks all of them. §24 shows them in use.

- `chapter.json` may add `next_title`: the next chapter's name before that chapter is built. While the next chapter has
  no `first_room`, the banner says "Their next adventure: Chapter N, <next_title>!" instead of "will return in
  Chapter N" (§20). Chapter 3 names "Mount Olympus".
- `data/ui/chapter_complete.json` gains `next_teaser` (`{next}`, `{title}`).
- `data/ui/minigames.json` gains `rings_progress` (`{placed}`, `{total}`), `rings_done` and `ring_hover` (`{name}`),
  for the Constellation Dome.
- The Constellation Dome mini-game's `settings` (§20): `steps` (how many places a ring stops at in one turn, default
  12), `help_order` (the rings Melo turns first, 0 = the inner ring) and `rings` (1 to 3, from the inside out), each
  `{"start": <step, not 0>, "constellations": [{"id", "name", "angle"}]}`. `id` picks the star pattern drawn in
  code (`ursa_major`, `lyra`, `pegasus`, `orion`), `name` is shown on the scroll and the cursor, and `angle` is where
  it belongs, in degrees clockwise from the top.
- A room scene's Hotspot may set `show_when_flag` (§17): hidden until that condition holds. The validator checks its
  flags like `hide_when_flag`'s.

**Stage 10 additions.** Same rules, and `tools/validate_data.py` checks all of them. §25 shows them in use.

- Conversation lines (§18) may add `open_inspection` (an inspection ID) or `open_minigame` (a mini-game ID). When the
  conversation reaches its end, that Potter's Eye close-up or mini-game opens. A conversation closed from outside (going
  back to the title) opens nothing. Hephaestus's forge-lens topic and Athena's Crest Gate topic work this way.
- `data/ui/minigames.json` gains `crest_progress` (`{placed}`, `{total}`), `crest_done`, `crest_pick` (`{name}`),
  `crest_place` (`{item}`, `{name}`) and `crest_info`, for the Olympian Crest Lock.
- The Olympian Crest Lock mini-game's `settings` (§20): `olympians` (up to 8, clockwise from the top), each
  `{"id", "name", "domain", "symbol", "symbol_name"}`. `symbol` picks the picture drawn in code (`thunderbolt`,
  `peacock_feather`, `owl`, `winged_sandal`, `lyre`, `hammer`, `dove`, `trident`), `domain` is shown when the player
  points at the god, and `symbol_name` when they point at the symbol. `tray_order` is the order the symbols lie on the
  tray and `help_order` the Olympians Melo helps first (both lists of Olympian IDs). Its line situations are `intro`,
  `resume`, `snap`, `wrong`, `help` and `complete`.
- Chapter 4's rooms are the first in the `olympus` region; their `map_position`s are inside the City Map's Mount
  Olympus inset.

**Stage 11 additions.** Same rules, and `tools/validate_data.py` checks all of them. §26 shows them in use.

- `chapter.json` may add:
  - `finale`: `true` for the game's last chapter (Chapter 5). When its `complete_flag` is set, no Chapter Complete
    banner appears: the chapter's last conversation opens THE END itself (`open_ending`, below). The console's
    `chapter` command shows THE END in that chapter. The validator warns if a chapter after it exists.
  - `start_items`: a list of item IDs, from any chapter. When the previous chapter's banner starts this chapter
    (**On to Chapter N!**), these items stay in the satchel, or are given if missing, while every other earlier item is
    left behind as before (§13 Q48). Chapter 5 brings Athena's Olive-Leaf Seal (`item_athena_seal`) from Chapter 4.
- Conversation lines (§18) may add `open_ending: true`. When the conversation reaches its end, THE END fades in over
  the room (§20). Chapter 5's Final Curtain Call works this way.
- `data/ui/the_end.json` (new): `heading` and `return_button`.
- `data/ui/minigames.json` gains `vault_progress` (`{placed}`, `{total}`), `vault_done`, `vault_pick` (`{name}`),
  `vault_place` (`{item}`, `{name}`), `vault_niche` (`{name}`), `vault_ring`, `vault_center` (`{item}`) and
  `vault_info`, for the Three Owls Harmony Lock.
- The Three Owls Harmony Lock's `settings` (§20): `relics` (1 to 3, clockwise from the upper left), each
  `{"id", "name", "domain", "picture"}`. `picture` picks the picture drawn in code (`amphora`, `coin_stamp`,
  `astrolabe`), `domain` is the niche's gift, shown on its plaque. `tray_order` is the order the relics lie on the tray,
  `seal_item` the item whose name the seal shows (its picture is drawn in code), `ring_steps` (default 8) and
  `ring_start` (not 0) the olive-leaf ring's steps and starting step, and `help_order` the pieces Melo places first:
  relic IDs, `"ring"` and `"seal"`. Its line situations are `intro`, `resume`, `snap`, `wrong`, `ring`,
  `seal_early`, `help` and `complete`.
- Chapter 5's rooms are in the `athens` region; their `map_position`s are on the Acropolis, at the bottom of the
  City Map's Athens.

---

## 11. GDScript Standards

- **Static typing everywhere:** `var count: int`, `func f(x: float) -> void`, and typed loop variables (`for id: String in ids`).
- **Indentation and docs:** tabs for indentation (Godot default), and `##` doc comments on every public function.
- **`class_name`:** use it for reusable classes in `src/core`, `src/ui` and `src/minigames`. **Never** use it on autoload scripts, because the name clashes with the autoload name.
- **Nodes and signals:** prefer signals to polling. Use `%UniqueName` or exported `NodePath`s, and avoid long `get_node("../../..")` chains.
- **Zero red errors.** The only acceptable yellow warnings are AssetLoader's "missing" notices. For integer division use `floori(float(a) / b)` or `>> 1` to avoid warnings.
- **Constants:** bus names, action names and similar strings are defined once as constants in the owning singleton.
- **Debug-only tools:** Diagnostics and DebugConsole are unreachable in release builds (gate them with `OS.is_debug_build()`).

---

## 12. Platform, Export & Release Notes

- **Targets:** Windows x86_64 and macOS universal (Intel + Apple Silicon), sold on Steam and Epic.
- **Export presets:** not created yet (they hold signing details, so the owner makes them). **`EXPORT_GUIDE.md`** (Stage 6)
  walks through it step by step. In short:
  - Add `*.json` to *Filters to export non-resource files*, **or the game data will not ship**.
  - Exclude `*.md`. `tools/` is already excluded by its `.gdignore`.
  - Export with "Export With Debug" **unticked**, so the DebugConsole removes itself.
- **Cloud saves:** Steam Cloud and Epic cloud saves sync `saves/*.json` inside the user data directory (§3). Not
  `settings.cfg` (each computer keeps its own display and volume) and not the `.bak` backups.
- **Achievements:** `AchievementManager._sync_steam()` and `_sync_epic()` are the only store calls, stubs until §13 Q1 is
  decided. The store dashboards need one entry per `data/achievements.json` entry (`EXPORT_GUIDE.md` §5–7).
- **macOS:** code signing and notarization are required (Apple Developer account).
- **Windows:** code signing is recommended to avoid SmartScreen warnings.
- **To do before release:** a game icon (`.ico` and `.icns`) and a decision on the Godot boot splash.
- **Release checklist (it grows each stage):**
  - [ ] `AssetLoader.get_missing_assets()` is empty after a full playthrough.
  - [ ] `python3 tools/validate_data.py --release` passes (no data errors and no missing art or audio).
  - [ ] DebugConsole and Diagnostics are unreachable in the release build.
  - [ ] No red errors in a full playthrough log.
  - [x] `run/main_scene` points to TitleScreen, not the Stage 1 sandbox (Stage 6).
  - [x] The Stage 1–2 sample content (the workshop and courtyard hotspots, the clay, sponge and soft-clay items, the amphora gag and their lines) was replaced by real Chapter 1 content (Stage 7).
  - [x] The Stage 3 test conversation (`ch1_meidias_test`) was replaced in Stage 5 by the vertical slice's `ch1_meidias`.
  - [x] The placeholder Master Meidias was replaced by the script's Meidias (Stage 7). Since Stage 12 he stands
        as a painted sprite (§27).
  - [x] The Stage 4 samples (the broken amphora close-up, the purple thread, fresh break and golden apple clues, the
        Eris suspect, their stories, the Stage 4 hints and the giant amphora's magic) were replaced in Stage 7 (§22).
  - [x] Every inspection has its close-up art, so no `PixelBlockout` stand-in is ever shown (Stage 12, §27).
  - [x] The Stage 5 vertical slice was replaced in Stage 7 by the owner's final Chapter 1 script (§22).
  - [ ] The owner approves the 67 connecting lines that Stage 7 wrote where the script has none (§22, §13 Q38), or
        replaces them.
  - [x] Chapter 1's art is drawn (Stage 12, from the owner's pack, §27): the seven backgrounds (`bg_ch1_<room>.png`), the close-up
        `insp_inspect_forged_shard.png`, the flashback panels `fb_ch1_origin_memory_1.png` … `_3.png`, the puzzle picture
        `mg_ch1_vase_reconstruction.png` (the chicken decoy), the seven item icons and five clue pictures
        (`art/items/README.md`), and idle sprites and portraits for `mother`, `meidias`, `hector`, `exekias` and
        `sarpedon`.
  - [ ] Chapter 1's sounds exist: `sfx_amphora_burp`, `sfx_amphora_tones`, `sfx_incense_puff` and `sfx_goat_bleat`.
  - [ ] The owner approves the 24 connecting lines (and a few labels) that Stage 8 wrote where the Chapter 2 script
        has none (§23, §13 Q38), or replaces them.
  - [ ] Chapter 2's art is drawn: the five backgrounds (`bg_ch2_<room>.png`), the close-up
        `insp_inspect_herma_base.png` (§13 Q46), the four item icons and four clue pictures (`art/items/README.md`), and
        idle sprites for `eleni`, `kallias`, `philon` and `kleon`, plus portraits for them and for `herma`, `argos` and
        `shoppers` (the three speak in conversations). The Agora Pipe puzzle is drawn in code and needs no art.
        *Stage 12:* all in from the owner's pack (§27), except the **`shoppers` portrait**
        (`portraits/shoppers/shoppers_worried.png`), which has no source picture. The Herma's portrait is a stand-in.
  - [ ] Chapter 2's sounds exist: `sfx_silver_clink`, `sfx_dog_bark`, `sfx_water_splash` and `sfx_water_drip`.
  - [ ] The owner approves the 31 connecting lines (and a few labels) that Stage 9 wrote where the Chapter 3 script
        has none (§24, §13 Q38), or replaces them.
  - [x] Chapter 3's art is drawn (Stage 12, §27; Pegasus's frames are 97×100, §13 Q94): the six backgrounds (`bg_ch3_<room>.png`), the close-up
        `insp_inspect_sundial_base.png`, the three item icons and three clue pictures (`art/items/README.md`), idle
        sprites for `thales`, `kleobulina`, `zenon` and `eudoxus` (48×64) and `pegasus` (96×72, §13 Q60), and
        portraits for all five. The Constellation Dome is drawn in code and needs no art.
  - [ ] Chapter 3's sounds exist: `sfx_scroll_rustle`, `sfx_sphere_whirr`, `sfx_tube_squeak` and `sfx_star_chord_1` … `_3`.
  - [ ] Chapter 4 is played through in Godot and Stage 10's F5 steps (§15) pass with no red errors. (Stage 11 opened
        Chapter 4's banner and measured all its conversation lines in Godot, but did not play its rooms.)
  - [ ] The owner approves the 18 connecting lines (and a few labels) that Stage 10 wrote where the Chapter 4 script
        has none (§25, §13 Q38), or replaces them.
  - [x] Chapter 4's art is drawn (Stage 12, §27): the five backgrounds (`bg_ch4_<room>.png`), the close-up
        `insp_inspect_chaos_trinkets.png`, the four item icons and three clue pictures (`art/items/README.md`), and idle
        sprites and portraits for `hermes`, `apollo`, `hephaestus`, `aphrodite`, `athena`, `zeus`, `hera` and `eris`
        (Pegasus's art is Chapter 3's). The Olympian Crest Lock is drawn in code and needs no art.
  - [ ] Chapter 4's sounds exist: `sfx_golden_notes`, `sfx_mirror_chime`, `sfx_clockwork_whirr`, `sfx_owl_hoot` and
        `sfx_crest_chime_1` … `_8`.
  - [ ] The owner approves the 34 connecting lines (and a few labels) that Stage 11 wrote where the Chapter 5 script
        has none (§26, §13 Q77), or replaces them.
  - [ ] Chapter 5's art is drawn: the four backgrounds (`bg_ch5_<room>.png`), the close-up `insp_inspect_zenon_note.png`,
        the item icon `zenon_slate_note.png` and the clue picture `clue_vault_latch.png` (`art/items/README.md`), idle
        sprites and portraits for `escort_guard`, a portrait for `guards`, and THE END's picture `bg_the_end.png`. Every
        other Chapter 5 character uses art from Chapters 1–4. The Three Owls Harmony Lock is drawn in code and needs no art.
        *Stage 12:* all in (§27) except **`bg_the_end.png`** (THE END still paints its own sunrise). The escort guards'
        sprite and portrait and the Guards' portrait are stand-ins (Hector, recoloured).
  - [ ] Chapter 5's sound exists: `sfx_torch_whoosh`.
  - [ ] The 25 Chapter 1 conversation lines that are too long for the DialogueBox in Godot's own font are split
        (§13 Q55), so a full playthrough logs no red "too long" errors.
  - [x] Every flashback panel (`fb_*.png`) and mini-game picture (`mg_*.png`) has its art (Stage 12, §27).
  - [ ] Export with a **release** template, then check that F9 and `` ` `` do nothing (the DebugConsole removes itself when `OS.is_debug_build()` is false).
  - [ ] The title background (`art/backgrounds/bg_title.png`), the Settings gear (`ui_hud_settings.png`) and every
        achievement picture (`ui_ach_<id>.png`) are drawn, so none of the built-in stand-ins show. *Stage 12:* the title
        background and the gear are in; the **11 achievement pictures** are still missing (the laurel wreath shows).
  - [ ] The owner approves the Stage 12 stand-ins made from other art (§27, §13 Q90), or the artist draws them.
  - [ ] The things painted into a room that stay visible after they are taken (§13 Q88) get "after" paintings or
        their own prop pictures.
  - [ ] The art that disagrees with the data (§13 Q91) is redrawn, or the data and lines are changed to match.
  - [ ] Walking and flying strips for the partners (`itaios_walk_side.png`, `melo_fly_side.png`, 52×70 frames) are
        drawn, or the owner accepts their still pose with the procedural bob (§13 Q94).
  - [ ] The owner checks the Stage 13 title screen, its windows and the DialogueBox on Windows and macOS (§13 Q100).
  - [ ] The owner decides the game's name (§13 Q97).
  - [ ] The Stage 12 room layouts (480 wide, §13 Q87) are played through chapter by chapter, and the blockouts are
        redrawn to match them or retired.
  - [ ] A Readable font is chosen and its license allows bundling (`art/ui/ui_font_readable.ttf`, §13 Q32), or the owner
        accepts the computer's own sans-serif font.
  - [ ] Every achievement in `data/achievements.json` exists in the Steamworks and Epic dashboards with the same API
        names, and `_sync_steam()` / `_sync_epic()` are filled in (or the owner chooses local-only achievements, §13 Q1).
  - [ ] Saves from the previous public version still load (a save keeps `save_version` and `game_version`).
  - [ ] The game icon (`.ico`, `.icns`), version number, signing and notarization are done (`EXPORT_GUIDE.md`).

---

## 13. Open Questions (owner decision needed)

1. **Steam and Epic achievements and cloud.** The platform SDKs need a GDExtension (for example GodotSteam or EOS), which conflicts with "zero third-party plugins". Options:
   - (a) Local-only achievements.
   - (b) Allow one approved platform-SDK exception.
   - (c) Decide later. AchievementManager will be backend-agnostic either way.

   *Stage 6:* AchievementManager is built and backend-agnostic. The two store calls are stubs (`_sync_steam`,
   `_sync_epic`) with example code, so (b) means adding one extension and filling in one function per store. Cloud saves
   need no SDK: Steam Auto-Cloud and Epic's cloud saves only sync the `saves/` folder (`EXPORT_GUIDE.md`). Still to decide.
2. **Room-specific and mini-game scripts.** *Partly answered in Stage 5:* mini-game scripts live in `src/minigames/`,
   because the Stage 5 request named `src/minigames/VaseReconstructionMiniGame.gd` (§4 updated). Room-specific scripts
   are still open. Proposal: `src/rooms/chN/`, mirroring `scenes/`. (Neither the Stage 5 slice nor the full Chapter 1
   of Stage 7 needed any.)
3. **Localization.** Which languages at launch? Keeping all text in `data/` keeps this possible.
4. **Large binaries.** Use Git LFS for `art/` and `audio/`?
5. **First-launch display.** Fullscreen or windowed? *Partly answered in Stage 6:* Settings has Windowed / Borderless
   fullscreen and an Integer pixel scale switch (off = fill the screen, for 720p and the Steam Deck). The first launch is
   **windowed with integer scale on**. Should the first launch be fullscreen instead?
6. **Potter's Eye mechanic.** *Built in Stage 4 (§19):* an `INSPECT_ZOOM` hotspot opens a close-up, and E reopens the
   last one, or closes it. Keep E that way, or should it inspect whatever is under the cursor?
7. **UI and subtitle font.** Which font? *Partly answered in Stage 6:* Settings has a **Readable font** switch for
   conversations, subtitles, captions, remarks and the Detective Scroll (§21), and text speed. Still open: the main pixel
   font (Godot's default font is used now), and whether players need a text *size* option too.
8. **Prop art.** Floor props that characters walk behind (like the workshop's potter's wheel) need their own sprites, but §4 has no folder for them. Proposal: `art/props/<prop_id>.png`, drawn by a small prop node inside `YSortEntities`.
9. **Right-click.** Since Stage 2, right-click puts a held item back and closes the City Map. Should it also Look at things from where Itaios stands (no walking), or stay that way so the game is truly one-click?
10. **Cursor size.** Cursor icons are 16×16 art pixels (64 px on a 1080p screen, 128 px on 4K). Keep that size, or draw them smaller (for example 12×12)?
11. **Short remarks vs. conversations.** Stage 2 shows hotspot remarks as floating subtitles over the speaker's head (color-coded, auto-advancing, skippable). Proposal: keep that for short remarks and use the DialogueBox, with the two equal portrait frames, only for real conversations. Agree? (The merged Stage 2 + 3 build already works this way: a `TALK` hotspot with a `conversation_id` opens the DialogueBox, everything else uses subtitles.)
12. **Gag cursor verb.** A `GAG_CLICKPOINT` currently shows **Use** ("Use Giant Amphora"). Keep that, or add a playful verb such as **Poke**, with its own cursor icon?
13. **`INSPECT_ZOOM`.** *Answered in Stage 4:* with an `inspection_id` it opens Potter's Eye from `inspections.json`;
    without one it still acts like `EXAMINE`. Its cursor verb is now **Inspect** (a magnifying glass).
14. **Map travel rules.** A room joins the City Map the first time the partners walk into it (or if `unlocked_at_start` is set). Should some rooms unlock only through story flags, and should travel be blocked during certain scenes?
15. **Debug console key.** F9 (Stage 2 request) and `` ` `` (Stage 0) both open it. Keep both?
16. **Saving next?** *Answered in Stage 6:* SaveManager saves everything in `GameState.to_dict()`, the choices already
    asked, the last close-up, half-done mini-games and the profile's achievements, into three profile slots (§21).
17. **Text blips later.** Blips play on the SFX bus now. When voice acting arrives, should lines without a voice file keep their blips, and should Settings offer "voice blips on/off"?
18. **Partner frame with NPCs.** Itaios and Melo share the left frame in NPC conversations and swap as they speak. Keep this, or show both partners (three frames)?
19. **Interface chrome.** The dialogue panel, Greek-key border, portrait frames and Scroll are drawn in code (`PixelUI`). Keep them, or have the artist paint 9-slice versions in `art/ui/`?
20. **Clue pictures.** Clues have no picture folder. Since Stage 4 the Scroll shows `art/items/<clue_id>.png` (24×24,
    the item canvas), or the clue's `icon`. Keep that, or move them to `art/clues/<clue_id>.png`?
21. **One cast list?** `speakers.json` holds conversation speakers (name plate and blip voice). Subtitle-only speakers such as the owl are not in it, and subtitle colors live in code. Should every speaker live in one cast list (name, blip and subtitle color), and should NPC entries move into `data/chN/`?
22. **Close-up art folder.** Potter's Eye pictures are `art/backgrounds/insp_<inspection_id>.png` (256×192), because §4
    has no folder for them. Proposal: `art/inspections/<inspection_id>.png`.
23. **Space for Driada Sense.** *Answered in Stage 5:* Space is for dialogue only (skipping subtitles, advancing
    conversations and flashbacks). Driada Sense is Tab, gamepad LB or a right click on the Melo button.
24. **When hints reset.** The hint tier goes back to 1 whenever any flag, clue or item changes, or the current objective
    changes; tier 3 repeats until then. Should only progress on the current objective reset it?
25. **Equal partners in the HUD.** Melo has a HUD button (hints and Driada Sense). Itaios's signature skill, Potter's
    Eye, is reached by clicking things in the room. Should Itaios get a matching HUD button too (for example, to reopen
    the last close-up), so both partners have one?
26. **Flashback and mini-game art folders.** Flashback panels are `art/backgrounds/fb_<flashback_id>_<n>.png` (320×180)
    and mini-game pictures `art/backgrounds/mg_<minigame_id>.png`, because §4 has no folder for them (like Q22).
    Proposal: `art/flashbacks/` and `art/minigames/`.
27. **Replaying flashbacks.** A flashback plays once, from the olive tree (the console can replay it). Should the
    Scroll's Myth & History tab offer "Watch again" for flashbacks already seen?
28. **After the chapter banner.** "Play again" resets the whole game and "Keep exploring" stays in Chapter 1. Since
    Stage 6, "Play again" **starts over in the same profile slot**, so the finished game in that slot is replaced at the
    next auto-save (Q34). Once Chapter 2 exists, should the banner lead to Chapter 2, or offer "Back to the title"?
29. **Turning shards.** The Vase Reconstruction starts with "Turn pieces" off (every shard upright), so it stays gentle for
    ages 8–12; players can switch it on for a challenge. Keep that default?
30. **The narrator.** Flashback captions use a storyteller (speaker `narrator`: no name, italics). Who voices them: one of
    the partners looking back, or a separate narrator voice?
31. **New data files.** Stage 5 added `flashbacks.json`, `minigames.json` and `chapter.json` to `data/chN/`, and three
    files to `data/ui/` (§10). The folders are unchanged. Please confirm these names before more chapters use them.
32. **Which Readable font to ship?** Until `art/ui/ui_font_readable.ttf` exists, the Readable font is whichever clear
    sans-serif the computer has (Verdana, Segoe UI, Arial…), so it looks a little different on each machine. Proposal:
    bundle **Atkinson Hyperlegible** (SIL Open Font License, free to ship; designed for low-vision readers). OpenDyslexic
    is the other common choice. Which one?
33. **Achievements: per profile or per computer?** Stage 6 keeps achievements **inside each profile**, so siblings each
    earn their own, and a new adventure in a slot starts with none. Steam and Epic achievements belong to the store
    account, so on a shared account the store keeps every unlock from any profile. Keep it per profile?
34. **"Play again" and the slot.** See Q28: should "Play again" ask first ("This replaces {name}'s finished adventure"),
    or go back to the title so the player picks a slot?
35. **Settings during play.** Esc opens Settings during a conversation too. Behind the menu, conversation typing and
    subtitle lines wait, and nothing is skipped, but the rest of the game is not paused (a walk in progress finishes,
    music plays so the volume can be judged). Should the whole game pause while Settings is open?
36. **Auto-save only.** There is no manual "Save" button: the game saves after every room change and solved puzzle,
    when going back to the title and when the window closes. A save never happens in the middle of a conversation,
    flashback or mini-game, so quitting mid-conversation goes back to the last settled moment. Is that the right promise
    for players, or should there also be a "Saved" icon when it happens?
37. **Chapter 1's IDs.** The pack's IDs (`item_*`, `inspect_forged_shard`, `hs_*`) do not follow §5: items had no
    prefix, inspections are `<chapter>_<thing>`, and IDs must stay unique across all five chapters, which is easier with
    a chapter prefix. Stage 7 keeps them as given. Keep them, or rename them to `ch1_…` before Chapter 2 starts? (The
    pack's flags already got the `ch1_` prefix.)
38. **Lines not in the script.** The game needs short lines the script does not have: locked doors and hotspots, the
    "that doesn't work" fallbacks, wrong-clue reactions, mini-game remarks, Mother on later visits, and 12 of the 18
    hint objectives (the pack has hints for 6 steps). Stage 7 wrote 67 such lines in the script's voice. §22 lists them
    all. Please approve or rewrite them.
39. **Cutscenes.** Mother's breakfast talk (House), the arrest (Workshop) and the Pavilion arrival start by themselves
    the first time the room fades in (`arrival_conversation_id`). Hector's shout is heard when the partners visit the
    Shrine of Athena, and the workshop door stays shut until then. Is that how the owner pictured these scenes?
40. **The satchel.** The script has Itaios find his satchel under the stool. The satchel is the inventory itself, so
    picking it up gives no item: it unlocks the apron, and with it the front door. The Item Satchel bar is visible from
    the start, and the honey figs go into it before the satchel is found. Should the bar stay hidden until then?
41. **Exekias's confession.** Presenting the Backwards Kiln-Stamp to Exekias only works once Sarpedon has told the
    partners about the midnight sack. Before that, it gets a wrong-clue reaction ("Hmph! That proves nothing…"), so the
    confession follows the story, and Melo's hints point to Sarpedon first. Keep that, or let the stamp work at any time?
42. **How the rooms join.** The pack names seven rooms but not how they connect. Stage 7 joins them like this: House –
    Olive Lane – Workshop – Courtyard, and from the Courtyard to Pigment Alley and to the Dipylon Gate, which leads to
    the Pavilion. The City Map pins follow that layout (§22). Is that right?
43. **Conversation music.** No Chapter 1 conversation names a `music` track yet, so the room's music carries on (none
    is composed yet). Which conversations should get their own track?
44. **Meidias after the case.** After the arrest, Hector and Meidias leave the workshop and wait at the Dipylon Gate,
    and they stay there after the case is closed. Should Meidias go home to his workshop after the finale?
45. **Pronunciation for players.** `pronunciation_notes` and the chapter's `pronunciation_guide` are for voice actors
    and are never shown. Should players also be able to read them, for example in the Myth & History tab?
46. **The Herma close-up's picture.** The Chapter 2 pack names it `res://art/ui/inspect_herma_base.png`. Stage 8 keeps
    the §5 rule instead, `art/backgrounds/insp_inspect_herma_base.png` (256×192), like Chapter 1's close-up, so one
    rule covers every close-up. Until it is drawn, a pixel stand-in (a marble base with a fresh clay seam) shows. Keep
    the §5 name? *Stage 9* does the same for Chapter 3's sundial: the pack's `res://art/ui/inspect_sundial_base.png`
    is `art/backgrounds/insp_inspect_sundial_base.png`, with its own pixel stand-in until it is drawn. *Stage 10* does
    the same for Chapter 4's forge-lens: `res://art/ui/inspect_chaos_trinkets.png` is
    `art/backgrounds/insp_inspect_chaos_trinkets.png`, with a pixel stand-in (a lens over the Echo-Pebble and the Prism).
47. **The pipe grid's shape.** The request says "30 tiles, 5x6 grid". Stage 8 built **6 columns × 5 rows**, because a
    wide board fits the 16:9 screen and leaves room for the Bouleuterion on the left and the Herma on the right. The
    tiles are 32×32 pixels. `columns` and `rows` in `data/ch2/minigames.json` can make it 5 wide and 6 tall instead
    (the tiles then shrink to 29 pixels, and the `path` must be redrawn). Which shape did the owner mean?
48. **What carries over into Chapter 2.** **On to Chapter 2!** takes the partners to the Agora with the clues, stories,
    flags, achievements and play time of Chapter 1. The Chapter 1 satchel items are left behind (none is used again),
    so the satchel starts empty. The Detective Scroll keeps Chapter 1's clues and suspects too. Keep that, or should the
    Scroll show only the current chapter? (**On to Chapter 3!** and **On to Chapter 4!** work the same way since
    Stages 9 and 10.)
49. **The City Map per chapter.** Since Stage 8 the map shows only the current chapter's rooms, so in Chapter 2 the
    partners cannot travel back to Chapter 1's rooms. Should a finished chapter's rooms stay reachable (for example on a
    second map page)?
50. **Chapter 2 achievement.** The pack has none, so Stage 8 adds none. Should there be a `ch2_clear` ("The Voice
    Silenced"?) like `ch1_clear`? (It needs a Steam and Epic entry too, §12.) The Chapter 3 pack has none either, so
    Stage 9 adds no `ch3_clear`, and nor has the Chapter 4 pack, so Stage 10 adds no `ch4_clear`.
51. **The olive oil stays.** The pack does not say, so the Olive Oil Flask stays in the satchel after it oils the grate.
    Should it be used up?
52. **How Chapter 2's rooms join.** The Agora is the hub, with a door to each of the other four rooms. Each door opens
    at a story step, and until then says why it is shut: the Mint after the Herma close-up (Kallias's shout), the Stoa
    Poikile after Kallias tells about the drain, the Fountain House once Philon's blueprint is in the satchel, and the
    Bouleuterion once the ostrakon is found. The City Map pins follow that layout (§23). Is that the intended order?
53. **Chapter 2's cutscenes.** The partners' arrival in the Agora, Kallias in the Mint, Philon in the Stoa Poikile, the
    Fountain House arrival and Kleon in the Bouleuterion all start by themselves the first time the room fades in.
    Is that how the owner pictured them?
54. **"Play again" after Chapter 2.** It starts the whole game again in Itaios's House (Chapter 1), like Chapter 1's
    banner. Should it restart Chapter 2 instead? (See Q28 and Q34.) Chapter 3's and Chapter 4's **Play again** do the
    same.
55. **Chapter 1 lines too long for the box.** Stage 9 measured every conversation line of Chapters 1–3 in the real
    DialogueBox, in Godot's own font at the default 3× window. Every Chapter 2 and 3 line fits. **25 Chapter 1 lines**
    need 56 pixels in a 51-pixel box (one row too many), not only the two of Mother's that Stage 8 saw (it played only
    Chapter 1's opening): `ch1_arrest_0002`, `_0004`, `_0008`, `_0011`; `ch1_decoy_revealed_0001`; `ch1_exekias_0001`,
    `_0004`, `_0013`, `_0015`; `ch1_hector_0012`, `_0015`, `_0025`, `_0031`, `_0032`; `ch1_lane_shrine_0001`, `_0005`;
    `ch1_meidias_gate_0004`, `_0006`, `_0012`, `_0013`; `ch1_mother_0002`, `_0005`; `ch1_sarpedon_0012`, `_0014`,
    `_0016`. They still play (the last row is cut off), but each logs a red "too long" error, so a full playthrough is
    not yet free of red errors (§12). Stages 8 and 9 did not change Chapter 1's data. May they be split at a sentence end
    into two lines each, word for word, as Stages 7–9 did with other long lines? (Their `line_id`s would be renumbered.)
56. **Thales's and Kleobulina's four topics.** The DialogueBox fits four choices, and four topics plus "We'll be back
    soon!" make five. So two topics share a submenu each: Thales's first two ("About philosophers...") and Kleobulina's
    middle two ("About the theft..."), with "Back to the case." The topics keep the script's exact order. Keep that,
    or leave out the goodbye in those two menus?
57. **How Chapter 3's rooms join and open.** The Sundial Courtyard is the hub. The Scroll Library and the Muses' Garden
    open after the sundial close-up; the hill path to Zenon's Study once the prism is found; the stairs from the study up
    to the Observatory Dome once Zenon names Eudoxus; and the Dome's terrace door to the Starlight Overlook once the sky
    is aligned. Each says why until then. Kleobulina's library is not needed to finish (Melo's hints suggest it before
    the garden). The City Map pins follow that layout (§24). Is that the intended order?
58. **Which Chapter 3 items are used up.** The Gear Key is used up at the star table, and the Golden Scroll when the
    sky is aligned (it goes back to Kleobulina). Nothing uses the Bronze Mirror, so it stays in the satchel. Should it be
    used for something, or left behind?
59. **Eudoxus after the alignment.** He runs off to tell Kleobulina ("I'll run tell Kleobulina…"), so he leaves the
    Dome and is not seen again. Should he appear beside Kleobulina in the library afterwards, with a thank-you line?
60. **Pegasus's size.** A winged horse does not fit the 48×64 character canvas, so his in-world frames are **96×72**
    (the `frame_size` of his `Npc` node). His portrait is the usual 64×64. Is that size right for the artist?
61. **The summoning.** Pegasus and the Cloud-Bridge simply appear when Itaios says "By Zeus... he's real!" (that line
    sets `ch3_pegasus_summoned`). Melo's charm glowing in the beam, the bridge unfurling and Pegasus descending are kept
    as the line's stage direction but not animated. Should a later stage animate them (for example as a flashback-style
    storybook panel, or a short scripted animation in the room)?
62. **Pegasus's whinny.** The script gives Pegasus one "line" that is a stage direction ("(gives a gentle, proud
    whinny…)"). It is shown in italics with his name plate and portrait, like the Herma's lines in Chapter 2. Should it
    be a sound (`sfx_pegasus_whinny`) instead, with no portrait?
63. **The name on Chapter 3's banner.** Chapter 4 is not built, so the banner says "Their next adventure: Chapter 4,
    Mount Olympus!" (`next_title` in `data/ch3/chapter.json`) with two buttons. Once Chapter 4's `chapter.json` names a
    `first_room`, **On to Chapter 4!** appears by itself with Chapter 4's real title. Is "Mount Olympus" the right name?
    *Answered in Stage 10:* Chapter 4 exists now, so Chapter 3's banner says "Their next case: Chapter 4, The Court of
    Mount Olympus!" with **On to Chapter 4!**. The `next_title` in `data/ch3/chapter.json` is no longer shown.
    Chapter 4's own banner names Chapter 5 the same way: "Their next adventure: Chapter 5, The Acropolis!".
64. **The sky puzzle's layout.** The Great Bear is on the inner ring, Lyra and Pegasus face each other on the middle
    ring, and Orion is on the outer ring; a ring stops at 12 places, and they start 5, 8 and 3 places from home. **Ask
    Melo for Help** locks one ring per press, the outer ring first. A left click turns a ring clockwise, a right click
    or R turns it back. Is that what the owner meant by "3 rings, 4 constellations"? (`data/ch3/minigames.json` can
    move any of it.)
65. **Editor warnings in Stage 6 scripts.** With every GDScript warning shown, the editor marks six lines that this
    stage did not write: `SaveManager.gd` 499 and 528, `GameUI.gd` 218 and 226 (212 and 220 before Stage 11), and `TitleScreen.gd` 527 and 642 (a
    ternary with two types, a local named `name`, a parameter named `text`, and a static function called through the
    autoload). They do nothing
    in play and are not red errors. May a later stage tidy them?
66. **Chapter 4's hint wording.** The pack's tier-3 hints say "select Topic 4" (Hermes's pass) and "talk to
    Hephaestus (Topic 1)". They are kept word for word, but the menus show no numbers, and Hermes's pass is the third
    choice of his first menu, because his five topics share two menus (Q67). Should those two hints name the choice
    instead (for example "ask 'May we have a Visitor's Pass?'")?
67. **Hermes's and Apollo's topics.** Hermes's five topics plus the goodbye would make six choices, so his three
    topics about himself (the winged sandals, the lyre, why the Olympians seem so human) share a submenu, "About Hermes
    & the Olympians...", with "Back to the case.", as in Chapters 2 and 3 (Q56). Apollo's Topic 3 (the chaos magic and
    Eris) is not a menu choice: it begins with Melo's "Catch, Lord Apollo!", so it plays by itself when Melo brings the
    Golden Tuning Key back, and it gives the Laurel Harmony Seal. His Topic 4 (the Trojan War) appears after that, and
    his Topic 2 (the lyre) goes once the key is back. Is that how the owner pictured it?
68. **A topic that opens a close-up or a puzzle.** Hephaestus's forge-lens topic opens Potter's Eye, and Athena's
    Crest Gate topic opens the Crest Lock, as soon as the conversation closes (`open_inspection`, `open_minigame`). The
    rest of the forge scene (Itaios spotting the apple, Aphrodite, Hephaestus's "There's your hard proof") is the
    close-up's own lines, and Athena's seal comes in a short follow-up once the lock is solved. A player who leaves
    either one can reopen it from the forge-lens or the Crest Lock in the room. Is that right?
69. **The Crest Lock's rules.** The request names eight Olympians (with Poseidon; the Twelve include Demeter, Ares,
    Artemis and Dionysus too). Pointing at a god shows what they look after, which is the clue for their symbol. A wrong
    match is gentle: the socket shakes, Melo or Itaios says "not quite", and the symbol goes back to the tray, with no
    penalty. Symbols can be dragged, or clicked and then placed. **Ask Melo for Help** places one symbol per press.
    Keep it that way? (`data/ch4/minigames.json` can change the gods, their order and Melo's order.)
70. **The Echo-Pebble and the Prism.** They were clues in Chapters 2 and 3, not satchel items, and every earlier
    chapter's satchel items stay behind (Q48). So Hephaestus looks at them without any item being used, and the
    close-up shows both under his lens. Should they become satchel items that travel with the partners?
71. **The Forge Proof-Plate and the keepsakes.** Hephaestus says "Take this etched Forge Proof-Plate", but the pack's
    items have none, so no item is given: the clue Eris's Golden Apple Crest is the proof. The Golden Tuning Key goes back
    to Apollo; the Winged Pass, the Laurel Harmony Seal and Athena's Olive-Leaf Seal stay in the satchel as keepsakes,
    and the doors check flags, not items. Should there be a Proof-Plate item, and should any of them be used up?
72. **How Chapter 4's rooms join.** A straight path up the mountain: the Cloud Gates → Apollo's Terrace (with the
    Winged Pass) → the Sky-Forge (with the Laurel Seal) → Athena's Sanctuary (once the Golden Apple Crest is found) → the
    Banquet Balcony (through the Crest Gate, once the lock is solved). Each door says why until then, and every room
    leads back the way it came. The Cloud Gates have no way back to Athens. The City Map pins are in the Mount Olympus
    inset (§25). Is that the intended order?
73. **Eris after the case.** When Zeus and Hera ground her (`ch4_eris_banished`), Eris's figure leaves the balcony and
    is not seen again in Chapter 4. Zeus and Hera stay, with an after-the-case line. Should she appear in Chapter 5?
74. **Apollo's cloud-pillar.** The tuning key glints on the pillar from the start, but Send Melo works only once Apollo
    has told the partners about his lyre; until then Melo says to ask him first. Keep that order?
75. **One suspect for two gods.** The pack has one Suspects entry for Hephaestus & Aphrodite, so the Scroll shows
    Hephaestus's portrait for both. Should Aphrodite get her own entry (and portrait in the Scroll)?
76. **What comes along into Chapter 5.** **On to Chapter 5!** keeps Athena's Olive-Leaf Seal in the satchel
    (`start_items` in `data/ch5/chapter.json`); every other earlier item stays behind, as before (Q48). If the seal is
    missing anyway (an old save, or the console), Hector's opening gives it back on Melo's line "Show Hector and his
    squad what Lady Athena gave us!", so nobody is stuck at the gate. Keep that safety net?
77. **Chapter 5's lines not in the script.** The game needs 34 short lines the script does not have: locked hotspots,
    Hector after the seal, Zenon's two wrong-clue reactions, Melo's three "what should we show him?" answers, the
    close-up's intro, the mini-game's remarks, three of the seven hint objectives, and the vault's gift. §26 lists them
    all. Please approve or rewrite them (as Q38 for the earlier chapters).
78. **Zenon's suspect ID.** The pack's suspect `zenon` would clash with Chapter 3's suspect of the same ID (IDs are unique
    across chapters, §10), so Chapter 5's entry is `zenon_mastermind`, with Zenon's portrait. The Suspects tab then lists
    Zenon twice: the Head Astronomer of Chapter 3 and "Zenon (Mastermind)". Should the Chapter 3 entry be replaced by the
    new one instead, once he is unmasked?
79. **Which Chapter 5 items are used up.** Athena's Seal is shown to Hector and kept, then **used up by the Harmony
    Lock**, because it goes into the lock's centre. Zenon's Chalk Note can be picked up after the close-up (`PICKUP`,
    "The Archons will want to see this!") but is used for nothing. Should the seal stay as a keepsake, and should the
    chalk note be used (for example, handed to the escort guard), or left out?
80. **How Chapter 5's rooms join.** A straight climb: the Propylaea → the Erechtheion (up the stairs, once Hector has seen
    the seal) → the Parthenon Vault (down the hidden stairs, once Melo flips the owl-latch) → the Parthenon Sunrise (up the
    vault's other stairs, once Zenon is led away). The way back from the vault to the Erechtheion closes after the arrest,
    and the sunrise has stairs back down into the vault. The Propylaea stairs say why they are shut; the hidden stairs
    and the stairs up to the sunrise stay hidden until they open (the hollow slab says it needs a latch). The City Map pins sit on
    the Acropolis hill at the bottom of the map's Athens (§26). Is that the intended order?
81. **Zenon's three bluffs.** The cross-examination goes in the script's order: each bluff only accepts its own clues
    (the Tall Cloaked Buyer or the Mint chalk, then the Three Owls Margin Sketch, then Eris's Golden Apple Crest), and any
    other clue gets a gentle wrong-clue reaction. Leaving ("We need a moment to think.") and coming back starts at the
    bluff the partners reached. Two of those clues (the Mint chalk and the margin sketch) were optional in Chapters 2
    and 3, and earlier chapters cannot be revisited (Q49), so **"Melo, what should we show him?" also adds the clue she names** to the Scroll if it is
    missing. Is that the right way to make sure nobody is stuck, or should the player have to find them earlier?
82. **The Harmony Lock's rules.** Three niches around the lock (Craft at the upper left, Civic Trust at the upper right,
    Knowledge at the bottom), an olive-leaf ring of 8 steps that starts 3 steps out, and the seal in the middle. The
    seal goes in **last**: until the relics and the ring are done, Melo says "Not yet!". A wrong niche is gentle (a shake,
    a remark, the relic goes back). **Ask Melo for Help** does one piece per press, in the order amphora, coin stamp,
    astrolabe, ring, seal, so five presses always finish it. The vault trembles by one pixel and a little dust falls
    while it is unsolved, more slowly as pieces go in. Keep it that way? (`data/ch5/minigames.json` can change the
    order, the ring and Melo's order.)
83. **The guards and Pegasus.** Every Acropolis Guard uses one sprite and portrait, `escort_guard`. At the Propylaea two
    guards stand by Hector and two at the stairs; when Hector sends the escort, the two by him leave with the partners and
    stand watch in the Erechtheion and the vault. Hector's whole squad speaks once, as the speaker `guards`. Pegasus
    stands at the gate when the room fades in and leaves after Itaios's "Efcharisto, Pegasus!" (no animation yet, as in
    Q61). Is that how the owner pictured it?
84. **The reunions.** Each friend at the sunrise is a short conversation in the DialogueBox (with portraits), not a
    subtitle, and says the same thing on every click. Eleni and Sarpedon share one, so do Thales, Kleobulina and Eudoxus,
    and so do Philon and Argos. The script gives Eudoxus and Argos no words of their own, so clicking them plays their
    group's lines. Kleon's line is split at its stage direction ("klepsydra drips dry"), which is kept as the second
    line's `direction`. Should Eudoxus and Argos get their own lines?
85. **The Final Curtain Call and after.** The Sunlit Acropolis Overlook can be clicked at any time in the sunrise room;
    talking to every friend first is not required. THE END has only **Return to Title** (no credits), which saves first.
    The finished profile stays in the sunrise room, so **Continue** goes back to the festival, where the reunions and the
    Curtain Call (and THE END) can be played again. Should the Curtain Call wait until every friend has been greeted,
    and should a finished profile show something special in the Profiles panel?
86. **Chapter 5 and ending achievements.** The pack names none, so Stage 11 adds no `ch5_clear` and no "finished the
    game" achievement. Should there be one, or both (each needs a Steam and Epic entry too, §12)? See also Q50.

87. **The rooms are now 480 wide.** Every room painting in the owner's pack is 480×270, so Stage 12 re-laid all 27
    rooms to match their painting: the floor, the hotspots, the walk and entry markers and the NPCs now sit where the
    painting shows them. Seven rooms that used to scroll (the Workshop, the Agora, the Sundial Courtyard, the Cloud
    Gates, the Propylaea, the Erechtheion and the Sunrise) are now one screen wide, and the sunrise crowd stands in two
    rows. The blockouts (shown only while a painting is missing) were not redrawn, so they no longer line up with the
    hotspots. Should those seven rooms get wider paintings later, and should the blockouts be redrawn to match, or
    retired once the art is final?
88. **Painted things that stay after they are taken.** Some things the partners take or open are part of the room
    painting: the apron on the rafter, the fresh clay on the wheel, the bronze-lion scroll-weight on the Stoa's ledge,
    the mirror on the garden arch, the Crest Lock on Athena's gate, the vault's lock and Zenon's slate note. Code cannot
    take them out of the painting, so they stay visible after they are taken (their hotspot is gone, so a click does
    nothing). Stage 12 covered the satchel and Apollo's tuning key with patches made from the painting itself, and
    added the decoy on the workbench, the open grate and the hidden stairs as painted props (§27). For the others,
    should the artist paint "after" versions of those rooms, or paint each item separately (§13 Q8)?
89. **Where painted props live.** They are `art/backgrounds/prop_<room_id>_<thing>.png`, because §4 has no props
    folder (like Q8, Q22 and Q26). Proposal: `art/props/`.
90. **Stand-ins made from other art.** The pack has no picture of some things, so Stage 12 made them from pictures it
    does have (§27 lists every one): Itaios's and Melo's sprites (cut from the store capsule painting, the only
    full-length view of them), the escort guards and the Guards' portrait (Hector, recoloured red), the Herma's portrait
    (cut from the Agora painting), and several clue pictures (cut from rooms, close-ups and portraits; the Tall Cloaked
    Buyer is Zenon's silhouette). Keep them, or should the artist draw these?
91. **Art that disagrees with the data.**
    - The Crest Lock's Aphrodite medallion shows a rose and a mirror; her symbol in the data and on the tray is a dove.
    - The forged-shard close-up has no round red test print, but its intro line says "Our real stamp impression on
      the left".
    - The painted Sky Dome's constellations are not where the data puts them, so the painting only fades in once the
      rings are aligned (the rings themselves are still drawn in code).
    Redraw the art, or change the data and lines to match?
92. **The UI frame kit.** The pack's parchment panel, satchel bar and scroll are in `art/ui/`
    (`ui_panel_parchment.png`, `ui_satchel_bar.png`, `ui_scroll_parchment.png`) but not used: the interface chrome is
    drawn in code (Q19), and they are not cut for 9-slicing. Only the four HUD buttons are used. Should a later stage
    draw the DialogueBox, the satchel and the Scroll from them?
93. **Exits with no painted door.** Where a room painting shows no door for a way out, its door hotspot is a strip
    along the room's edge (the cursor still says "Go to …"). Should those rooms get a painted doorway or path?
94. **One still pose per character.** The pack has one standing pose per character and no sheets with several frames,
    so nothing could be sliced into animations: every character breathes, nods while talking and bobs while walking in
    code (§27). NPCs are drawn at their own sizes: adults 72–86 pixels tall (a head taller than the partners' 64),
    Eudoxus 64, Argos 43×34 and Pegasus 97×100 (§13 Q60). *Stage 13* made everyone bigger: adults 85–101, the partners
    70, Eudoxus 72, Argos 51×40 and Pegasus 115×118 (§28). Only Itaios and Melo have all six expressions; every other
    speaker shows the neutral face for every expression. Should the artist draw walk and fly strips (at least for the
    partners), two-frame talking portraits and more NPC expressions? Are the NPC sizes right?
95. **Store art in the game.** The pack's `steam_capsule_art.png` is kept as `art/ui/store_capsule.png` (480×270; it is
    the source of the partners' sprites). The game never shows it, but anything in `art/` ships in the export, and 480×270
    is not one of the Steam or Epic capsule sizes. Should store art live outside the project (for example a `store/`
    folder with a `.gdignore`), drawn at the stores' sizes?
96. **Files a newer Godot adds.** Opening the project in Godot 4.7.2 adds a `.gd.uid` file beside each of the 52 scripts
    and new default keys (`compress/uastc_level`, `process/channel_remap/…`) to every `.import` file; Godot 4.4 and later
    do this. It changes nothing else, and the game runs the same. Godot 4.3, the minimum version (§3), does not use
    them. Commit them (and raise the minimum version to 4.4 or later), or leave them out of commits while 4.3 is the
    minimum?
97. **"Blame the Gods!"** Stage 13 changed only the title screen's heading (`title` in `data/ui/title_screen.json`).
    The window title and the project name (`application/config/name`, "Itaios & Melo"), the save folder
    (`ItaiosAndMelo`), the store pages, `EXPORT_GUIDE.md` and this file keep the old name. Is "Blame the Gods!" the game's
    new name everywhere (for example "Blame the Gods! An Itaios & Melo Mystery")? The save folder should stay as it is,
    or existing saves would be lost.
98. **How big the characters are.** The request asked for "roughly 1.5×–1.7×" and also for adults at 30–35% of the
    room's height with the partners at 75–80% of an adult. Stage 13 followed the percentages: adults are 85–101 pixels
    (31–37% of 270, median 92) and Itaios is 70 (76% of the median adult; Melo 67, and she hovers 13 above the floor).
    With the depth scale also raised (0.86–1.14, so mid-floor is 1.0 instead of about 0.92), adults look about 1.3× and
    the partners about 1.2× as big on screen as in Stage 12. A literal 1.5× would put adults at 37–43% of the room and
    make the crowd scenes (the Propylaea, the Panathenaea) overlap heavily. Bigger still?
99. **Pixel-safe animation.** The owner chose pixel-safe motion over real rotation and squash (Stage 13): the lean is
    the upper body shifting 1 pixel, the squash and stretch repeat or leave out one row at the waist, and Melo's wings
    are a slice of her art that moves 0–2 pixels. Nothing is rotated or resampled, so §2 and §3 are unchanged. Keep it,
    or allow a real-rotation exception for the walk lean?
100. **The bugs Stage 13 could not see.** The owner saw portraits overlapping their frames and dialogs cut off in Godot
    4.7.2. On Linux, in Godot 4.3 and 4.7.2, at every window size tried, neither showed. The layouts were rebuilt anyway
    (anchors, CenterContainers, the portrait inside its frame with `clip_contents`), so they cannot drift. Please check
    them again on Windows and macOS.
101. **Windows taller than 180.** The request suggested at most about 320×180 for a window on the title screen. The name
    box is 236×74, but Profiles (320×236) and Settings (316×262) need their height for three slots and for every setting.
    Both fit inside 480×270 with a margin and are centred. Should they scroll instead, to stay under 180?
102. **The hidden satchel.** The closed bar is now fully off screen (no strip peeks in at the bottom). Pointing at the
    bottom edge below it still slides it open, and I, or an item arriving, opens it too. Should there be a small visible
    tab so new players find it?
103. **Arrival spots moved.** With bigger characters, some arrivals put Melo or Itaios behind an NPC, so Stage 13 moved
    them (§28 lists them): the Agora from the Bouleuterion, the Stoa Poikile, the Sky-Forge, the Erechtheion from the
    vault, the Propylaea (Pegasus stands a little further back), the Parthenon Vault (the escort guards stand behind the
    partners) and the Panathenaea. Are those places right?

---

## 14. Stage Discipline (LOCKED)

At the end of **every** stage:
1. Tick the stage in §15 and list what was delivered.
2. Write **exact manual test steps a non-coder can follow** (open Godot, press F5, see or hear X).
3. Update §0 Current Status, and §13 if new questions came up.
4. Never start the next stage's work early.

---

## 15. Completed Stages

> **Since Stage 6, F5 opens the title screen** instead of the workshop. To follow the Stage 1–5 steps below, press F5,
> click **New Adventure**, pick an empty slot if asked, type any name and click **Start!**: the workshop opens and the
> steps work as written. Where they say "every F5 is a new game", the game now remembers your progress: use a new slot,
> or the console's `reset`, for a fresh start. The Settings menu now uses Esc in a room (Stage 6 step 6).
>
> **Since Stage 7, the sample content is gone.** Chapter 1 starts in Itaios's House, and its rooms, items, clues and
> conversations come from the owner's script (§22). The Stage 1–5 manual tests below describe the old sample rooms
> (`ch1_pottery_workshop` and `ch1_kerameikos_courtyard`) and stay as a record of what was tested then. Every feature
> they test is still in the game, and the Stage 7 steps test them again with the new chapter. Stage 6's title screen,
> Settings and profile steps still work as written. Where they mention Meidias in the workshop, the Broken Amphora or
> the Painted Shards, follow the Stage 7 steps instead.
>
> **Since Stage 8,** Chapter 1's banner (Stage 7, step 27) says "Their next case: Chapter 2, The Voice of the Herma!"
> and has a third button, **On to Chapter 2!**. In the workshop, the Chicken Decoy Amphora appears only once the vase is
> mended (a Stage 7 bug, fixed in Stage 8).
>
> **Since Stage 9,** Chapter 2's banner (Stage 8, step 25) says "Their next case: Chapter 3, The Backwards Sundial &
> The Sky Dome!" and has a third button, **On to Chapter 3!**.
>
> **Since Stage 10,** Chapter 3's banner (Stage 9, step 25) says "Their next case: Chapter 4, The Court of Mount
> Olympus!" and has a third button, **On to Chapter 4!**.
>
> **Since Stage 11,** Chapter 4's banner (Stage 10, step 24) says "Their next case: Chapter 5, The Acropolis & The
> Great Panathenaea!" and has a third button, **On to Chapter 5!**.
>
> **Since Stage 12,** every room shows its painting instead of its blockout, and the people are painted figures
> instead of checkerboards (§27). The rooms are 480 wide now, so the seven that scrolled no longer do, and things
> stand where the painting shows them rather than where the Stage 7–11 steps describe (§13 Q87). The steps still work:
> hover with the mouse, or press **Tab**, to find each thing. Some painted items stay in the picture after they are
> taken (§13 Q88). To see the blockouts again, move the `art` folder out of the project.
>
> **Since Stage 13,** the title says **Blame the Gods!** instead of "Itaios & Melo", every character is bigger, and in a
> few rooms the partners arrive a little to one side of where they did (§28). The steps still work as written.

- [x] **Stage 0: Foundation** (project setup only, no gameplay)
  - **Delivered:**
    - `CLAUDE.md`, `project.godot` (display, rendering, input map, audio link, user dir) and `default_bus_layout.tres`.
    - `src/core/AssetLoader.gd`, plus `src/core/Diagnostics.gd` and `scenes/core/Diagnostics.tscn` (a self-test, not gameplay).
    - The full folder tree with README placeholders, `tools/.gdignore`, `.gitignore` and `.gitattributes`.
  - **How it was verified:**
    - The files were checked against the Godot 4.3 API by reading them, not by running them.
    - The placeholder renderer was checked with a Python port.
    - The project has **not yet been opened in the Godot editor**, so the owner's first F5 below is its first live run.
    - *Update from Stage 1:* the official Godot 4.3 build has since imported and run this scene with no red errors.

  > Since Stage 1, **F5 opens the workshop sandbox** (since Stage 6, the title screen). To run this self-test, open
  > `scenes/core/Diagnostics.tscn` (FileSystem panel, double-click) and press **F6** (*Run Current Scene*) wherever the
  > steps below say F5. Since Stage 6, F11 also remembers the window mode for the next start.

  **Manual test (about 5 minutes):**

  *Setup (first time only)*
  1. Install **Godot 4.3** (or a newer 4.x), *Standard* version, not .NET: https://godotengine.org/download/archive/4.3-stable/
  2. Open Godot and click **Import** in the Project Manager. Select this folder's `project.godot`, then click **Import & Edit**. If Godot asks to convert the project to a newer version, accept.
  3. Wait for the import progress bar to finish.

  *In the editor*

  4. Look at the **Output** panel at the bottom. There should be **no red error lines**.
  5. Click the **Audio** tab at the bottom. You should see four buses: **Master, Music, SFX, Voice**.
  6. Open **Project → Project Settings** and switch on **Advanced Settings** (top right). Then check:
     - **Display → Window:** Viewport Width = 480, Viewport Height = 270, Stretch Mode = canvas_items, Aspect = keep, Scale Mode = integer.
     - **Rendering → Textures → Canvas Textures:** Default Texture Filter = Nearest.
  7. In the same window, open the **Input Map** tab. You should see these actions:
     - `interact`, `examine`, `advance_dialogue`, `pause_menu`
     - `toggle_satchel`, `toggle_scroll`, `toggle_map`, `potters_eye`, `show_hotspots`, `hint`
     - `toggle_fullscreen`, `toggle_debug_console`, `cursor_left`, `cursor_right`, `cursor_up`, `cursor_down`

  *Run it (press F5)*

  8. A window opens showing the **Stage 0 Diagnostics** screen:
     - A colorful checkerboard background labeled **MISSING BG_DIAGNOSTICS**.
     - On the left, two same-size figures side by side labeled **ITAIOS_IDLE** and **MELO_IDLE**. The Melo one gently bobs up and down.
     - On the right, three small item squares.
     - At the bottom, **two identical portrait frames** (ITAIOS_NEUTRAL on the left, MELO_NEUTRAL on the right) with a dialogue panel between them.
  9. The text at the top left shows:
     - `Filter Nearest`
     - `Buses: Master OK, Music OK, SFX OK, Voice OK`
     - `Input actions 16/16`
  10. **Sharpness:** look closely at the tiny letters on the placeholders. They should be crisp square blocks, not blurry.
  11. **Integer scaling:** drag the window corner to resize it. The picture should jump between fixed sizes with dark bars around it, and never look stretched or blurry. "Pixel scale" should update. High-DPI or Retina screens may show bigger numbers, which is fine.
  12. Press **F11** for fullscreen. On a 1080p monitor this shows `Pixel scale x4` (1440p shows x5, 4K shows x8). Press **F11** or **Alt+Enter** to go back.
  13. Press **1**, **2** and **3**. You should hear three different soft sounds, and "Last sound" should show `Music bus`, `SFX bus` and `Voice bus`.
  14. Test the input actions. "Last action" should change for each:

      | Press | "Last action" shows |
      |---|---|
      | Left-click | `interact` |
      | Right-click | `examine` |
      | I | `toggle_satchel` |
      | J | `toggle_scroll` |
      | M | `toggle_map` |
      | E | `potters_eye` |
      | H | `hint` |
      | Tab | `show_hotspots` |
      | Space | `advance_dialogue` |

      A connected gamepad works too.
  15. Press **Esc**. The window closes. The Output panel shows yellow `AssetLoader: missing …` warnings (expected, one per missing file) and **no red errors**.

  *Optional crash-proof check*

  16. Copy any PNG into `art/backgrounds/` and rename it `bg_diagnostics.png`. Click back into Godot, then press F5. Your image replaces the checkerboard.
  17. Delete the file and press F5 again. The placeholder comes back, and nothing crashes.

- [x] **Stage 1: Core walking sandbox and equal-partner movement** (no story content)
  - **Owner decisions made during this stage:**
    - Characters may depth-scale by non-integer amounts (§3 exception).
    - New `data/ui/` folder (§4) and new CanvasLayer 110 for the cursor (§3).
    - Minimal test hotspots so every cursor verb can be tried with F5.
  - **Delivered:**
    - `scenes/core/BaseRoom.tscn` + `src/core/BaseRoom.gd`: Background, WalkableArea, DepthBounds (TopY, BottomY), YSortEntities, ForegroundProps, Hotspots, Camera2D and SmartCursor (§16).
    - `scenes/core/Itaios.tscn` + `src/core/Itaios.gd`: CharacterBody2D + NavigationAgent2D, `walk_to(target_pos, callback)`, idle/walk states, facing flip, depth scaling.
    - `scenes/core/Melo.tscn` + `src/core/Melo.gd`: spring-follow beside Itaios, whole-pixel hover bob, facing flip, depth scaling, `fly_to(target_pos, callback)` that ignores the floor.
    - `src/core/CharacterSprite.gd`: the one renderer both partners share (same canvas, shadow and scale).
    - `scenes/ui/SmartCursor.tscn` + `src/ui/SmartCursor.gd`, with labels in `data/ui/cursor.json`.
    - `src/core/Hotspot.gd` and `src/core/DataLoader.gd` (both minimal).
    - `scenes/rooms/ch1/ch1_pottery_workshop.tscn`: a 640-wide scrolling blockout in terracotta, sandstone and Aegean blue, with a kiln, potter's wheel, amphora shelf, dolphin fresco, workbench, owl, street door and foreground props. It is the new main scene.
    - `project.godot`: main scene, plus 2D physics layer names (1 `characters`, 2 `hotspots`).
  - **How it was verified:**
    - It ran live in the **official Godot 4.3 build** (Linux, GL Compatibility on a virtual display).
    - A scripted test moved the mouse, clicked and took screenshots. All 27 checks passed:
      - All seven cursor verbs, depth scale 0.797 at the back and 1.047 at the front, whole-pixel heights.
      - Pathing around the potter's wheel, y-sorting behind it, camera scroll and clamp.
      - Walk-then-interact callbacks, click-to-cancel, and Melo's shelf flight and return.
    - No red errors and no GDScript warnings (checked with every default warning raised to an error). The only yellow lines are AssetLoader's missing-file notices.
    - Edge cases:
      - Each scene runs on its own (F6).
      - A missing or broken `cursor.json` logs one red error and does not crash.
      - Real PNGs dropped in replace the placeholders: the background hides the blockout, a 4-frame walk strip animates, and a cursor icon replaces its glyph.
    - **Not yet tried:** a real mouse on Windows or macOS, high-refresh screens, Retina, and gamepads.

  **Manual test: 3 steps, about 5 minutes. Open the project in Godot 4.3+ and press F5.**

  > Since Stage 2, the cursor also names each object and the street door leads to the courtyard (Stage 2 steps).
  > Since Stage 3, Master Meidias also stands by the kiln (Stage 3 steps). The six objects still work as below.
  > Since Stage 4, a broken amphora stands on the floor to the right, and the first time Melo visits the shelf she
  > finds a purple thread (Stage 4 steps). After that, the shelf gives the spider lines below.

  1. **The workshop opens.**
     - A warm room: terracotta tiled floor, sandstone walls, a blue sea window, a dolphin fresco, a glowing kiln, an amphora shelf, an owl on a perch and a door to a sunny street.
     - Itaios and Melo stand side by side as **same-size checkerboard figures** labeled `ITAIOS_IDLE` and `MELO_IDLE` (their art is not drawn yet). Melo floats a little higher and gently bobs.
     - The mouse is a small **crosshair labeled "Walk"** over the floor, and a plain arrow over the walls.
     - The Output panel shows yellow `AssetLoader: missing …` lines only, **no red**.
  2. **Click around the floor.**
     - Itaios walks to each click (his label changes to `ITAIOS_WALK_SIDE` and he bobs a step) and flips to face the way he walks.
     - He gets **smaller near the back wall and bigger near the front**.
     - He walks **around** the potter's wheel, and is hidden **behind** the wheel or the big amphora in the bottom-left corner when he passes behind them.
     - Melo glides after him, trails a little behind, and settles beside him.
     - Walk to the far right: the view **scrolls** and stops at the room's edge.
  3. **Hover and click the objects.**
     - The cursor changes over each object:

       | Object | Cursor shows |
       |---|---|
       | Fresco | **Look** |
       | Clay lump on the bench | **Pick Up** |
       | Owl | **Talk** |
       | Potter's wheel | **Use** |
       | Street door | **Go To** |
       | Amphora shelf | **Send Melo** |

     - Click the owl. Itaios walks to it, both partners turn to face it, you hear a soft **tick**, and Output prints `[ch1_pottery_workshop] Itaios reached 'ch1_workshop_owl' (talk)`.
     - Click the shelf. **Melo flies up** to it while Itaios watches, then the tick plays. Click the floor and she flies back to him.
     - **Cancel test:** click the door, then click the floor before Itaios gets there. He turns to the new spot, and there is **no tick and no Output line** for the door. (Go To does not change rooms yet; that needs SceneRouter.)

- [x] **Stage 2: Point-and-click interaction loop, inventory and debug tools** (sample content only)
  - **Delivered:**
    - `src/autoload/GameState.gd`: chapter, room, inventory, clues, suspects, myths, flags, unlocked rooms and playtime, with signals (§17).
    - `src/autoload/SceneRouter.gd`: fade-to-black room changes onto `EntryMarker`s. It also owns the persistent `GameUI`.
    - `src/core/Hotspot.gd` rewritten: 8 interaction types, walk marker, required item and flag, door target, hide flag, `has_mythic_magic`, and a whole-pixel gag wobble.
    - `src/core/GameData.gd`: one read-only index over `data/chN/items.json`, `combinations.json`, `rooms.json` and `data/ui/hud.json`.
    - `src/core/EntryMarker.gd`, and an `EntryMarkers` node in `BaseRoom.tscn`.
    - UI, all in `scenes/ui/GameUI.tscn`:
      - `HUD` (map button);
      - `Subtitles` (spoken lines over heads, voice through AssetLoader);
      - `ItemSatchel` (bottom bar, select, combine, deselect);
      - `CityMap` (parchment map, one-click travel);
      - `DebugConsole` (F9);
      - `SmartCursor`, now showing names ("Pick up Lump of Clay") and the held item.
    - `PixelGlyph.gd`: built-in pixel icons used while UI art is missing.
    - New room `ch1_kerameikos_courtyard`, joined to the workshop by its street door.
    - Sample data: `data/ch1/items.json` (3 items), `combinations.json` (1 combination plus fallback lines), `rooms.json` (2 rooms, 12 hotspots and their lines), `data/ui/hud.json`.
    - `project.godot`: the two autoloads, and F9 for the console.
  - **Choices made in this stage** (please confirm or change):
    - The UI is persistent (owned by SceneRouter), so the cursor and held item never flicker between rooms. The SmartCursor moved out of `BaseRoom.tscn`.
    - **Equal partners:** the two sample pickups are split. Itaios picks up the clay, and Melo flies up to fetch the sponge (`MELO_REACH`).
    - Hotspot remarks appear as floating, color-coded subtitles (Itaios warm orange, Melo leaf green). See §13 Q11.
    - Walking into a room adds it to the City Map. Map travel uses the room's `Default` entry.
    - Hotspot behaviour lives on the node in the scene; its name, lines and sound live in `rooms.json`. No player text is in code.
  - **How it was verified:**
    - It ran live in the **official Godot 4.3 build** (Linux, GL Compatibility on a virtual display).
    - A scripted click-through moved the mouse, clicked, pressed keys and took screenshots. **All 74 checks passed**:
      - cursor labels for every hotspot type, and with a held item;
      - pick up; Melo's fetch; wrong-item and fallback lines; deselect by right-click and by clicking empty floor;
      - door fade with the entry marker; map travel; the whole-pixel gag wobble; combining; the wheel's success and `done` lines;
      - the console's add, flag, clue, room-jump and reset commands; the first subtitle sitting just above Itaios's head.
    - No red errors and no GDScript warnings (every default warning raised to an error). Both rooms also open in the editor with no errors. Diagnostics still runs.
    - Bugs it caught and fixed:
      - clicking the potter's wheel empty-handed marked it "done";
      - the first wrapped subtitle of a session was measured far too tall and jumped to the top of the screen.
    - **Not yet tried:** a real mouse on Windows or macOS, a release export (the console should vanish), and gamepads.

  **Manual test: about 10 minutes. Open the project in Godot 4.3+ and press F5.**

  1. **The workshop opens** as in Stage 1, plus a small **map icon** at the top left and a thin terracotta strip (the closed satchel) at the bottom middle. Output shows yellow `AssetLoader: missing …` lines only.
     (Since Stage 4 a Scroll icon sits beside the map icon, and a Melo button is at the top right.)
  2. **Hover the objects.** The cursor now names them:

     | Object | Cursor shows |
     |---|---|
     | Fresco | **Look at Dolphin Fresco** |
     | Clay lump on the bench | **Pick up Lump of Clay** |
     | Owl | **Talk to Little Owl** |
     | Potter's wheel | **Use Potter's Wheel** |
     | Amphora shelf | **Send Melo to Amphora Shelf** |
     | Street door | **Go to Kerameikos Courtyard** |

  3. **Talk.** Click the owl.
     - Itaios walks over. Three lines appear one after another above the speakers' heads (Itaios orange, Melo green, the owl white).
     - Click, or press Space, to skip a line. Click the owl again for a different exchange.
  4. **Pick up.** Click the clay lump.
     - It vanishes, a soft blip plays, the satchel slides up showing a `CLAY_LUMP` square, and Itaios comments.
     - Hover the square: a box shows the item's name and description.
  5. **Use items.**
     - Click the clay in the satchel. It sticks to the cursor. Hover the wheel: **Use Lump of Clay on Potter's Wheel**.
     - Click the wheel. Itaios says *"That won't spin into anything useful."*, and the clay goes back into the satchel.
     - Take the clay again and click the owl: a funny "that doesn't go there" line.
     - Take it again and **right-click**: it is put back. Take it again and click empty floor: it is put back, and Itaios does not walk.
  6. **Door.** Click the street door.
     - The screen fades to black and back into the **Kerameikos Courtyard**: sky, the Acropolis, a lion fountain, a drying rack, an olive tree and a giant amphora.
     - The partners appear beside the workshop door on the left.
  7. **Melo's fetch.** Hover the sponge on the high ledge: **Send Melo to Sponge on the Ledge**. Click it. Melo flies up, the sponge drops into the satchel, she comments and flies back.
  8. **The gag.** Click the giant amphora.
     - Itaios taps it, it **hops and wobbles**, a placeholder "boing" plays, and a silly exchange follows.
     - Click again for the next joke.
  9. **Combine.** Open the satchel: hover the bottom strip, or press **I**. Click the clay, then click the sponge. They become `SOFT_CLAY`, and the partners comment.
  10. **City Map.**
      - Click the map icon (or press **M**). A parchment map of Athens appears, with a Mount Olympus inset and two pins. The gold pin is where you are.
      - Hover the workshop pin: **Travel to Pottery Workshop**. Click it: the screen fades and you are back in the workshop.
      - The map's X, Esc or right-click closes it without travelling.
  11. **Finish the sample puzzle.**
      - Take the soft clay and click the potter's wheel. Itaios throws a pot, and the clay is used up.
      - Click the wheel again: Melo says the pot is drying.
  12. **Debug console.** Press **F9**. A dark panel opens with Rooms, Items, Clues, Flags and State tabs.
      - **Rooms:** click `ch1_kerameikos_courtyard` to fade there.
      - **Items:** add `clay_lump` and `soft_clay`, then close with F9. Combine them in the satchel: a witty "those don't go together" line plays.
      - **Flags:** click `ch1_took_damp_sponge` to switch it off. The sponge reappears on the ledge.
      - **State → Reset state:** the satchel empties, the room reloads, and the clay and sponge are back.
      - Type `help` in the command line to list the commands.
  13. Close the game. The Output panel shows **no red errors**, only yellow `AssetLoader: missing …` lines.

- [x] **Stage 3: Text-first dialogue engine, portraits and "Present Clue"**
  - Built side by side with Stage 2 (both started from Stage 1), then merged into it. The merge is described below.
  - **Owner decisions made during this stage:**
    - The listening portrait frame may dim, the same way for every character (§6 amended).
    - Build only what dialogue needs: a minimal Detective Scroll (Clues tab only). The Item Satchel and HUD hide during
      conversations through a group.
    - No voice-file playback in conversations yet. Lines keep their `line_id` so voice acting can be added later.
  - **Delivered:**
    - Autoloads `AudioManager` and `DialogueManager`, registered after `GameState` and before `SceneRouter`.
    - `AudioManager`: Music/SFX/Voice bus constants, smooth music crossfades (real tracks loop), a pooled SFX player, soft
      procedural text blips in three voices (`itaios`, `melo`, `npc`), and built-in chimes for "Aha!", "new clue" and
      "not quite" while their sound files are missing. It also plays the interaction tick and `GameUI.play_sound()`.
    - `DialogueManager`: strict JSON loading and checking (§18), branching choices with `required_flag` and
      `hide_if_flag`, `set_flag` / `add_clue` / `add_myth_entry`, faded "already asked" choices, and Present Clue with
      the "Aha!" chime or a gentle, rotating wrong-clue reaction (no penalty). It hides the `hide_during_dialogue` group
      while talking.
    - `scenes/ui/DialogueBox.tscn` + `src/ui/DialogueBox.gd` (CanvasLayer 20): a parchment panel with a Greek-key border
      across the bottom quarter, two identical `PortraitFrame`s with name plates, typewriter text with punctuation pauses,
      a bouncing "next" arrow, choices, the Clue button, and "new clue" / "Aha!" notes.
    - `scenes/ui/DetectiveScroll.tscn` + `src/ui/DetectiveScroll.gd` (CanvasLayer 30, part of the persistent `GameUI`):
      a Clues tab to browse (J) or to present a clue from.
    - `src/core/TextFormat.gd` (the `[greek]` tag), `src/core/Npc.gd`, `src/ui/PortraitFrame.gd` and `src/ui/PixelUI.gd`
      (all interface chrome is drawn in code, pixel-exact).
    - Data: `data/ui/dialogue.json`, `detective_scroll.json` and `speakers.json`; `data/ch1/clues.json` (two test clues),
      `data/ch1/myths.json` (the Panathenaea), `data/ch1/dialogue/ch1_meidias_test.json`, and Meidias's hotspot entry in
      `data/ch1/rooms.json`.
    - In `ch1_pottery_workshop`: the placeholder NPC **Master Meidias** by the kiln, with a `TALK` hotspot that starts the
      test conversation.
  - **Merged with Stage 2:**
    - Stage 2's `GameState` is kept. Conversations use its `set_flag`, `check_condition`, `add_clue` and `unlock_myth`,
      so a choice's `required_flag` also accepts `!flag`, the same rule as hotspots.
    - Stage 3's separate content lookup (`ContentDB`) was folded into `GameData`, which now also loads clues, myths and
      speakers and finds conversation files. `clues.json` and `myths.json` use the same list shape as `items.json` (§10).
    - `Hotspot` keeps Stage 2's interaction types. A `TALK` hotspot with a `conversation_id` starts the conversation
      instead of playing subtitles. Using a satchel item on Meidias still plays a subtitle line.
    - The Detective Scroll moved from `BaseRoom.tscn` into the persistent `GameUI`, next to the City Map. `GameUI` opens it
      with J, keeps only one of the two open at a time, and hides the satchel while either is open.
    - When a conversation starts, the HUD and satchel hide, subtitles and the City Map close, and a held item is put back.
      M, I and J do nothing until it ends.
  - **How it was verified:**
    - It ran live in the **official Godot 4.3 build** (Linux, GL Compatibility on a virtual display), with every default
      GDScript warning raised to an error. There were no red errors. The only yellow lines are AssetLoader's
      missing-file notices.
    - Before the merge, a scripted run of the conversation passed 66 checks, and a run with bad data and real files
      passed 23 checks.
    - After the merge, a scripted run sent real mouse and keyboard events. **All 87 checks passed**, including:
      - Talk cursor ("Talk to Master Meidias"), walking to Meidias, Meidias turning to Itaios, identical frame sizes,
        speaker bright and listener dimmed.
      - Gradual typing with blips, click to finish, click to advance, Alt+Enter ignored, Melo taking the left frame.
      - The myth and clue notes, `required_flag` / `hide_if_flag`, faded visited choices, and "first Space only highlights".
      - Two different wrong-clue reactions with no penalty, J and Esc, the right clue jumping to the contradiction, goodbye.
      - HUD and satchel hidden while talking and shown again afterwards; M, I and J ignored while talking; music stopped.
      - Browsing with J, clicking outside to close, the satchel hidden while the Scroll is open, and J closing the map.
      - Stage 2 still working: picking up the clay, the satchel, using an item on Meidias (a subtitle, no conversation),
        the owl's subtitles, the door to the courtyard, and J opening the same Scroll there.
    - After the merge, a run with bad data and real files. **All 26 checks passed**:
      - Missing file, broken JSON, and a conversation full of schema mistakes: each mistake was logged once, in red,
        with the file and line, and nothing crashed. Overlong lines are reported. Default sides work.
      - A `clues.json` with a non-text name, an entry without an ID and a duplicate ID: one red error each, with safe
        fallbacks.
      - A real 2-frame portrait animates and is mirrored on the right. A real music file loops and crossfades. Bus volumes round-trip.
    - All 15 scenes also run on their own (F6) with no red errors, Stage 2's included: Diagnostics, BaseRoom, Itaios,
      Melo, GameUI, SmartCursor, HUD, Subtitles, ItemSatchel, CityMap, DebugConsole, DialogueBox, DetectiveScroll, the
      workshop and the courtyard.
    - **Not yet tried:**
      - Listening by ear. The test machine has no sound card, so blips and chimes were checked by code, not heard.
      - Windows or macOS, gamepads, and Retina screens.

  **Manual test: about 10 minutes. Open the project in Godot 4.3+ and press F5.**

  > Since Stage 5, Meidias's conversation is the Chapter 1 story (`ch1_meidias`), which replaced the test conversation
  > `ch1_meidias_test`. Steps 1–3, 8, 9, 11 and 12 still work, though his words have changed. The choices in steps 4–7
  > are different now, and in step 10 he says "Back again, young detectives?" instead of starting from the top.
  > Stage 5's steps 2 and 13 test the same features (choices, faded choices, Present Clue, "Hmm..." and "Aha!").
  > In optional step 15, use `data/ch1/dialogue/ch1_meidias.json`.

  1. **Meet Master Meidias.**
     - A third checkerboard figure labeled `MEIDIAS_IDLE` stands in front of the kiln, on the left.
     - Hover over him: the cursor says **Talk to Master Meidias**.
  2. **Start the conversation.** Click him.
     - Itaios walks over, Meidias turns to face him, and you hear the tick and a gentle two-note sound. The two notes are
       the stand-in for his music, which is not composed yet.
     - The dialogue box appears across the bottom: warm parchment with a terracotta Greek-key border.
       The map icon and the satchel strip disappear while you talk.
     - Two **identical frames** with name plates: **Itaios** on the left and **Master Meidias** on the right. They show
       checkerboards such as `MEIDIAS_WORRIED`, because the portrait art is not drawn yet.
     - The text types out letter by letter with soft blips. Meidias's blips are low, Itaios's are in the middle, and
       Melo's are higher and airy.
     - The speaker's frame is bright and bobs while talking. The other frame is a little dimmer.
     - The mouse is a plain arrow, clicking does not walk Itaios, and M and I do nothing.
  3. **Click through the lines.**
     - Left-click anywhere, or press Space or Enter, while a line is typing: the whole line appears at once.
     - Click again for the next line. A small gold arrow bounces when a line has finished.
     - In Itaios's line, **Panathenaea** is in blue italics, followed by *(Athena's great festival)* in soft brown.
       A note pops up: "New myth discovered: The Panathenaea", with a little sparkle sound.
     - When Melo speaks, she takes the left frame (its name plate changes to **Melo**).
     - Alt+Enter never skips a line.
  4. **Choices.** Three choices appear, plus a gold **Clue** button above the box on the right.
     - Hovering highlights a choice. With the keyboard, the first Space only highlights; arrows move; Space picks.
     - Pick **"Where did you last see the amphora?"**. Melo spots a clue: "New clue in the Scroll: Ring in the Dust".
       Back at the choices, that choice is now faded.
     - Pick **"Look at the shard by the kiln"**. Itaios says the stamp is backwards, and a second clue arrives.
       Back at the choices, the shard choice is gone and **"Ask about his kiln-stamp"** has appeared.
  5. **Present the wrong clue.**
     - Click **Clue** (or press J). The Detective Scroll unrolls: "Which clue will you show?"
     - Click **Ring in the Dust**: its description appears. Click **Present**.
     - A soft **"Hmm..."** pops up with a gentle sound, and Meidias makes a joke. Then you are back at the same choices,
       with nothing lost.
     - Try it again: you get a different joke.
  6. **Back out.** Press J, then Esc (or click **Back**). The Scroll closes and the same choices are there.
  7. **Present the right clue.** Click **Clue**, pick **Backwards Kiln-Stamp**, and click **Present**.
     - A big gold **"Aha!"** pops up with a rising chime.
     - Itaios and Melo explain the clue together, and Meidias realizes his stamp was copied.
     - Then you are back at the choices.
  8. **Say goodbye.** Pick **"We'll be back soon!"**. After two lines the box closes, the map icon and satchel strip
     come back, and you can walk again.
  9. **Read your clues.** Press **J** away from any conversation.
     - The Scroll lists both clues, with a **Close** button. The satchel strip hides while it is open.
     - J, Esc, Close, or a click outside the Scroll closes it. While it is open, clicks never move Itaios.
     - Press **M** to open the City Map, then **J**: the map closes and the Scroll opens instead.
  10. **Talk again.** Click Meidias. The conversation starts from the top, and the shard choice stays hidden because the
      game remembers what you found until you quit. Saving comes later.
  11. **Stage 2 still works around him.**
      - Pick up the clay lump, take it from the satchel and click Meidias: he says a line over his head (a subtitle), and
        no conversation opens.
      - Walk through the street door to the courtyard and press **J**: the same Scroll, with both clues, opens there too.
  12. **Output panel:** only yellow `AssetLoader: missing …` lines, and **no red**.

  *Optional checks*

  13. **Music crossfade:** put any `.ogg` file at `audio/music/mus_ch1_meidias.ogg`. It fades in when you talk to
      Meidias and fades out when you say goodbye.
  14. **Talking portrait:** make a 128×64 PNG named `art/portraits/melo/melo_happy.png`, with a closed mouth on the left
      half and an open mouth on the right half. Melo's happy lines flip between the two halves.
  15. **Crash-proof data:**
      - In `data/ch1/dialogue/ch1_meidias_test.json`, change one `"expression"` to `"expresion"` and press F5.
        Talking to Meidias logs a red error naming the file, the line and the bad key, and the conversation still plays.
      - Undo the change.
      - Rename the file and press F5. Clicking Meidias logs one red error, nothing opens, and the game keeps running.
      - Rename it back.

- [x] **Stage 4: Signature detective and Melo mechanics** (sample content only)
  - Built on the merged Stage 2 + 3 code. Stage 3 is still waiting in its own pull request, and this branch includes it.
  - **Delivered:**
    - **Detective Scroll, rebuilt** (`DetectiveScroll.tscn` / `.gd`, layer 30) with three parchment tabs (§19):
      - **Clues:** a 24×24 picture, the name and a one-line summary, with the full text on the right. **Examine Again**
        reopens the Potter's Eye close-up a clue came from. **Present** mode from the DialogueBox works as before, with
        the other tabs locked.
      - **Suspects:** portrait, role, alibi and "Our notes". New notes appear by themselves as flags are set.
      - **Myth & History:** entries marked *Myth* or *History*. Unread ones have a gold dot, and a red badge with the
        unread count sits on the tab and on the HUD's Scroll button.
    - **HUD:** a Scroll button (J) beside the map button; a Melo button at the top right with three hint pips under it;
      and a small note at the top for clues and myths found outside conversations.
    - **Potter's Eye** (`PottersEyeOverlay.tscn` / `.gd`, layer 30), driven by `data/ch1/inspections.json`:
      - a 256×192 close-up on the left, a "Clues to find" checklist on the right and a remark strip at the bottom;
      - a glowing golden magnifying-glass cursor;
      - clicking a hidden detail sparkles, ticks it off, plays Itaios's and Melo's reaction, and records its clue, myth and flag.
    - **Melo's toolkit:**
      - **Hints** (`HintSystem.gd`, `data/ch1/hints.json`): H or a left click on Melo. It finds the current objective
        from the flags and gives tier 1 (a nudge), tier 2 (a myth clue), then tier 3 (the next step), which repeats.
        Any progress resets it to tier 1.
      - **Send Melo:** a `MELO_REACH` hotspot now makes Melo flutter in a burst of sparkles. As well as an item, it can
        give a clue (`gives_clue_id`) or start a conversation.
      - **Driada Sense** (`DriadaSense.gd`): Space, Tab or a right click on Melo (Stage 5 took Space away, §13 Q23).
        A golden olive-leaf ring grows out of Melo and outlines every hotspot for 3.5 s. A `has_mythic_magic` hotspot glows purple and gold, with a shimmering
        chime and Melo's "real magic" bark, and sets its `magic_sensed_flag`.
    - `SparkleBurst.gd` (shared sparkles), `PixelBlockout.gd` (a pixel-grid stand-in picture until close-up art exists)
      and five new built-in chimes in AudioManager.
    - GameState: read myths, found details, unread counts and `check_all_conditions`, all saved by `to_dict()` /
      `from_dict()`. GameData: suspects, inspections, hints, clue summaries and icons, and myth kinds.
    - SmartCursor: the **Inspect** verb, a golden glass. DebugConsole: the `myth`, `unmyth`, `suspect`, `inspect`,
      `uninspect`, `hint` and `sense` commands, and more in the State tab.
    - **Test content** in Chapter 1 (§19 lists the wiring):
      - Workshop: a **broken amphora** on the floor (an `INSPECT_ZOOM` close-up with two details, a fresh break and a
        golden apple mark). The **Amphora Shelf** (`MELO_REACH`) now gives the Purple Thread clue. Talking to Meidias
        sets `ch1_met_meidias`.
      - Courtyard: the **giant amphora** has `has_mythic_magic` (Eris's real magic). The workshop has none, so the two
        rooms can be compared.
      - Three new clues, two suspects (Meidias and Eris), two new Myth & History entries and four hint objectives.
  - **Choices made in this stage** (please confirm or change; see §13 Q6, Q20 and Q22–Q25):
    - Close-up art goes in `art/backgrounds/insp_<id>.png`, and clue pictures in `art/items/<clue_id>.png`.
    - E reopens the last close-up. Space starts Driada Sense when no subtitle is showing (changed in Stage 5: Space is
      for dialogue only).
    - Hints reset to tier 1 on any flag, clue or item change, and tier 3 repeats.
    - Hints are said as subtitles, mostly by Melo with Itaios joining in. Both partners react in Potter's Eye.
  - **How it was verified:**
    - It ran live in the **official Godot 4.3 build** (Linux, GL Compatibility on a virtual display), with every default
      GDScript warning raised to an error. There were no red errors. The only yellow lines are AssetLoader's
      missing-file notices.
    - A scripted run sent real mouse and keyboard events. **All 103 checks passed**, including:
      - the HUD buttons, badge and pips, and the Inspect cursor and its glow;
      - Potter's Eye: both details found, the checklist, sparkles, clues, myths and flags, the "complete" lines,
        reopening with E, and closing with Esc, E and right-click;
      - the three Scroll tabs: pictures and summaries, Examine Again, notes appearing as flags change, and unread dots
        and badges clearing;
      - hint tiers 1 → 2 → 3 → 3, resetting after talking to Meidias, and moving on to the next objective;
      - Send Melo's sparkles and the Purple Thread clue; Driada Sense in the workshop (outlines, no magic) and in the
        courtyard (magic, chime, bark and flag);
      - Present mode with the other tabs locked, a `to_dict()` / `from_dict()` round trip, and the new console commands;
      - Stage 1–3 still working: walking, picking up, combining, the door, the City Map, the Meidias conversation and
        Present Clue.
    - It caught and fixed one bug: Melo's magic bark could start during a room fade and point at the room being
      unloaded (a red error).
    - All 16 scenes also run on their own (F6) with no red errors, and the project opens in the editor with none.
    - **Not yet tried:** listening by ear (the test machine has no sound card), Windows or macOS, gamepads and Retina screens.

  **Manual test: about 10 minutes. Open the project in Godot 4.3+ and press F5.**

  > Since Stage 5:
  > - The broken amphora is **pale cream** (it turns out to be a decoy), and its fresh break is the **bright white**
  >   jagged edge near the bottom.
  > - Space no longer starts Driada Sense, so steps 7, 8 and 11 now say **Tab** (they said Space in Stage 4).
  > - In the courtyard, sensing the magic also makes the top of the giant amphora sparkle (Stage 5, step 9).
  > - Once the vase is mended (Stage 5, step 11), the mended decoy stands where the broken amphora was.

  1. **New buttons.**
     - Top left: the map icon and, beside it, a small **scroll** icon. Top right: a little **Melo** face with three dark
       dots under it.
     - Hover them: "City Map (M)", "Detective Scroll (J)" and "Melo: click for a hint, right-click to sense magic".
  2. **Ask Melo for hints.** Press **H** (or left-click the Melo button) four times, letting each hint finish.
     - 1st: a playful nudge about somebody by the kiln. 2nd: a myth clue about Odysseus. 3rd: the clear step, "click on
       Master Meidias". 4th: the clear step again.
     - Each hint plays a soft "ting-ting", and one more dot under Melo turns gold (up to three).
  3. **Make progress.** Click **Master Meidias**, click through his lines, and pick **"We'll be back soon!"**.
     - The dots under Melo go dark again. Press **H**: a new nudge, now about somewhere high that "only wings can reach".
  4. **Send Melo.** Click the **Amphora Shelf** (the cursor says "Send Melo to Amphora Shelf").
     - Melo flies up, hops in a burst of gold sparkles and finds a **purple thread**. A note at the top says
       "New clue in the Scroll: Purple Thread".
     - Click the shelf again: the old spider joke.
  5. **Potter's Eye.** Walk right to the **broken amphora** on the floor (an orange pot with a jagged bottom). The cursor
     becomes a small magnifying glass: **Inspect Broken Amphora**.
     - Click it. Itaios walks over and a close-up opens: the amphora, large, on the left; "Clues to find" with two
       "Something odd..." boxes on the right; and the partners' remarks along the bottom.
     - Over the picture, the cursor is a **glowing golden magnifying glass**.
     - Click the **bright orange jagged break** near the bottom: sparkles, a gold tick, "Fresh break" in the checklist,
       "Found 1 of 2", and the partners say it broke this morning.
     - Find the **tiny golden apple** under the right-hand handle. Both boxes are ticked, "All found!" shows, and the
       partners wrap up.
     - Close it with **Esc**, **E**, a right-click or **Close**. Press **E** in the room: the same close-up opens,
       still ticked. Close it again.
  6. **Detective Scroll.** The scroll icon now has a red **3** (three new stories). Press **J** or click the icon.
     - **Clues:** every clue has a small picture, its name and a one-line summary. Pick **Fresh Break**: an **Examine
       Again** button appears. Click it: the Scroll closes and the close-up opens. Close it and press J again.
     - **Suspects:** **Master Meidias** and **Eris**. Meidias has a portrait frame under the list, and "Who", "Alibi"
       and "Our notes" on the right, including the purple-thread note from step 4.
     - **Myth & History:** this tab has the red badge too. Unread entries have a gold dot, and each is marked **Myth**
       or **History**. Click each one: the dots and both badges disappear.
  7. **Driada Sense, no magic.** In the workshop, press **Tab** (or right-click the Melo button).
     - A ring of golden leaves grows out of Melo, and every clickable thing gets a twinkling gold dashed outline for
       about 3.5 seconds. No purple: the trouble in the workshop is a mortal's trick.
  8. **Driada Sense, real magic.** Go through the street door to the courtyard and press **Tab** again.
     - The **giant amphora** glows **purple and gold** with a shimmering chime, and Melo says
       *"Ooh! My wings are tingling! That's real magic!"*
     - Press **J**, open **Suspects** and pick **Eris**: a new note about the real magic is there.
  9. **Conversations still work.** Go back to the workshop, talk to Meidias and click **Clue** at the choices.
     - The Scroll opens on Clues, and the other two tabs are faded and cannot be clicked. **Back** or Esc returns to
       the choices.
  10. **Output panel:** only yellow `AssetLoader: missing …` lines, and **no red**.

  *Optional checks*

  11. **Console:** press **F9** and type `uninspect ch1_broken_amphora`, then `inspect ch1_broken_amphora`. The close-up
      opens with nothing found yet. `hint` and `sense` do the same as H and Tab.
  12. **Real close-up art:** make a 256×192 PNG named `art/backgrounds/insp_ch1_broken_amphora.png` and press F5.
      It replaces the pixel stand-in, and the two hidden spots stay in the same places.

- [x] **Stage 5: Mini-games, story flashbacks, data validation and a playable Chapter 1 vertical slice**
  - Built on Stage 4 (which includes Stage 3). Both are still waiting in their own pull requests, and this branch
    includes them.
  - **Owner decisions in the request:**
    - Driada Sense is Tab, gamepad LB or a right click on the Melo button. **Space is for dialogue only** (§9, §13 Q23).
      Stage 4 still let Space start it when no subtitle was showing; that is fixed.
    - Mini-game scripts live in `src/minigames/` (§4, §13 Q2).
    - Chapter 1 story content may now be written (first draft, to be checked against the final script, §12).
  - **Delivered:**
    - **Storybook flashbacks** (`FlashbackOverlay.tscn` / `.gd`, layer 30): a book page with a 320×180 panel, three
      page dots, typing captions and a Skip button. Panels come from `data/chN/flashbacks.json` and
      `art/backgrounds/fb_<id>_<n>.png` through AssetLoader (§20).
    - **Mini-games:** `MiniGame.gd` (the base class), `MiniGameManager.gd` (layer 30, a modal overlay that pauses the room
      and emits `completed(minigame_id)`), and the data file `data/chN/minigames.json` (§20).
    - **The Vase Reconstruction** (`scenes/minigames/VaseReconstructionMiniGame.tscn` +
      `src/minigames/VaseReconstructionMiniGame.gd`): 7 jagged shards of a pale-clay decoy amphora to drag onto a faint
      outline, with a gentle magnet, a forgiving snap and a clay clink, an optional "Turn pieces" mode, and
      **Ask Melo for Help**, which floats one shard into its spot.
    - **Chapter Complete** (`ChapterComplete.tscn` / `.gd`, layer 40): a parchment banner with the chapter's number and
      title, both partners in identical frames, clues and stories found, time played, **Keep exploring** and **Play again**.
    - `RemarkStrip.gd`: the partners' remark strip for mini-games and flashbacks, with the `narrator` speaker (§20).
    - **`tools/validate_data.py`** (Python 3 standard library only, §20): checks every JSON file in `data/`.
      **Result: 22 files, 0 errors, 0 warnings.**
    - **Chapter 1, "The Case of the Decoy Amphora", plays from start to finish** (§20 has the whole chain):
      meet Meidias → borrow his kiln-stamp → the olive tree's flashback → red clay → combine a test print → the stamped
      shard in Potter's Eye → Driada Sense → Send Melo to the top of the giant amphora → the Vase Reconstruction → the
      partners' discovery → present the evidence to Meidias → the Chapter Complete banner.
      - New: 4 items, 2 clues, 2 Myth & History entries, a second close-up (`ch1_forged_shard`, with its own
        `PixelBlockout`), 8 more hint objectives, 6 new hotspots, and the conversations `ch1_meidias` (replaces
        `ch1_meidias_test`) and `ch1_vase_mended`.
    - Engine pieces the story needed:
      - `Hotspot`: `flashback_id` and `minigame_id` (§17).
      - Conversations: `conditional_starts`, `add_item` / `remove_item`, and lists of conditions in choices (§18).
      - Combinations may set a flag (§10).
      - `GameData`: flashbacks, mini-games and chapter info.
      - `AudioManager`: six more built-in chimes (§8).
      - `DebugConsole`: `flashback <id>`, `minigame <id|solve>` and `chapter`.
  - **Choices made in this stage** (please confirm or change; see §13 Q26–Q31):
    - Flashback panels are `art/backgrounds/fb_<id>_<n>.png` and mini-game pictures `art/backgrounds/mg_<id>.png`.
    - The flashback is told by a storyteller (speaker `narrator`) with the partners' own lines in between. It plays once,
      after the olive tree's lead-in lines, and unlocks the clay tub.
    - The mini-game's rewards (the golden apple clue, the Mended Decoy and two stories) come from a short follow-up
      conversation (`ch1_vase_mended`) in which Itaios and Melo work it out together, so both partners share the deduction.
    - Gentle settings for ages 8–12: "Turn pieces" starts off, the snap tolerance is 16 px and the magnet pulls from
      30 px. Leaving keeps the pieces where they are for the rest of the session.
    - Talking to Meidias now sets `ch1_met_meidias` from his first line (the conversation), not from the hotspot.
    - The broken amphora is pale clay, because the story's twist is that it is a decoy.
    - Each chapter has a `chapter.json`. The banner shows once per game, when its `complete_flag` is set and nothing else is
      open. "Play again" resets the game (nothing is saved yet).
    - Meidias's evidence menu has a "Melo, what should we show him?" choice that says what is still missing, so the
      ending can always be reached, in any order.
  - **How it was verified:**
    - It ran live in the **official Godot 4.3 build** (Linux, GL Compatibility on a virtual display), with every default
      GDScript warning raised to an error. There were no red errors. The only yellow lines are AssetLoader's
      missing-file notices.
    - A scripted playthrough sent real mouse and keyboard events. **All 98 checks passed**, including:
      - Space never starting Driada Sense, and Tab and a right click on the Melo button doing so;
      - the whole Chapter 1 chain above, in order, with every item, clue, myth and flag checked;
      - the flashback: three panels, advancing with clicks and Space, the page turn, the narrator's style, the myth note,
        and the olive tree's "done" lines afterwards;
      - the locked clay tub and stamped shard, and both unlocking at the right moment;
      - the mini-game: dragging, a forgiving snap, a drop too far away, Leave and come back with the pieces kept,
        Ask Melo for Help, Turn pieces with right click and R, solving, the shards leaving the satchel, Continue, and the
        follow-up conversation;
      - Meidias: each opening (first visit, again, evidence, after the case), a wrong clue, both proofs, the finale and
        the stamp going back;
      - the banner ("Clues found: 7 of 7", "Stories found: 5 of 5"), Keep exploring, the "all done" hint, the new
        console commands, and Play again resetting everything.
    - With real pictures in place (`fb_*.png`, `mg_*.png`), **all 4 checks passed**: they replace the placeholders, and
      the vase is cut from the real picture.
    - With data files missing or broken, each mistake logged one red error and nothing crashed.
    - All 20 scenes also run on their own (F6) with no red errors. Run alone, the mini-game scene starts itself.
    - `python3 tools/validate_data.py`: 0 errors and 0 warnings. Planted mistakes (a duplicate `line_id`, an unknown clue,
      a missing node, a broken file) were each reported once, with the file.
    - **Not yet tried:** listening by ear (the test machine has no sound card), Windows or macOS, gamepads, Retina
      screens, and a release export.

  **Manual test: about 20 minutes. Open the project in Godot 4.3+ and press F5.** Every F5 is a new game.

  1. **Space is only for talking.**
     - In the workshop, press **Space**: nothing happens.
     - Press **Tab**: the ring of golden leaves grows out of Melo (Driada Sense). Wait for it to fade, then right-click
       the **Melo** button (top right): the same.
  2. **Meet Master Meidias.** Click him (by the kiln) and click through his lines.
     - He says his prize amphora is broken. Melo asks about a shard by the kiln with his stamp on it.
     - Pick **"Where did the amphora stand?"**: the clue **Ring in the Dust**.
     - Pick **"May we borrow your kiln-stamp?"**: **Master's Kiln-Stamp** goes into the satchel with a blip, and Meidias
       says his clay tub is under the old olive tree. That choice disappears.
     - Pick **"We'll be back soon!"**.
  3. **Stage 4's clues** (needed for a perfect score at the end):
     - Click the **Amphora Shelf**: Melo finds the **Purple Thread**.
     - Click the **Broken Amphora** (now a **pale cream** pot on the floor, right): find the bright white break and the
       golden apple, then close the close-up.
  4. **A locked close-up.** Click the small pale **Stamped Shard** on the floor near the kiln (the cursor says
     **Inspect Stamped Shard**). No close-up opens: the partners say they need a print from the real stamp first.
  5. **The clay tub is locked too.** Go through the street door to the courtyard. Click the **Clay Tub** under the olive
     tree: Melo says the tree feels familiar and asks Itaios to look at it first.
  6. **The flashback.** Click the **Olive Tree**.
     - Melo and Itaios say two lines, then a harp run plays and a storybook opens over the dimmed courtyard:
       **"A memory: How We Met"** at the top, **Skip** at the top right, a checkerboard panel labelled
       `FB_CH1_ORIGIN_MEMORY_1` (its picture is not drawn yet), three dots under it, and a caption box below.
     - The storyteller's captions are **brown italics with no name**. Itaios's and Melo's lines show their names in their
       colours.
     - Click, or press **Space** or **Enter**, to finish a caption and go on. After each panel's last caption the page
       turns with a soft swish, and the next dot lights up.
     - After panel 3 the book closes and a note says **"New story in the Scroll: Dryads and Their Trees"**.
     - Click the olive tree again: no flashback, just a joke about Melo's cousin. (Esc or Skip would also have closed the
       book, and it would still count as watched.)
  7. **Red clay.** Click the **Clay Tub**: **Red Clay** goes into the satchel.
  8. **Make a test print.** Press **I** to open the satchel. Click **Master's Kiln-Stamp**, then click **Red Clay**:
     they make a **Test Print**. The stamp stays in the satchel; the red clay is used up.
  9. **Real magic.** Still in the courtyard, press **Tab**.
     - The giant amphora glows purple and gold, and Melo says her wings are tingling.
     - Now the **top of the giant amphora** sparkles. Hover it: **Send Melo to Top of the Giant Amphora**. Click it.
     - Melo flies up in a burst of sparkles and finds **Painted Shards** in a purple bundle. She also feels "something
       big and heavy" at the bottom, too heavy to lift.
  10. **Compare the stamps.** Go back to the workshop and click the **Stamped Shard** again: Potter's Eye opens on it.
      - Bottom left is the round red **test print**, which reads the right way round.
      - Click the **stamp in the middle of the shard**: its letters are backwards. Clue: **Backwards Kiln-Stamp**.
      - Click the **white broken edge** at the lower right: clue **Pale Clay**. Close the close-up.
  11. **The Vase Reconstruction.** Open the satchel, click **Painted Shards**, then click the **Broken Amphora**
      (the cursor says **Use Painted Shards on Broken Amphora**).
      - A puzzle screen opens: **"Mend the Broken Amphora"**, "Drag the shards onto the outline!", a faint dotted outline
        of an amphora on the left, 7 pale shards on the right, "Pieces: 0 of 7", a remark strip, and three buttons.
      - Drag a shard near its place on the outline and let go: it is pulled in, clicks with a clay clink and sparkles.
        Drop one far away: it simply stays there.
      - Press **Esc** (or **Leave**): you are back in the workshop. Use the Painted Shards on the amphora again:
        Melo says "Welcome back!", and the placed shards are still there.
      - Click **Ask Melo for Help**: one shard floats gently into its exact spot.
      - Click **Turn pieces: Off**: it says **On**, and the loose shards turn by quarter turns. Right-click a shard, or point at it
        and press **R**, to turn it a quarter. Only upright shards click in.
      - Place the last shard: "All mended!", the partners realise it is not Master's prize amphora, and the Painted
        Shards leave the satchel. Click **Continue** (or press Space).
  12. **The partners work it out.** A short conversation opens with **Itaios on the left and Melo on the right**, in
      identical frames. Notes appear for the clue **Mended Decoy** and the story **Mending Broken Pots** (and for the
      Golden Apple Mark and the Apple of Discord, if you skipped step 3). In the workshop, the mended decoy now stands
      where the broken amphora was.
  13. **Solve the case.** Click **Meidias**. He says the amphora looks wrong, and new choices appear.
      - Pick **"Melo, what should we show him?"**: she says which clue to show.
      - Click **Clue**, pick **Purple Thread**, and click **Present**: "Hmm..." and a gentle joke.
      - Present **Mended Decoy**: "Aha!", and Meidias sees it is a decoy.
      - Present **Backwards Kiln-Stamp**: "Aha!", and Meidias sees his stamp was copied.
      - Pick the new choice **"We know what really happened!"**. Meidias fetches his prize amphora from the bottom of the
        giant amphora, Itaios gives the kiln-stamp back (it leaves the satchel), and the partners name Eris.
  14. **Chapter Complete.** When the conversation closes, a fanfare plays and a parchment banner appears:
      **"Chapter 1 Complete!"**, "The Case of the Decoy Amphora", Itaios and Melo side by side in identical frames,
      **"Clues found: 7 of 7"**, **"Stories found: 5 of 5"**, the time played, and "Itaios and Melo will return in
      Chapter 2!".
      - Click **Keep exploring**: the banner closes and you can walk again.
      - Talk to Meidias: he thanks you. Press **H**: Melo says the case is solved.
  15. **Output panel:** only yellow `AssetLoader: missing …` lines, and **no red**.

  *Optional checks*

  16. **Data check:** in a terminal, in the project folder, run `python3 tools/validate_data.py`. It ends with
      `0 error(s), 0 warning(s)`. Change a clue ID in `data/ch1/dialogue/ch1_meidias.json`, run it again, and it names
      the file and the unknown clue. Undo the change.
  17. **Console:** press **F9** and type `chapter`: the banner opens. Click **Play again**: the game starts over in the
      workshop with an empty satchel (since Stage 6, in the same profile slot, which the fresh game replaces). Then try `flashback ch1_origin_memory`, `minigame ch1_vase_reconstruction` and,
      while the puzzle is open, `minigame solve`.
  18. **The mini-game on its own:** open `scenes/minigames/VaseReconstructionMiniGame.tscn` and press **F6**. The puzzle
      starts by itself.
  19. **Real art:** make a PNG of an amphora on a transparent background (up to 280×176) named
      `art/backgrounds/mg_ch1_vase_reconstruction.png` and press F5. The puzzle cuts your picture into the shards. A
      320×180 PNG named `art/backgrounds/fb_ch1_origin_memory_1.png` replaces the first flashback panel.

- [x] **Stage 6: Commercial Steam & Epic polish** (saving, title screen, settings, achievements, export guide)
  - Built on Stage 5.
  - **Owner decisions in the request:**
    - Auto-save (every room change and solved puzzle) **plus 3 named profile slots** (`user://saves/slot_1.json` …
      `slot_3.json`), so siblings keep separate games.
    - A Settings menu with volumes, Text speed, a Readable / dyslexia-friendly font, Windowed / Borderless fullscreen and
      an **Integer pixel scale switch**. Turning it off is the one way to leave integer scaling (§3).
    - Achievements in `data/achievements.json`, with the store calls isolated in `_sync_steam()` and `_sync_epic()`.
    - `EXPORT_GUIDE.md` at the project root.
  - **Delivered:**
    - **`SaveManager`** (autoload, after AudioManager, §21): three profile slots with name, chapter, room and time
      played. Silent auto-save after every room change and solved puzzle, when going back to the title and when the
      window closes, but only once the game is settled. Safe writes (`.tmp`, then `.bak`), and a damaged file falls back
      to its backup. Also `settings.cfg` and F11 / Alt+Enter everywhere.
    - **`TitleScreen`** (`scenes/ui/TitleScreen.tscn`, the new main scene, layer 40):
      - a painted evening over Athens (`TitleBackdrop.gd`) with drifting olive leaves, and the gold title;
      - **New Adventure**, **Continue** (the latest save, with "Last adventure: name, room"), **Profiles** (Play,
        Rename, Delete), **Settings** and **Quit**;
      - a name box, "replace?" and "delete?" questions, and the version number.
    - **`SettingsMenu`** (layer 40; in GameUI and in the title screen):
      - **Sound:** Master, Music and Sound effects sliders.
      - **Reading:** Text speed (Slow, Normal, Instant), the Readable font and a live preview line.
      - **Display:** Window (Windowed, Borderless fullscreen) and Integer pixel scale (On, Off).
      - In a game, **Title screen** saves and goes back. Esc or the new HUD gear opens it.
    - **Readable font** (`src/core/GameFonts.gd`): conversations, choices, notes, subtitles, flashback captions, Potter's
      Eye and mini-game remarks, and the Detective Scroll's prompt, list and text switch to a clear sans-serif. It is
      `art/ui/ui_font_readable.ttf` if it exists, otherwise the computer's own (Verdana, Segoe UI, Arial…).
      - Sizes and boxes stay the same. A conversation line that would overflow is set at 8 px.
      - Scroll entries end with "…" instead of spilling over.
    - **Text speed:** the DialogueBox and flashback captions type at half speed on Slow, or show the whole line on
      Instant. Lines that move on by themselves (subtitles, remarks) stay 1.5× longer on Slow.
    - **`AchievementManager`** (autoload, before SceneRouter, §21) and **`AchievementToast`** (layer 10):
      - 11 achievements in `data/achievements.json`, unlocked by flags, clue or story counts, or play statistics (things
        clicked, hints, Driada Sense, magic sensed, right clues shown, close-ups finished, mini-games solved);
      - a parchment "Achievement unlocked!" card with a laurel wreath, a chime and sparkles, shown only when the room is
        clear;
      - achievements are saved in each profile;
      - the clearly marked **PLATFORM HOOKS** section holds `_sync_steam(id)` (GodotSteam example) and `_sync_epic(id)`
        (EOS sketch).
    - **Wiring:** puzzle-solved auto-saves from mini-games, finished close-ups, items used on the right thing,
      combinations, right clues and chapter completion. A half-done mini-game's pieces and the last close-up are saved
      too.
    - DebugConsole: `save`, `load <slot>`, `slots`, `ach [id]`, `unach <id|all>` and `title`.
    - `tools/validate_data.py` checks `data/achievements.json` and the two new `data/ui/` files. **Result: 25 files,
      0 errors, 0 warnings.**
    - **`EXPORT_GUIDE.md`:** Windows `.exe` and macOS `.app` presets, signing and notarization, where saves live, and
      uploading to Steam (depots, Auto-Cloud, achievements) and Epic (BuildPatchTool, cloud saves, achievements).
  - **Choices made in this stage** (please confirm or change; see §13 Q5, Q7, Q28 and Q32–Q36):
    - The first launch is windowed with integer scale on. There is no manual Save button.
    - Achievements belong to each profile.
    - "Play again" restarts in the same slot.
    - Esc opens Settings even during a conversation; typing and subtitles wait behind it.
    - With **no profile** (a room run with F6) nothing is saved.
    - Itaios and Melo stand on the title screen only once **both** have idle art (equal partners).
    - The HUD's Melo button moved left to make room for the gear in the corner.
  - **How it was verified (honest note):** **this stage has not been run in Godot yet.**
    - The Godot download needed for a live run was not available in this session, so the owner's F5 below is its first
      live run.
    - Instead, every changed `.gd` file was parsed with a GDScript parser (gdtoolkit): no syntax errors.
    - A script checked that every `Class.member` and typed `variable.member` the code uses exists.
    - Each Godot API used was checked against the 4.3 docs by reading.
    - `python3 tools/validate_data.py`: 0 errors and 0 warnings. Eight planted mistakes in `achievements.json` and
      `settings.json` (a duplicate ID, an unknown stat, a bad Steam name, an unset flag, a missing text key…) were each
      reported once.
    - **Not yet tried:** everything below in a real window, listening by ear, Windows, macOS, gamepads, Retina screens
      and an exported build.

  **Manual test: about 25 minutes. Open the project in Godot 4.3+ and press F5.**

  > To start completely fresh, delete the `saves` folder and `settings.cfg` from the user data folder first
  > (**Project → Open User Data Folder** in the editor).

  *The title screen*

  1. **It opens instead of the workshop.**
     - A golden evening over Athens: a low sun, the temple on the Acropolis on the right, the sea, an olive tree on the
       left, and little olive leaves drifting across.
     - **Itaios & Melo** in gold, a subtitle, and five buttons: **New Adventure**, **Continue** (faded, nothing saved
       yet), **Profiles**, **Settings** and **Quit**. `v0.0.1` is in the bottom-right corner.
     - The mouse is the game's arrow cursor. Hovering a button turns it gold. Soft placeholder music plays.
     - The Output panel shows yellow `AssetLoader: missing …` lines only (for example `bg_title.png`, `mus_title.ogg`).
  2. **Start an adventure.** Click **New Adventure**.
     - A box asks **"What is your detective name?"**. Type a name (for example `Ari`) and press Enter, or click **Start!**.
     - The screen fades into the workshop. The Output shows `[Save] New adventure in slot 1 for 'Ari'.` and then
       `[Save] Slot 1 saved (room ch1_pottery_workshop).`
  3. **The gear.** At the top right there is a small gold **gear**, with the Melo button just left of it. Hover the gear:
     **Settings (Esc)**.

  *Auto-save and Continue*

  4. **First achievements.** Talk to **Meidias**, pick **"Where did the amphora stand?"**, then **"We'll be back soon!"**.
     - When the conversation closes, a small parchment card slides down at the top: a laurel wreath, **"Achievement
       unlocked!"** and **"Once Upon a Myth"**, with a warm chime and gold sparkles.
     - About 4 seconds later it slides away and the next card, **"Sharp Eyes"**, comes down.
     - The Output shows `[Achievements] Steam stub: would unlock 'ACH_FIRST_MYTH'` and the same for Epic.
  5. **Quit and come back.**
     - Walk through the street door to the courtyard. The Output shows `[Save] Slot 1 saved (room ch1_kerameikos_courtyard).`
     - **Close the game window** and press F5 again.
     - Now **Continue** is bright, and under the menu it says **"Last adventure: Ari, Kerameikos Courtyard"**.
     - Click **Continue**: you are in the courtyard. Press **J**: Ring in the Dust is there. Walk back to Meidias and
       talk to him: he says "Back again, young detectives?".

  *Settings*

  6. **Open Settings in a room.** Press **Esc**, or click the gear.
     - The game dims and a parchment scroll titled **Settings** appears, with **Sound**, **Reading** and **Display**,
       a preview line typing *"Look closely, Itaios! Every amphora (jar) tells a story."*, and **Title screen** and
       **Back** at the bottom.
     - Clicking outside the scroll, **Back** or **Esc** closes it. While it is open, nothing in the room reacts.
  7. **Sound.** Drag **Sound effects** down to about 20% and let go: a soft tick plays, quietly. Drag it back to 100%.
     Drag **Master** to 0%: everything is silent. Put it back.
  8. **Reading.**
     - Click **Slow**: the preview types at half speed. **Instant**: the whole line appears at once. **Normal** again.
     - Click **Readable font: On**: the preview switches to a plain, rounder font (on Windows usually Verdana). *amphora*
       stays blue but stands upright.
  9. **Display.**
     - Click **Borderless fullscreen**: the game fills the screen. **Windowed**: back. **F11** also switches, and the
       Window choice follows it.
     - In a window, drag its corner to an odd size. With **Integer pixel scale: On** there are dark bars. Click **Off**:
       the picture fills the window (pixels may be slightly uneven). Click **On** again.
  10. **Readable font and slow text in play.** Leave **Readable font: On**, set **Slow**, close Settings.
      - Talk to Meidias: the conversation text, the choices and the notes use the plain font. The text types at half
        speed and every line still fits inside the box.
      - Press **J**: the Scroll's list and descriptions use it too, and long names end with "…".
      - Click the owl: its subtitles use it and stay on screen a little longer.
      - Set **Normal** and **Readable font: Off** again: everything looks as before.
  11. **Esc during a conversation.** Talk to Meidias and press **Esc** while a line is typing.
      - Settings opens and the typing stops. Space and clicks do nothing behind the menu.
      - Close Settings: the line carries on where it stopped.
  12. **Settings are remembered.** Set Music to 50% and close the game. Press F5 and open **Settings** on the title
      screen: Music is still at 50%.

  *Profiles for siblings*

  13. **A second detective.**
      - In a game, open Settings and click **Title screen**: the screen fades to the title. The Output shows
        `[Save] Slot 1 saved (back to title)`.
      - Click **New Adventure**: "Pick a slot for your new adventure" lists three slots. Slot 1 shows **Ari**,
        "Chapter 1: The Case of the Decoy Amphora" and the room and time played. Slots 2 and 3 say **Empty slot**.
      - Click **Start here** on slot 2, type `Bea` and click **Start!**: a fresh workshop. The satchel and the Scroll are
        empty.
  14. **Switching.**
      - Go back to the title (Esc, then **Title screen**). **Continue** now says "Last adventure: Bea, …".
      - Click **Profiles**, then **Play** on slot 1: Ari's game, with Ari's clues.
  15. **Rename, delete and replace.** Back on the title, click **Profiles**:
      - **Rename** slot 2 to `Cleo`: the row shows Cleo.
      - **Delete** slot 2: it asks "Delete Cleo's adventure in slot 2? It cannot be brought back." Click **Yes**: Empty slot.
      - Click **Back**, then **New Adventure**, then **Start here** on slot 1: it asks before replacing Ari's adventure.
        Click **No, go back**. Esc closes the panel.

  *Achievements and puzzles*

  16. **Puzzle auto-saves.** Play Ari's game. Open the **Broken Amphora** close-up and find both details.
      - The Output shows `[Save] Puzzle solved: inspection ch1_broken_amphora` and `[Save] Slot 1 saved (...)`.
      - After you close it, the **"The Potter's Eye"** card slides down.
  17. **A half-mended vase is kept.**
      - Press **F9** and type `item painted_shards`, then close the console.
      - Use the Painted Shards on the Broken Amphora and place two shards. Press **Esc** (Leave), walk through the door
        and close the game.
      - Press F5, click **Continue**, walk back and use the shards again: Melo says "Welcome back!" and the two shards
        are still in place.
  18. **Console.** Press **F9**:
      - `slots` lists the three slots.
      - `ach` lists this profile's achievements.
      - `ach ch1_clear`, then close the console: the **"The Decoy Uncovered"** card appears.
      - `unach all` locks them all again.
      - `save` saves now, and `title` goes back to the title.

  *Crash-proof saves*

  19. **A broken save file.**
      - Close the game. In the user data folder, open `saves/slot_1.json` in a text editor, delete everything, save it,
        and press F5.
      - **Profiles** still shows Ari: the game read the backup (`slot_1.json.bak`). The Output has one red line
        `slot_1.json is damaged; trying its backup` (expected here).
      - Now empty `slot_1.json.bak` too and press F5: slot 1 says **"This save could not be read"**, with Delete.
        Nothing crashes.
  20. **Quit** closes the game.
  21. **Output panel:** apart from step 19's planted damage, only yellow `AssetLoader: missing …` lines and no red.

  *Optional checks*

  22. **Data check:** in a terminal, run `python3 tools/validate_data.py`. It ends with `0 error(s), 0 warning(s)`.
  23. **Real art:**
      - A 480×270 PNG named `art/backgrounds/bg_title.png` replaces the painted title picture.
      - A 16×16 `art/ui/ui_ach_first_clue.png` replaces the laurel on the "Sharp Eyes" card.
      - Idle art for **both** `itaios` and `melo` puts the two partners on the title screen.
  24. **Readable font file:** put a `.ttf` (for example Atkinson Hyperlegible) at `art/ui/ui_font_readable.ttf`, switch
      Readable font on and off, and the game uses it.
  25. **Exporting:** follow `EXPORT_GUIDE.md` §2 or §3 and run the checks in its §8.

- [x] **Stage 7: Full Chapter 1, "The Case of the Backwards Stamp"** (the owner's QA'd script and JSON pack)
  - Built on Stage 6.
  - **Owner decisions in the request:**
    - Seven Chapter 1 rooms in `scenes/rooms/ch1/`, each inheriting `BaseRoom.tscn`.
    - The eight `data/ch1/` files filled in, and the whole script in `data/ch1/dialogue/`, keeping every Greek word, its
      translation in brackets, and the `pronunciation_notes`.
    - The Vase Reconstruction opens when the Bag of Shattered Shards is used on the workshop workbench, and gives
      `clue_decoy_vase`. Presenting that clue to Guard Hector plays the finale and the Chapter Complete banner.
    - Do not break the Stage 1–6 engine scripts.
  - **Delivered:**
    - **Seven rooms**, drawn as blockouts in the Stage 1 style (§22 has the map and the hotspots):
      - Itaios's House (the tutorial)
      - Sunlit Olive Lane
      - Meidias's Workshop (640 wide, scrolls)
      - the Kerameikos Courtyard
      - the Dipylon Gate
      - the Festival Display Pavilion
      - Pigment & Clay Alley
    - **Data:** the eight files in the request plus `flashbacks.json`, `minigames.json` and `chapter.json`, rewritten for
      the new chapter:
      - 7 items, 1 combination, 5 clues, 4 suspects and 5 Myth & History entries;
      - the close-up `inspect_forged_shard`, the flashback "How We Met", and the puzzle "Mend the Shattered Amphora";
      - 18 hint objectives;
      - 37 hotspots with their lines.
    - **Nine conversations** (117 lines) from the script, listed in §22. New speakers in `data/ui/speakers.json`:
      Mother, Guard Hector, Exekias and Sarpedon. Meidias's name plate now says "Meidias".
    - **Engine additions** (small, and every Stage 1–6 feature works as before):
      - `BaseRoom`: arrival cutscenes (`arrival_conversation_id`, `arrival_condition`, §16).
      - `Hotspot`: `gives_myth_id`, `sensed_flag` and `sensed_clue_id`, and an `EXAMINE` with a `conversation_id`.
        Using an item can start a conversation (`item_starts`), and a `MELO_REACH` gives its item only once (§17).
      - `DriadaSense`: a `hotspot_revealed` signal, for the new `sensed` lines (§10).
      - `DialogueManager`: `item_starts`, conditional `present_clue_targets`, and the voice-actor notes
        `pronunciation_notes` and `direction` (§18).
      - `Npc`: `hide_when_flag`, so Hector and Meidias leave the workshop after the arrest.
      - `Subtitles`: removes BBCode and `[greek]` tags from subtitle text, because room lines now use them.
      - The Vase Reconstruction: the `motif` setting paints a lopsided chicken on the built-in decoy.
      - `tools/validate_data.py` checks all of the above.
    - **Removed:** the Stage 1–5 sample rooms `ch1_pottery_workshop` and `ch1_kerameikos_courtyard`, the conversations
      `ch1_meidias` and `ch1_vase_mended`, and their items, clues, stories, close-up and hints. The achievement `ch1_clear`
      now follows `ch1_complete`.
  - **Choices made in this stage** (please confirm or change; see §13 Q37–Q45):
    - IDs are used as the pack gives them. Flags got the `ch1_` prefix.
    - 67 connecting lines were written where the script has none (§22 lists them).
    - Three cutscenes start when their room fades in. Hector's shout is heard at the Shrine of Athena.
    - Exekias confesses only once Sarpedon has told the partners about the midnight sack.
    - How the rooms join, and where their City Map pins are.
    - The way forward stays shut until the story allows it, and each locked thing says why:
      - the front door until the apron is found;
      - the lane's workshop door until Hector's shout;
      - the Pavilion until Hector gives permission.
    - **Never stuck:**
      - Until the real stamp impression is made, the Pavilion shard says exactly what is missing.
      - Melo's hints cover every step.
      - Neither the kiln-stamp nor the impression is ever used up.
      - Every choice menu shows at most 4 choices.
  - **How it was verified (honest note):** **this stage has not been run in Godot.** Running Godot was not possible in
    this session, so the owner's F5 below is its first live run.
    - `python3 tools/validate_data.py`: **32 files, 0 errors, 0 warnings**. That covers every ID, flag, item, clue,
      node and line ID, and each room scene's hotspots.
    - Every changed `.gd` file parses with a GDScript parser (gdtoolkit).
    - A script drew each room from its `.tscn` file, and every picture was checked by eye:
      - the blockout covers the whole screen;
      - each hotspot sits on its prop;
      - the walk markers and entry markers stand on the floor.
    - Each dialogue line was measured against the DialogueBox (4 lines) using a font of similar width. Long script
      speeches were split at sentence ends into two lines by the same speaker, word for word. Godot's own font may differ
      slightly. If a red "too long" error appears, the line still plays.
    - The whole chain in §22 was checked by reading the data: every step can be reached, and every locked thing says why.
    - **Not yet tried:** everything in a real window, listening by ear, Windows, macOS, gamepads and an exported build.

  **Manual test: about 30 minutes. Open the project in Godot 4.3+ and press F5.**

  > To start fresh, click **New Adventure** and pick an empty slot (or delete the `saves` folder first: **Project → Open
  > User Data Folder**). Press **H** at any time: Melo's hint always names the next step. Every room is a blockout with
  > checkerboard figures; that is expected until the art exists.

  *Itaios's House (the tutorial)*

  1. Click **New Adventure**, type a name and click **Start!**. The house fades in, and **Mother starts talking by
     herself** (on the left).
     - *Kalimera* is in blue italics, followed by *(good morning)*.
     - The **Honey-Fig Snack** goes into the satchel with a blip.
     - Melo swoops in, and the partners talk about the satchel and the apron.
  2. **Locked things say why.**
     - Click the front door (right): Itaios says he needs his satchel and apron.
     - Click under the wooden stool (middle, on the floor): Melo says something is hiding there, and to press **Tab**.
  3. **Driada Sense.** Press **Tab**: the ring of golden leaves, and outlines on everything. When it reaches the stool,
     Melo says *"Opa! See that shimmer?…"*.
  4. Click the **Satchel** under the stool: *"Aha—right under the wooden stool!…"*, and it disappears.
  5. **Send Melo.** Hover the apron high on the rafter: **Send Melo to Apron on the Rafter**. Click it. Melo flies up in
     sparkles, the **Clay-Smudged Apron** goes into the satchel, and she says *"Too easy!…"*.
  6. Optional: click the **Cracked Bowl** and **Mother** again. Then click the **front door**: Sunlit Olive Lane.

  *Sunlit Olive Lane*

  7. Click the **Shrine of Athena** (middle): Melo wants to visit her tree first. Click the **workshop door** (right):
     Melo wants to look around first.
  8. **The flashback.** Click **Melo's Olive Tree**. Itaios mentions the clay smudge, then the storybook opens:
     **"A memory: How We Met"**, three panels.
     - Click to go on. At the end a note says **"New story in the Scroll: Driades & Sacred Olive Trees"**.
  9. Click the **Shrine of Athena** again. Itaios tells how Athena won Athens with the first olive tree (a "new story"
     note), and then **Guard Hector shouts** from the workshop. Melo says *"Pame"*. Click the **workshop door**.

  *Meidias's Workshop*

  10. **The arrest plays by itself.** Hector and Meidias stand in the workshop, and Hector arrests Meidias over the
      "Owl Curse".
      - Meidias mentions the **Panathenaea** (a "new story" note).
      - When Hector leads him away, **both figures disappear**.
      - Itaios and Melo then plan: Meidias's real stamp, and soft clay from the wheel.
  11. **Five things to click** (the room scrolls; Itaios came in on the right):
      - **Fresh Clay on the Potter's Wheel:** the **Soft Red Attic Clay** goes into the satchel.
      - **Wobbly Kiln Amphora:** it hops and wobbles with a placeholder sound, and Melo says it burped at her.
      - **Shelf of Pigment Jars:** a "new story" note, **Black-Figure vs. Red-Figure Pottery**.
      - **Half-Finished Owl Sketch** and **Arched Window** (far left).
      - **Meidias's Workbench** (right) only says it has good light, for now.
  12. Press **J**: the **Suspects** tab has Citizen Meidias and Guard Hector. Then go through the door on the far left:
      the **Kerameikos Courtyard**.

  *Kerameikos Courtyard and the Dipylon Gate*

  13. Talk to **Exekias** (right). He boasts, and offers **Black-figure amphorae**, **Kiln-stamp** and **We'll be back
      soon!**. Try them, then leave. The **Clay Settling Pit** and the **Drying Amphorae** (a gag) are optional.
  14. Walk out on the right (**Go to Dipylon Gate**).
      - Click the **Pavilion** entrance (right): Itaios says they should ask Guard Hector first.
  15. **Guard Hector (5 topics).** Talk to Hector (middle):
      - **"What are the Guard's orders?"** He lets the partners into the Pavilion.
      - **"Why do you think it's an Owl Curse?"**
      - **"Tell us more about Athens..."** opens three more topics:
        - the Dipylon Gate;
        - **How does the Kerameikos Guard work?** (a story note, **Athenian Watch & Asebeia**);
        - why a broken jar is such a big deal.
  16. **Meidias (4 topics).** Talk to Meidias on the bench (right):
      - **"About last night..."** opens *where he was* and *anyone suspicious* (a tall cloaked stranger).
      - **"Your kiln-stamp was on the ostraka (clay shards)."** He gives **Meidias's Real Kiln-Stamp**, and that choice
        disappears.
      - **"Tell us about your rivalry with Exekias."**
  17. **Make the impression.** Press **I**, click the **Kiln-Stamp**, then the **Soft Red Attic Clay**. Itaios and Melo
      comment, and you get the **Real Clay Stamp Impression**. The stamp stays in the satchel.

  *The Festival Display Pavilion*

  18. Go through the Pavilion entrance. **The partners talk by themselves** about the empty marble pedestal.
  19. **Potter's Eye.** Click the **Broken Clay Shard** on the floor.
      - The close-up opens, with your round red impression at the bottom left.
      - Click the **stamp mark in the middle of the shard**: clue **Backwards Kiln-Stamp**.
      - Click the **broken edge** at the lower right too. Then close the close-up.
      - (Had you come without the impression, Itaios would have said what is missing, and no close-up would open.)
  20. **Real magic.**
      - Click the **Shadowy Rafters** (top): Melo flies up, gets goosebumps, says to use Driada Sense first, and comes
        back.
      - Press **Tab**: the rafters glow **purple and gold** with a shimmering chime. Melo's wings tingle (the "giggly,
        chaotic" magic), and you get the clue **Melo's Magic Tingle**.
      - Click the rafters again: Melo finds the **Torn Scroll Scrap**, with the clue **Blue-Green Chalk & Star Scrap**.
      - Click them once more: *"…a very surprised spider."*.
      - The **Panathenaic Banner** and the **Bronze Incense Burner** (a gag) are optional.

  *Pigment & Clay Alley, then back to Exekias*

  21. Leave the Pavilion, go back to the Courtyard, and take the opening in the middle: **Pigment & Clay Alley**.
  22. **The trade.** Talk to **Sarpedon**: he is too hungry to remember anything, and Melo hints about the snack.
      - Pick **"Offer him the Honey-Fig Snack."**. Another way: say goodbye, then use the figs from the satchel on him.
      - The figs leave the satchel, and he thanks you.
  23. **Sarpedon (4 topics):**
      - **Pale clay & blue-green chalk:** clue **Tall Cloaked Buyer**.
      - **Exekias** (appears after the first topic): a sack carried into the courtyard at midnight.
      - **Pigments & Athens rumors...** opens **Pigments** and **Athens rumors**.
      - The **Blue Pigment Bowl** and the **Sleepy Alley Goat** (a gag) are optional.
  24. **The contradiction.** Back in the Courtyard, talk to **Exekias**. The new topic **Midnight sack** is there.
      - Click **Clue** and present **Tall Cloaked Buyer**: "Hmm…" and *"Hmph! That proves nothing…"*.
      - Present the **Backwards Kiln-Stamp**: **"Aha!"**, Exekias confesses, and gives the **Bag of Shattered Shards**.

  *The ending*

  25. **The Vase Reconstruction.** Go to the Workshop. Click the **Bag of Shattered Shards** in the satchel, then
      **Meidias's Workbench**.
      - **"Mend the Shattered Amphora"** opens. The pot has a lopsided **painted chicken** on it.
      - Mend it as in Stage 5. Ask Melo for Help works too.
      - Click **Continue**. The partners realise it is a **fake decoy amphora**, and you get the clue **Reconstructed
        Decoy Amphora**.
      - In the workshop, the **Chicken Decoy Amphora** now stands on the workbench.
  26. **Scene 7.** Go to the Dipylon Gate and talk to **Hector**: *"Back again, apprentice?…"*.
      - **"Melo, what should we show him?"** says which clue to show.
      - Present a wrong clue: a gentle "Hmm…" and a joke.
      - Present the **Reconstructed Decoy Amphora**: **"Aha!"** and the finale. Itaios and Melo lay out the case, and
        Melo ends with *"Next stop: The Agora!"*.
  27. **Chapter Complete.**
      - A fanfare plays, and the banner says **"Chapter 1 Complete!"** and **"The Case of the Backwards Stamp"**.
      - It shows **"Clues found: 5 of 5"** and **"Stories found: 5 of 5"**. Stories reach 5 only if you clicked the
        pigment shelf and asked Hector how the Guard works.
      - The **"The Decoy Uncovered"** achievement card slides down.
      - Click **Keep exploring**. Talk to Hector and Meidias: each has a short after-the-case line. Press **H**: Melo says
        *"Next stop: The Agora!"*.
  28. **Output panel:** only yellow `AssetLoader: missing …` lines, and **no red**.

  *Optional checks*

  29. **Data check:** in a terminal, run `python3 tools/validate_data.py`. It ends with `0 error(s), 0 warning(s)`.
  30. **Each room on its own:** open any room in `scenes/rooms/ch1/` and press **F6**. It opens with no red errors.
      The House, Workshop and Pavilion start their cutscene.
  31. **Console:** press **F9**, then try `room ch1_pavilion`, `item item_shard_bag`, `minigame ch1_vase_reconstruction`
      and `chapter`.

- [x] **Stage 8: Full Chapter 2, "The Voice of the Herma"** (the owner's QA'd script and JSON pack)
  - Built on Stage 7. Chapter 1 plays as before; its data is unchanged.
  - **Owner decisions in the request:**
    - Five Chapter 2 rooms in `scenes/rooms/ch2/`, each inheriting `BaseRoom.tscn`.
    - The Agora Pipe mini-game (`scenes/minigames/AgoraPipeMiniGame.tscn` + `src/minigames/AgoraPipeMiniGame.gd`):
      30 rotatable terracotta pipe tiles from the Bouleuterion's inlet to the Herma, glowing sound waves along the
      connected pipes, and **Ask Melo for Help**, which locks 2 tricky tiles.
    - The `data/ch2/` files filled in from the pack, word for word.
    - Chapter 1's Chapter Complete banner leads into `ch2_agora_square`.
  - **Delivered:**
    - **Five rooms**, drawn as blockouts in the Stage 1 style (§23 has the map and the hotspots):
      - Agora Square (640 wide, scrolls), with the marble Herma, Eleni's olive stall and four doors
      - the Athenian Mint
      - the Stoa Poikile, with Philon's map table and Argos the dog
      - the Public Fountain House, with the rusted grate over the pipe pit
      - the Bouleuterion (Council House), with its tiers, the speaker's platform and the bronze acoustic inlet
    - **The Agora Pipe mini-game:**
      - a cut-away of the ground under the Agora, with the Bouleuterion on the left and the Herma on the right;
      - a 6 × 5 board of 30 pipe tiles (§13 Q47). The 10 tiles of the route start turned the wrong way, and the
        others are decoys;
      - a left click turns a tile clockwise; a right click, or **R**, turns it back;
      - every pipe the echo reaches glows teal, with a pulse running along it like a sound wave, and "Echo: N of 10
        pipes" counts them;
      - **Ask Melo for Help** locks the two trickiest joints with gold rivets, then two more per press, so nobody gets
        stuck;
      - Leave keeps the tiles as they are (also in the save), as in the Vase Reconstruction.
      - Everything is drawn in code, so it needs no art.
    - **Data:** `data/ch2/` `chapter.json`, `items.json`, `clues.json`, `suspects.json`, `myths.json`,
      `inspections.json`, `minigames.json`, `hints.json` and `rooms.json`:
      - 4 items, 4 clues, 4 suspects and 5 Myth & History entries;
      - the close-up `inspect_herma_base`, with a pixel stand-in picture in `PottersEyeOverlay.tscn`;
      - 7 hint objectives;
      - 23 hotspots with their lines.
    - **Seven conversations** (110 lines) from the script, listed in §23. New speakers in `data/ui/speakers.json`:
      Eleni, Kallias, Philon, Argos, Kleon, the Herma and the Shoppers.
    - **Chapter 1 → Chapter 2:** Chapter 1's banner now says "Their next case: Chapter 2, The Voice of the Herma!" and
      has a third button, **On to Chapter 2!**. It takes the partners to the Agora, leaving Chapter 1's satchel items
      behind (§13 Q48). Chapter 2's own banner, with no Chapter 3 yet, says "Itaios and Melo will return in Chapter 3!".
    - **Engine additions** (small, and every Stage 1–7 feature works as before):
      - `chapter.json`'s `first_room`, `GameData.get_next_chapter()` and `get_item_chapter()`.
      - `ChapterComplete`: the **On to Chapter N!** button and its `next_chapter_requested` signal; `GameUI` handles it.
      - `CityMap`: only the current chapter's rooms get pins (§13 Q49).
      - `Hotspot`: an item that opens a mini-game may say `success` lines first, and a click reopens an unsolved
        mini-game without the item (§17).
      - `MiniGame` and `tools/validate_data.py`: the new UI text keys and `first_room`.
    - **A Chapter 1 bug fixed** (in `BaseRoom` and `Hotspot`): when a room loaded, its blockout props were all shown
      again *after* the hotspots had hidden theirs. So in Chapter 1 the Chicken Decoy Amphora stood on the workbench
      before the vase was mended, and an item already picked up (the fresh clay, the apron, the satchel) was drawn again
      after a reload. A hotspot's linked props now stay hidden while its `hide_when_flag` holds.
  - **Choices made in this stage** (please confirm or change; see §13 Q46–Q55):
    - IDs are used as the pack gives them. Its two unprefixed flags got the `ch2_` prefix.
    - 24 connecting lines and a few labels were written where the script has none (§23 lists them).
    - The Agora is the hub, and each door opens at a story step and says why until then.
    - Five arrival cutscenes start when their room fades in. Kallias's shout from the Mint doorway ends the Herma
      close-up.
    - The pipe board is 6 wide and 5 tall. The olive oil is not used up.
    - **Never stuck:**
      - Every locked door or hotspot says what is missing.
      - Melo's hints cover every step.
      - The pipe puzzle reopens with a plain click on the grate.
      - Ask Melo for Help can finish the pipe puzzle.
      - Kleon's Clue button is there from the first menu.
  - **How it was verified:** this stage **ran in the official Godot 4.3 build** (Linux, GL Compatibility on a
    virtual display), with real input to the game's own functions:
    - `python3 tools/validate_data.py`: **48 files, 0 errors, 0 warnings**.
    - A scripted playthrough of the whole chapter. **All 87 checks passed**, including:
      - the five arrival scenes, every locked door's reason, and every conversation topic;
      - the Herma close-up and Kallias's shout;
      - the Mint's anvil clue, the ledge, the scroll-weight trade and the blueprint, and Argos's story;
      - the grate (empty-handed, then with the oil), the puzzle reopening, solving it, the grate hiding and the pipe
        elbow appearing, Driada Sense's magic, the Echo-Pebble and the ostrakon;
      - Kleon's two wrong-clue reactions, the ostrakon's "Aha!", `ch2_complete` and Chapter 2's banner;
      - Chapter 1's banner offering Chapter 2, and **On to Chapter 2!** landing in the Agora with an empty satchel and
        the arrival scene playing.
    - The pipe puzzle on its own. **All 28 checks passed**: the scramble, both turning directions, locked tiles not
      turning, Help locking the tricky tiles first, solving with Help alone, `minigame solve`, and the saved progress
      going through SaveManager's encode and decode and back.
    - Every Chapter 2 conversation line was measured in the real DialogueBox. Long script speeches were split at
      sentence ends (or, in three one-sentence speeches, after a dash or a colon) into two lines by the same speaker,
      word for word. **No Chapter 2 line is too long.**
    - Each room was screenshotted with its hotspots and walk markers drawn over it, and checked by eye.
    - Every Chapter 1 and Chapter 2 room, both mini-games, the title screen and Diagnostics run on their own (F6) with
      no red errors.
    - **Known issue (not new):** two Chapter 1 lines are slightly too long for the box in Godot's own font (§13 Q55).
    - **Not yet tried:** listening by ear (the test machine has no sound card), Windows, macOS, gamepads and an
      exported build.

  **Manual test: about 30 minutes. Open the project in Godot 4.3+ and press F5.**

  > The quickest way in is the console: start a **New Adventure**, press **F9** and type `chapter`. Chapter 1's banner
  > opens. Click **On to Chapter 2!**. (Or finish Chapter 1 as in Stage 7.) Press **H** at any time: Melo's hint always
  > names the next step. Every room is a blockout with checkerboard figures; that is expected until the art exists.

  *Chapter 1 leads on*

  1. **The banner.** On Chapter 1's banner, under the time played, it says **"Their next case: Chapter 2, The Voice of
     the Herma!"**. There are three buttons: **Keep exploring**, **On to Chapter 2!** in the middle, and **Play again**.
  2. Click **On to Chapter 2!**. The screen fades into **Agora Square**, and the satchel is empty.

  *Agora Square*

  3. **The talking Herma plays by itself.** The partners admire the Agora. The Herma booms *"Mortals of Athens! Guard
     your silver…"* in italics, the Shoppers cry *"A talking statue! Hermes is angry! Run!"*, and Itaios notices that it
     repeats the exact same words.
  4. **Locked doors say why.** Click each door: the Stoa Poikile (far left), the Bouleuterion (middle), the Mint (right)
     and the Fountain House (far right). Each says why not yet.
  5. **Eleni (5 topics).** Talk to **Eleni** at her olive stall (left):
     - **About this morning...** opens *When did the Herma start talking?* and *Did you see a tall stranger in a dark
       cloak?* (an amphora-shaped bundle, heading to the Stoa Poikile), and *Back to the case.*
     - **Can we borrow a little olive oil?** gives **Eleni's Olive Oil Flask**. That choice is replaced by **Why is
       olive oil everywhere in Athens?**
     - **What's it like working in the Agora every day?** gives the story **The Athenian Agora & Hermai**.
  6. **Potter's Eye.** Click the **Marble Herma** (middle; the cursor says **Inspect Marble Herma**). The close-up shows a
     marble base on paving. Click the **fresh red clay seam** near the bottom: clue **Hollow Herma Base**. Then
     **Kallias shouts** *"Someone—anyone! The owl stamp! It vanished right off my anvil!"*. Close the close-up.

  *The Athenian Mint*

  7. Go through the **Mint** door. **Kallias starts talking by himself**, then his topics appear. Pick **We'll be back
     soon!** for now.
  8. Click the **Empty Bronze Anvil**: Itaios wants to hear Kallias's whole story first.
  9. **Kallias (4 topics).** Talk to him again:
     - **About the theft...** opens *What exactly was stolen?* (he gives an **Athenian Silver Owl Coin**, and a story
       note, **Athenian Silver Owl Coins**) and *How did the thief get past you?*.
     - **Where does that water-drain in the floor lead?** He sends the partners to Philon at the Stoa Poikile.
     - **How do you actually make Athenian silver coins?**
  10. Click the **anvil** again: a smudge of blue-green chalk, clue **Blue-Green Chalk at the Mint**. Click the **Heavy
      Sack of Silver Blanks**: Melo cannot lift it.

  *The Stoa Poikile*

  11. Back in the Agora, take the far-left door. **Philon starts by himself.** He will not lend his blueprint at first;
      the partners persuade him, and he asks for his bronze scroll-weight back from the high marble ledge.
  12. Click **Argos** (the black-and-white dog): the story of Odysseus's faithful hound (a story note, **Argos,
      Odysseus's Faithful Hound**).
  13. **Send Melo.** Hover the ledge (top left): **Send Melo to High Marble Ledge**. Melo flies up in sparkles, the
      **Bronze Scroll-Weight** goes into the satchel, and Philon swaps it for the **Old Agora Pipe Blueprint**.
  14. **Philon (4 topics):** *Underground pipes*, *Cloaked stranger*, and **Stoa Poikile & water pipes...**, which opens
      *Stoa Poikile* and *Water pipes* (a story note, **Terracotta Aqueducts of Athens**).

  *The Public Fountain House*

  15. Back in the Agora, take the far-right door. The partners spot the **rusted iron grate** by themselves.
  16. Click the **Rusted Iron Grate** empty-handed: it is rusted shut.
  17. **The pipe puzzle.** Press **I**, click the **Olive Oil Flask**, then the grate. Itaios drizzles the oil, Melo says
      *"Smooth as butter!"*, and **"Connect the Echo-Pipe"** opens:
      - the Bouleuterion on the left with a bronze bell, the Herma on the right, and 30 pipe tiles in between;
      - "Echo: 0 of 10 pipes" at the top. Only the short pipe from the bell glows teal, with a moving pulse.
      - **Left-click** a tile to turn it a quarter turn, **right-click** (or **R**) to turn it back. As more pipes join,
        the glow spreads and the count goes up with a clay clink.
      - Click **Ask Melo for Help**: two tiles snap the right way and get **gold rivets**. They no longer turn.
      - Press **Esc** (Leave), then click the **grate** again (no oil needed): Melo says *"Welcome back!"* and the tiles
        are as you left them.
      - When the echo reaches the Herma, it says **"The echo is through!"**, a chime plays, and Itaios explains the
        pipe. Click **Continue**.
  18. In the room, the grate is gone, and the **Clay Pipe Elbow** shows in the pit. Click it: Melo has goosebumps and
      wants to use Driada Sense first.
  19. **Real magic.** Press **Tab**: the elbow glows **purple and gold**, and Melo's wings tingle *again*.
  20. Click the **elbow**: Melo flies in and pulls out the **Glowing Echo-Pebble** (the Herma goes quiet), then finds an
      **ostrakon** with **'KLEON'** scratched on it. Clues **Silenced Echo-Pebble** and **Kleon's Council Ostrakon**.
  21. Optional: the **Painted Clay Hydria** and the **Lion-Head Water Spout** (a gag).

  *The Bouleuterion*

  22. Back in the Agora, take the middle door. **Kleon starts by himself**, booming, and Melo asks him to turn the
      volume down.
  23. **Kleon (4 topics):** *Do you know anything about the 'talking' Herma in the square?*, and **About the Council...**,
      which opens *What does demokratia actually mean?* (a story note, **Demokratia, Bouleuterion & Ostraka**), *What
      happens inside the Bouleuterion?* and *What is that dripping clay jar on the stand?*. A gold **Clue** button is
      above the box all the time.
  24. **The contradiction.**
      - Click **Clue** and present **Hollow Herma Base**: "Hmm…" and *"Bah! Is that supposed to rattle a true Athenian
        orator? Next!"*. Present another wrong clue: a different reaction.
      - Present **Kleon's Council Ostrakon**: **"Aha!"**. Kleon admits he practised his echo through the old pipe once,
        and tells of a tall cloaked stranger with something heavy, muttering about the **sundial at the Philosophers'
        Grove**. Melo ends with *"Pame (let's go)!"*.
  25. **Chapter Complete.** A fanfare, and the banner: **"Chapter 2 Complete!"**, **"The Voice of the Herma"**,
      **"Clues found: 4 of 4"** (if you checked the anvil) and **"Stories found: 5 of 5"** (if you found every story
      note above), and **"Itaios and Melo will return in Chapter 3!"**, with two buttons.
      - Click **Keep exploring**. Talk to Kleon: *"Shh! Keep your voice down!"*. Press **H**: Melo is ready for the
        Philosophers' Grove.
  26. Optional: the **Basket of Ostraka** and the **Klepsydra** (a gag).
  27. **City Map:** press **M**. Only Chapter 2's five rooms have pins.
  28. **Output panel:** only yellow `AssetLoader: missing …` lines, and **no red** (except the two Chapter 1 lines of
      §13 Q55, if you played Chapter 1's opening).

  *Optional checks*

  29. **Chapter 1 still works:** play Stage 7's steps. Its banner now has the third button (step 1 above). In the
      workshop, the Chicken Decoy Amphora is not on the workbench until the vase is mended.
  30. **Saving:** in the middle of Chapter 2, go back to the title (Esc, **Title screen**) and click **Continue**: you
      are back in the same Chapter 2 room, with the same satchel and clues. A half-solved pipe puzzle keeps its tiles.
  31. **Data check:** in a terminal, run `python3 tools/validate_data.py`. It ends with `0 error(s), 0 warning(s)`.
  32. **Each room on its own:** open any room in `scenes/rooms/ch2/` and press **F6**. It opens with no red errors and
      starts its arrival scene. `scenes/minigames/AgoraPipeMiniGame.tscn` with **F6** starts the puzzle by itself.
  33. **Console:** press **F9**, then try `room ch2_fountain_house`, `item item_olive_oil`, `minigame ch2_agora_pipes`,
      `minigame solve` and `chapter`.

- [x] **Stage 9: Full Chapter 3, "The Backwards Sundial & The Sky Dome"** (the owner's QA'd script and JSON pack)
  - Built on Stage 8. Chapters 1 and 2 play as before; their data is unchanged.
  - **Owner decisions in the request:**
    - Six Chapter 3 rooms in `scenes/rooms/ch3/`, each inheriting `BaseRoom.tscn`, around the Philosophers' Grove.
    - The Constellation Dome mini-game (`scenes/minigames/ConstellationDomeMiniGame.tscn` +
      `src/minigames/ConstellationDomeMiniGame.gd`): three rotating bronze star-rings that line up Orion, Pegasus, Lyra
      and the Great Bear with the North Star, with the Golden Scroll as the guide, a chord when a ring locks, and **Ask
      Melo for Help**, which snaps one ring into place.
    - The `data/ch3/` files filled in from the pack, and the whole script in `data/ch3/dialogue/`, word for word.
    - Chapter 2's Chapter Complete banner leads into `ch3_sundial_courtyard`.
  - **Delivered:**
    - **Six rooms**, drawn as blockouts in the Stage 1 style (§24 has the map and the hotspots):
      - the Olive Grove & Sundial Courtyard (640 wide, scrolls), with Thales, the Sundial of Apollo, the ancient olive
        tree and the stone well
      - the Open-Air Scroll Library, with Kleobulina, the empty scroll stand and the riddle scrolls
      - the Muses' Garden, with the bronze mirror on the arch, the reflecting pool, the bay laurel and Urania's statue
      - Zenon's Study, dark and shuttered, with flickering oil lamps, Zenon's desk and the brass celestial sphere
      - the Hilltop Observatory Dome, with Eudoxus, the star-ring table, the constellation mural and the sighting tube
      - the Starlight Overlook, with the Shrine of Pegasus, where Pegasus appears
    - **The Constellation Dome mini-game:**
      - the dome on the left: three bronze rings around the North Star, painted with the Great Bear (inner ring), Lyra
        and Pegasus (middle ring) and Orion (outer ring) on a night sky;
      - Kleobulina's **Golden Scroll** on the right, showing where every constellation belongs, with their names;
      - a left click turns a ring one step clockwise; a right click, or **R**, turns it back. Hovering a ring names it
        ("Turn the Lyra & Pegasus ring");
      - when a ring matches the scroll it locks with a gold rim, strums its own lyre chord (C, F, then G major), and gold
        lines join its stars to the North Star. A locked ring no longer turns;
      - **Ask Melo for Help** turns one ring into place and locks it (the outer ring first), so three presses finish it;
      - Leave keeps the rings as they are (also in the save);
      - everything is drawn in code, so it needs no art.
    - **Data:** `data/ch3/` `chapter.json`, `items.json`, `clues.json`, `suspects.json`, `myths.json`,
      `inspections.json`, `minigames.json`, `hints.json` and `rooms.json`:
      - 3 items, 3 clues, 4 suspects and 4 Myth & History entries;
      - the close-up `inspect_sundial_base`, with a pixel stand-in picture in `PottersEyeOverlay.tscn`;
      - 8 hint objectives;
      - 30 hotspots with their lines.
    - **Nine conversations** (94 lines) from the script, listed in §24. New speakers in `data/ui/speakers.json`:
      Thales, Kleobulina, Zenon, Eudoxus and Pegasus.
    - **Chapter 2 → Chapter 3:** Chapter 2's banner now says "Their next case: Chapter 3, The Backwards Sundial & The
      Sky Dome!" and has **On to Chapter 3!**. It takes the partners to the Sundial Courtyard, leaving Chapter 2's
      satchel items behind. Chapter 3's own banner says "Their next adventure: Chapter 4, Mount Olympus!" (§13 Q63).
    - **Engine additions** (small, and every Stage 1–8 feature works as before):
      - `Hotspot.show_when_flag`: a hotspot and its props stay hidden until a flag condition holds (§17). The Muses'
        pool appears once the mirror is taken, and Pegasus once he is summoned.
      - `chapter.json`'s `next_title` and the banner's `next_teaser` line (§20).
      - `AudioManager.SOUND_STAR_CHORDS`: three built-in lyre chords while `sfx_star_chord_1` … `_3` are missing (§8).
      - `MiniGame` and `tools/validate_data.py`: the new UI text keys, `next_title` and `show_when_flag`.
      - `DebugConsole`: the Flags tab also lists the flags of `show_when_flag`.
  - **Choices made in this stage** (please confirm or change; see §13 Q55–Q65):
    - IDs are used as the pack gives them. Its four unprefixed flags got the `ch3_` prefix.
    - 31 connecting lines and a few labels were written where the script has none (§24 lists them).
    - Thales's and Kleobulina's four topics share a submenu each, so no menu shows more than four choices.
    - The Sundial Courtyard is the hub. Each door opens at a story step and says why until then.
    - Six arrival cutscenes start when their room fades in (Thales, Kleobulina, the garden, Zenon, Eudoxus and the
      Overlook).
    - The Gear Key and the Golden Scroll are used up; the Bronze Mirror stays. Eudoxus leaves the Dome after the
      alignment.
    - Pegasus's in-world frames are 96×72. His whinny is an italic line with his name plate.
    - **Never stuck:**
      - Every locked door or hotspot says what is missing.
      - Melo's hints cover every step.
      - Once the Gear Key is in, a plain click on the star table reopens the puzzle.
      - Ask Melo for Help can finish the puzzle.
      - Eudoxus's Clue button is there from his first menu, and a wrong clue costs nothing.
  - **How it was verified:** this stage **ran in the official Godot 4.3 build** (Linux, GL Compatibility on a
    virtual display), with real input to the game's own functions:
    - `python3 tools/validate_data.py`: **66 files, 0 errors, 0 warnings**.
    - A scripted playthrough of the whole chapter. **All 105 checks passed**, including:
      - Chapter 1's banner still offering Chapter 2, Chapter 2's banner offering Chapter 3, and **On to Chapter 3!**
        landing in the courtyard with an empty satchel and Chapter 2's clues kept;
      - every arrival scene, every locked door's reason, and every conversation topic, in the script's order;
      - the sundial close-up and its clue; the mirror, Driada Sense at the pool, the prism and the Gear Key;
      - Zenon's desk and his third topic appearing; Eudoxus's two wrong-clue reactions and the prism's "Aha!";
      - the star table, the puzzle (turning both ways, locking, Help, Leave and reopening, saving and loading halfway,
        solving), the Golden Scroll used up, Eudoxus leaving and the Overlook door opening;
      - the shrine, Pegasus appearing, `ch3_complete`, and the banner's "Chapter 4, Mount Olympus" line with two buttons;
      - saving and loading at the end.
    - The dome puzzle on its own. **All 21 checks passed**: the start positions, both turning directions, locking,
      locked rings not turning, Help in order, `minigame solve`, and the saved progress going through SaveManager's
      encode and decode and back.
    - Chapters 1 and 2 again. **All 38 checks passed**: Chapter 1's opening (Mother, Driada Sense, the satchel, the
      apron, the locked doors, the flashback), then all of Chapter 2 (Eleni, the Herma close-up, Kallias, the anvil,
      the pipe puzzle, the Echo-Pebble, Kleon's wrong clue and the ostrakon), Chapter 2's banner and **On to Chapter 3!**.
    - Every Chapter 3 conversation line was measured in the real DialogueBox. Long script speeches were split at
      sentence ends into two lines (one into three) by the same speaker, word for word. **No Chapter 2 or Chapter 3
      line is too long.**
    - Each room was screenshotted with its hotspots and walk markers drawn over it, and checked by eye.
    - All 23 scenes (every room of Chapters 1–3, the three mini-games, the title screen and Diagnostics) run on their
      own (F6) with no red errors. The new mini-game script has no GDScript warnings with every warning raised to an
      error.
    - **Known issue (not new):** measuring all three chapters showed that **25** Chapter 1 lines, not two, are one row
      too long for the box in Godot's own font (§13 Q55). Chapter 1's data was not changed.
    - **Not yet tried:** listening by ear (the test machine has no sound card), Windows, macOS, gamepads and an
      exported build.

  **Manual test: about 30 minutes. Open the project in Godot 4.3+ and press F5.**

  > The quickest way in is the console: start a **New Adventure**, press **F9** and type `room ch2_agora_square`. Click
  > through the Agora's opening scene, press **F9** again and type `chapter`: Chapter 2's banner opens. (Or finish
  > Chapter 2 as in Stage 8.) Press **H** at any time: Melo's hint always names the next step. Every room is a blockout
  > with checkerboard figures; that is expected until the art exists.

  *Chapter 2 leads on*

  1. **The banner.** Chapter 2's banner says **"Their next case: Chapter 3, The Backwards Sundial & The Sky Dome!"**,
     with three buttons: **Keep exploring**, **On to Chapter 3!** in the middle, and **Play again**.
  2. Click **On to Chapter 3!**. The screen fades into the **Olive Grove & Sundial Courtyard**, and the satchel is empty.

  *The Sundial Courtyard*

  3. **Thales starts by himself.** He argues with the sundial's two shadows, then his menu appears, in this order:
     **About philosophers...**, **Why do people think Apollo is angry?**, **What's actually wrong with the sundial?**
     and **We'll be back soon!**.
     - **About philosophers...** opens *Aren't you the philosopher who measured Egypt's pyramids?* and *What does
       'philosopher' actually mean?* (a story note, **Philosophia & Thales of Miletus**), and *Back to the case.*
     - Pick **What's actually wrong with the sundial?**, then **We'll be back soon!**.
  4. **Locked doors say why.** Click the Scroll Library door (far left), the Muses' Garden gate (right) and the hill path
     to Zenon's Study (far right, the room scrolls): each says why not yet.
  5. **Potter's Eye.** Click the **Sundial of Apollo** (the cursor says **Inspect Sundial of Apollo**). The close-up shows
     the sundial's base. Click the **low, reflected sunbeam**: clue **Reflected Sunbeam**, and the partners decide
     someone is playing tricks with a mirror. Close the close-up.
  6. Optional: the **Ancient Grove Olive Tree** and the **Stone Well** (a gag with a splash).

  *The Scroll Library (optional, but the hints suggest it)*

  7. Take the library door (far left). **Kleobulina starts by herself**, then her menu: **Who are the Nine Muses?** (a story note,
     **Apollo, Helios & The Nine Muses**), **About the theft...** (*What was stolen from the library?* and *Who around
     here uses blue-green chalk?*), **Can you give us one of your famous riddles?** and **We'll be back soon!**.
  8. Optional: the **Empty Gilded Scroll Stand** and the **Stack of Scrambled Riddle Scrolls** (a gag).

  *The Muses' Garden*

  9. Back in the courtyard, take the garden gate (right). **The partners spot a flash** on the marble arch by themselves.
  10. **Send Melo.** Hover the arch: **Send Melo to Bronze Mirror on the Arch**. Melo flies up in sparkles, and the
      **Polished Bronze Mirror** goes into the satchel. Now the **Bronze Reflecting Pool** appears below.
  11. Click the pool: Melo wants to use her Driada Sense first.
  12. **Real magic.** Press **Tab**: the pool glows **purple and gold**, and Melo's wings tingle.
  13. Click the **pool** again. Itaios lifts out a **Sun-Spark Prism** (the second shadow stops) and finds the **Bronze
      Observatory Gear Key**. Clue **Bronze Mirror & Sun-Spark Prism**. Melo says to visit Zenon.
  14. Optional: the **Bay Laurel Tree** and the **Statue of Urania** (a gag).

  *Zenon's Study*

  15. Back in the courtyard, take the hill path (far right). The study is **dark**, with **flickering lamps**.
      **Zenon starts by himself**, then his topics: *What was stolen from the Observatory?*, *Who do you think took it?*
      and **We'll be back soon!**. Ask both.
  16. Click **Zenon's Cluttered Desk**: clue **Three Owls Margin Sketch**. Talk to Zenon again: a new topic, *What is
      that sketch of three owls on your desk?*.
  17. Optional: the **Brass Celestial Sphere** (a gag with a whirr).

  *The Observatory Dome*

  18. Take the stairs. **Eudoxus starts by himself**, nervous. His topics: **Observatory Dome**, **Blue-green chalk**,
      **Who jammed the dome** and **We'll be back soon!**. A gold **Clue** button is above the box.
  19. **The contradiction.**
      - Click **Clue** and present **Reflected Sunbeam**: "Hmm…" and *"Um... that's interesting, but it doesn't explain
        the laugh in the ceiling!"*. Present another wrong clue: a different reaction.
      - Present **Bronze Mirror & Sun-Spark Prism**: **"Aha!"**. Eudoxus is cleared and gives the **Golden Scroll of the
        Muses**.
  20. Click the **Brass Star-Ring Table** empty-handed: Itaios suggests the Gear Key. Press **I**, click the **Gear Key**,
      then the table. *"Click! The Gear Key fits…"*, the key is used up, and **"Align the Sky Dome"** opens:
      - the dome on the left with three bronze rings around the North Star; the **Golden Scroll** on the right showing
        where the Great Bear, Lyra, Pegasus and Orion belong; "Rings aligned: 0 of 3" at the top;
      - hover a ring: the cursor names it. **Left-click** a ring to turn it one step, **right-click** (or **R**) to turn
        it back;
      - when a ring matches the scroll it gets a **gold rim**, a lyre chord plays, gold lines join its stars to the
        North Star, and it stops turning. Each ring has its own chord;
      - click **Ask Melo for Help**: the outer ring glides into place and locks;
      - press **Esc** (Leave), then click the **table** again (no key needed): Melo says *"Welcome back!"* and the rings
        are as you left them;
      - when all three are locked: **"The sky is aligned!"** and Melo's last remark. Click **Continue**.
  21. A beam of starlight shoots out to the old **Shrine of Pegasus**. Eudoxus runs off, and his figure leaves the Dome.
      The Golden Scroll has left the satchel.
  22. Optional: the **Constellation Wall Mural** (a story note, **Greek Constellations & Star-Charts**) and the **Squeaky
      Bronze Sighting Tube** (a gag).

  *The Starlight Overlook*

  23. Take the terrace door. **The partners talk by themselves**, looking out over Athens: three districts, three stolen
      owl treasures, and Melo's idea to go to **Mount Olympus**.
  24. Click the **Shrine of Pegasus**. Itaios reads the inscription, Melo's charm meets the starlight, and **Pegasus
      appears** (a wide checkerboard figure) with the Cloud-Bridge. A story note, **Pegasus, The Winged Steed**. His
      whinny is shown in italics with his name plate. Melo ends with *"Next stop: Mount Olympus!"*.
  25. **Chapter Complete.** A fanfare, and the banner: **"Chapter 3 Complete!"**, **"The Backwards Sundial & The Sky
      Dome"**, **"Clues found: 3 of 3"** (if you checked Zenon's desk), **"Stories found: 4 of 4"** (if you asked Thales
      what a philosopher is, asked Kleobulina about the Muses and read the Dome's mural), and **"Their next adventure:
      Chapter 4, Mount Olympus!"**, with two buttons.
      - Click **Keep exploring**. Click Pegasus: his whinny. Click the shrine: *"Hold on tight, partner!…"*. Press **H**:
        Melo is ready for Mount Olympus.
  26. **City Map:** press **M**. Only Chapter 3's rooms have pins (all six, if you visited the library).
  27. **Output panel:** only yellow `AssetLoader: missing …` lines, and **no red** (except the Chapter 1 lines of §13
      Q55, if you played Chapter 1).

  *Optional checks*

  28. **Chapters 1 and 2 still work:** play Stage 7's and Stage 8's steps. Chapter 2's banner now has the third button
      (step 1 above).
  29. **Saving:** in the middle of Chapter 3, go back to the title (Esc, **Title screen**) and click **Continue**: you
      are back in the same Chapter 3 room, with the same satchel and clues. A half-aligned dome keeps its rings.
  30. **Data check:** in a terminal, run `python3 tools/validate_data.py`. It ends with `0 error(s), 0 warning(s)`.
  31. **Each room on its own:** open any room in `scenes/rooms/ch3/` and press **F6**. It opens with no red errors and
      starts its arrival scene. `scenes/minigames/ConstellationDomeMiniGame.tscn` with **F6** starts the puzzle by
      itself.
  32. **Console:** press **F9**, then try `room ch3_observatory_dome`, `item item_gear_key`,
      `minigame ch3_constellation_dome`, `minigame solve` and `chapter`.

- [x] **Stage 10: Full Chapter 4, "The Court of Mount Olympus"** (the owner's QA'd script and JSON pack)
  - Built on Stage 9 (still waiting in its own pull request; this branch includes it). Chapters 1–3 play as before;
    their data and scenes are unchanged.
  - **Owner decisions in the request:**
    - Five Chapter 4 rooms in `scenes/rooms/ch4/`, each inheriting `BaseRoom.tscn`, on Mount Olympus.
    - The Olympian Crest Lock mini-game (`scenes/minigames/OlympianSymbolsMiniGame.tscn` +
      `src/minigames/OlympianSymbolsMiniGame.gd`): a round golden crest matching eight Olympians (Zeus, Hera, Athena,
      Hermes, Apollo, Hephaestus, Aphrodite and Poseidon) to their symbols, with chimes and **Ask Melo for Help**, which
      locks one pair into place.
    - The `data/ch4/` files filled in from the pack, and the whole script in `data/ch4/dialogue/`, word for word.
    - Chapter 3's Chapter Complete banner leads into `ch4_cloud_gates`.
  - **Delivered:**
    - **Five rooms**, drawn as blockouts in the Stage 1 style, among the clouds (§25 has the map and the hotspots):
      - the Cloud Gates (640 wide, scrolls), with Pegasus in his cloud stable, Hermes at his pass desk, the balcony
        overlook and the golden gates
      - Apollo's Terrace of Light & Music, with the high cloud-pillar (the tuning key glints on top), the floating music
        stand and the floating golden notes
      - Hephaestus's Sky-Forge, with a flickering furnace, the anvil, the Celestial Forge-Lens, Aphrodite's rose-petal
        mirror and the clockwork owl
      - Athena's Sanctuary of Wisdom, with the Olympian Crest Lock on the golden Crest Gate, the sacred owl on its column
        and the cloud-rim overlook of the Acropolis
      - the Grand Banquet Balcony, with Zeus and Hera at the banquet table and Eris in her purple glow
    - **The Olympian Crest Lock:**
      - a round golden crest on the left with eight sockets, each god's name on a plaque around it, and an olive wreath
        in the middle; the eight symbols wait on a parchment tray on the right;
      - pointing at a god shows what they look after ("The sea, earthquakes and horses"), pointing at a symbol names it;
      - drag a symbol onto a socket, or click it and then click a socket; a right click puts it back;
      - a right match locks with a golden bell, each match a note higher (`AudioManager.SOUND_CREST_CHIMES`), and
        sparkles; a wrong one shakes the socket, says "not quite", and the symbol goes back to the tray (no penalty);
      - **Ask Melo for Help** flies one symbol to its god and locks it, so eight presses always finish it;
      - Leave keeps the matched symbols (also in the save); everything is drawn in code, so it needs no art.
    - **Data:** `data/ch4/` `chapter.json`, `items.json`, `clues.json`, `suspects.json`, `myths.json`,
      `inspections.json`, `minigames.json`, `hints.json` and `rooms.json`:
      - 4 items, 3 clues, 5 suspects and 6 Myth & History entries;
      - the close-up `inspect_chaos_trinkets`, with a pixel stand-in picture in `PottersEyeOverlay.tscn`;
      - 5 hint objectives, the pack's own text;
      - 27 hotspots with their lines.
    - **Five conversations** (115 lines) from the script, listed in §25. New speakers in `data/ui/speakers.json`:
      Hermes, Apollo, Hephaestus, Aphrodite, Athena, Zeus, Hera and Eris.
    - **Chapter 3 → Chapter 4:** Chapter 3's banner now says "Their next case: Chapter 4, The Court of Mount Olympus!"
      and has **On to Chapter 4!**. It takes the partners to the Cloud Gates, leaving Chapter 3's satchel items behind.
      Chapter 4's own banner says "Their next adventure: Chapter 5, The Acropolis!" (`next_title`).
    - **Engine additions** (small, and every Stage 1–9 feature works as before):
      - `DialogueManager`: the line keys `open_inspection` and `open_minigame`, and the `overlay_requested` signal;
        `GameUI` opens the close-up or mini-game once the conversation has closed (§18).
      - `AudioManager.SOUND_CREST_CHIMES`: eight built-in bells while `sfx_crest_chime_1` … `_8` are missing (§8).
      - `MiniGame` and `tools/validate_data.py`: the new UI text keys and line keys.
  - **Choices made in this stage** (please confirm or change; see §13 Q66–Q75):
    - IDs are used as the pack gives them. Its five unprefixed flags got the `ch4_` prefix.
    - 18 connecting lines and a few labels were written where the script has none (§25 lists them).
    - Hermes's three topics about himself share a submenu. Apollo's Topic 3 plays when Melo brings back his key.
    - Hephaestus's forge-lens topic and Athena's Crest Gate topic open their overlay when the conversation closes.
    - The rooms are a straight path up the mountain, and each door opens at a story step and says why until then.
    - Five arrival cutscenes start when their room fades in (Hermes, Apollo, the forge, Athena and the banquet).
    - The Golden Tuning Key goes back to Apollo; the pass and the two seals stay as keepsakes. Eris leaves the balcony
      after the case.
    - **Never stuck:**
      - Every locked door or hotspot says what is missing.
      - Melo's hints cover every step.
      - The forge-lens and the Crest Lock in the room reopen the close-up and the puzzle.
      - Ask Melo for Help can finish the Crest Lock.
      - The Clue button is there from the banquet's first menu, and a wrong clue costs nothing.
  - **How it was verified (honest note):** **this stage has not been run in Godot.** Running Godot was not possible in
    this session, so the owner's F5 below is its first live run.
    - `python3 tools/validate_data.py`: **80 files, 0 errors, 0 warnings**. That covers every ID, flag, item, clue, node
      and line ID, the new `open_inspection` / `open_minigame` keys, and each room scene's hotspots.
    - Every new and changed `.gd` file parses with a GDScript parser (gdtoolkit), and the Godot 4.3 APIs they use were
      checked by reading.
    - A script drew each room from its `.tscn` file with its hotspots, walk markers, entry markers, floor outline and
      obstacles over it, and every picture was checked by eye. The crest and the forge-lens stand-in were drawn and
      checked the same way.
    - Every Chapter 4 conversation line was measured against the DialogueBox with the font metrics Stage 9 measured in
      Godot. Long script speeches were split at sentence ends into two lines by the same speaker, word for word. No line
      should be too long; if a red "too long" error appears, the line still plays.
    - The whole chain in §25 was checked by reading the data: every step can be reached, and every locked thing says why.
    - Chapters 1–3: their data, scenes and the engine paths they use are unchanged (`git diff` on Stage 9's files).
    - **Not yet tried:** everything in a real window, listening by ear, Windows, macOS, gamepads and an exported build.

  **Manual test: about 30 minutes. Open the project in Godot 4.3+ and press F5.**

  > The quickest way in is the console: start a **New Adventure**, press **F9** and type `room ch3_starlight_overlook`.
  > Click through the Overlook's opening scene, press **F9** again and type `chapter`: Chapter 3's banner opens. (Or
  > finish Chapter 3 as in Stage 9.) Press **H** at any time: Melo's hint names the next step. Every room is a blockout
  > with checkerboard figures; that is expected until the art exists.

  *Chapter 3 leads on*

  1. **The banner.** Chapter 3's banner says **"Their next case: Chapter 4, The Court of Mount Olympus!"**, with three
     buttons: **Keep exploring**, **On to Chapter 4!** in the middle, and **Play again**.
  2. Click **On to Chapter 4!**. The screen fades into the **Cloud Gates**, and the satchel is empty.

  *The Cloud Gates*

  3. **Hermes starts by himself.** Itaios marvels at Mount Olympus, and Hermes zips in. Then his menu: **The cursed Herma
     in the Agora**, **About Hermes & the Olympians...**, **May we have a Visitor's Pass?** and **We'll be back soon!**.
     - **About Hermes & the Olympians...** opens *Are those really your famous winged sandals?* (a story note, **Hermes
       & His Winged Sandals**), *Did you really invent the lyre as a baby?*, *Why do the Olympians seem so... human?*
       (a story note, **How Ancient Greeks Viewed the Olympians**) and *Back to the case.*
  4. Click the **golden gates** (far right, the room scrolls): Itaios says they need Hermes's permission.
  5. Talk to Hermes and pick **May we have a Visitor's Pass?**: **Hermes's Winged Visitor Pass** goes into the satchel.
  6. Optional: **Pegasus** in his stable (far left; a wide checkerboard figure) and the **Cloud Balcony Overlook**.

  *Apollo's Terrace*

  7. Go through the golden gates. **Apollo starts by himself**, complaining about his flat lyre. His menu: **Did you
     curse the sundial and the scrolls?**, **Why is your lyre out of tune?** and **We'll be back soon!**.
  8. Click the **High Cloud-Pillar** (top left): Melo wants to ask Apollo about his lyre first. Click the **door to the
     forge** (right): Melo says to help Apollo first.
  9. Ask Apollo **Why is your lyre out of tune?**. He tells of the purple-gold sparks, and the conversation closes.
  10. **Send Melo.** Hover the pillar: **Send Melo to High Cloud-Pillar**. Melo flies up in sparkles, takes the **Golden
      Tuning Key**, flies back, and the conversation opens by itself: *"Catch, Lord Apollo!"*. Apollo names **Eris**, the
      key leaves the satchel, and **Apollo's Laurel Harmony Seal** goes in.
  11. Back at his menu, the lyre topic is gone and **Tell us the full story of Eris and the Trojan War!** is there (a
      story note, **Eris's Golden Apple & The Trojan Horse**).
  12. Optional: the **Floating Music Stand** and the **Floating Golden Notes** (a gag with a sound).

  *Hephaestus's Sky-Forge*

  13. Take the right-hand door. The furnace **flickers**. **Hephaestus and Aphrodite start by themselves**, arguing.
      Their menu: **Will you look through your forge-lens with us?**, **How did you two end up married?** (a story note,
      **Hephaestus & Aphrodite**), **Did you build self-moving bronze statues?** and **We'll be back soon!**.
  14. Click the **door to the sanctuary** (right): Itaios wants to find the hidden maker's mark first.
  15. **Potter's Eye.** Pick **Will you look through your forge-lens with us?**. When the conversation closes, the
      close-up opens by itself: the Echo-Pebble and the Sun-Spark Prism under the lens. Click the **tiny golden apple**:
      clue **Eris's Golden Apple Crest**, and Aphrodite and Hephaestus react. Close the close-up.
      - (Esc before finding it? Click the **Celestial Forge-Lens** in the room: the close-up opens again.)
  16. Optional: **Aphrodite's Floating Rose-Petal Mirror** and the **Clockwork Bronze Owl** (gags with sounds).

  *Athena's Sanctuary*

  17. Take the right-hand door. **Athena starts by herself.** Her menu: **What is the thief trying to unlock?** (clue
      **Athena's Vault of Wisdom**), **Are you the mastermind behind the Trojan Horse?** (a story note, **Athena: Wisdom,
      Strategy & Craft**), **How do we get past that golden gate?** and **We'll be back soon!**.
  18. Click the **Crest Lock** on the gate (right): Melo wants to ask Athena first. The gate itself: it won't budge.
  19. **The Crest Lock.** Ask **How do we get past that golden gate?**. When the conversation closes,
      **"The Olympian Crest Lock"** opens:
      - the golden crest on the left with eight empty sockets and the gods' names; eight symbols on the tray on the
        right; "Symbols matched: 0 of 8" at the top;
      - point at **Poseidon**: "The sea, earthquakes and horses." shows in the box. Point at the trident: its name;
      - drag the **Trident** onto Poseidon: a bell, sparkles, and it locks. Click the **Owl**, then click **Zeus**: the
        socket shakes, a gentle remark, and the owl goes back to the tray;
      - click **Ask Melo for Help**: a symbol flies to its god and locks;
      - press **Esc** (Leave), then click the **Crest Lock** in the room: Melo says *"Welcome back!"* and the matched
        symbols are still there;
      - match all eight (each bell a note higher): **"The Crest Gate is open!"**. Click **Continue**.
  20. Athena gives **Athena's Olive-Leaf Seal**. In the room, the lock is gone from the gate.
  21. Optional: **Athena's Sacred Owl** (a gag with a hoot) and the **Cloud-Rim Overlook**.

  *The Grand Banquet Balcony*

  22. Go through the **Crest Gate**. **Zeus, Hera and Eris start by themselves**: Eris says the partners have no proof.
      The menu: **Lord Zeus, what do you rule over?** (a story note, **Zeus, Hera & Xenia (Hospitality)**), **Lady Hera,
      what is your royal emblem?** and **We'll be back soon!**. A gold **Clue** button is above the box.
  23. **The contradiction.**
      - Click **Clue** and present **Athena's Vault of Wisdom**: "Hmm…" and *"Ha! Is that your proof?…"*. Present
        another wrong clue: a different reaction.
      - Present **Eris's Golden Apple Crest**: **"Aha!"**. Eris confesses and lets slip that the cloaked thief is the
        Head Astronomer, **Zenon** (clue **Zenon Is the Cloaked Thief**), and Hera sets her to scrubbing Olympus's pillars.
        **Her figure leaves the balcony.** Melo ends with *"Next stop:
        The Acropolis!"*.
  24. **Chapter Complete.** A fanfare, and the banner: **"Chapter 4 Complete!"**, **"The Court of Mount Olympus"**,
      **"Clues found: 3 of 3"** (if you asked Athena about the vault), **"Stories found: 6 of 6"** (if you found every
      story note above), and **"Their next adventure: Chapter 5, The Acropolis!"**, with two buttons.
      - Click **Keep exploring**. Talk to Zeus or Hera: Zeus sends the partners back to
        Athens again. Press **H**: Melo is ready for the
        Acropolis.
  25. **City Map:** press **M**. Only Chapter 4's five rooms have pins, in the Mount Olympus corner of the map.
  26. **Output panel:** only yellow `AssetLoader: missing …` lines, and **no red** (except the Chapter 1 lines of §13
      Q55, if you played Chapter 1).

  *Optional checks*

  27. **Chapters 1–3 still work:** play Stage 7's, 8's and 9's steps. Chapter 3's banner now has the third button
      (step 1 above).
  28. **Saving:** in the middle of Chapter 4, go back to the title (Esc, **Title screen**) and click **Continue**: you
      are back in the same Chapter 4 room, with the same satchel and clues. A half-done Crest Lock keeps its symbols.
  29. **Data check:** in a terminal, run `python3 tools/validate_data.py`. It ends with `0 error(s), 0 warning(s)`.
  30. **Each room on its own:** open any room in `scenes/rooms/ch4/` and press **F6**. It opens with no red errors and
      starts its arrival scene. `scenes/minigames/OlympianSymbolsMiniGame.tscn` with **F6** starts the puzzle by itself.
  31. **Console:** press **F9**, then try `room ch4_athena_sanctuary`, `item item_winged_pass`,
      `inspect inspect_chaos_trinkets`, `minigame ch4_olympian_symbols`, `minigame solve` and `chapter`.

- [x] **Stage 11: Full Chapter 5, "The Acropolis & The Great Panathenaea", and the game's ending** (the owner's QA'd
  script and JSON pack)
  - Built on Stage 10 (Stages 9 and 10 are still waiting in their own pull requests; this branch includes them).
    Chapters 1–4 play as before; their data and scenes are unchanged.
  - **Owner decisions in the request:**
    - Four Chapter 5 rooms in `scenes/rooms/ch5/`, each inheriting `BaseRoom.tscn`, on the Acropolis.
    - The Three Owls Harmony Lock (`scenes/minigames/AcropolisVaultMiniGame.tscn` +
      `src/minigames/AcropolisVaultMiniGame.gd`): the Grand Panathenaic Amphora (Craft), the Silver Owl Coin Stamp
      (Civic Trust) and the Bronze Astrolabe (Knowledge) into their niches, the olive-leaf ring turned into line, and
      Athena's Olive-Leaf Seal in the centre, with **Ask Melo for Help**, which snaps one piece into place.
    - The `data/ch5/` files filled in from the pack, and the whole script in `data/ch5/dialogue/`, word for word.
    - Chapter 4's Chapter Complete banner leads into `ch5_propylaea`.
    - The sunrise ends with the Final Curtain Call, a warm sunrise fade and **THE END** with **Return to Title**, and
      **no credits roll**.
  - **Delivered:**
    - **Four rooms**, drawn as blockouts in the Stage 1 style (§26 has the map and the hotspots):
      - the Propylaea (640 wide, scrolls), in pre-dawn twilight, with Pegasus, Guard Hector and his squad, the marble
        gateway, the stairs and a flickering bronze torch
      - the Erechtheion & Sacred Olive Tree (640 wide, scrolls), with two escort guards, the tree, the hollow paving
        slab, the Porch of the Caryatids and its high cornice, and Poseidon's three rock hollows
      - the Parthenon Vault of Wisdom, underground and torch-lit, with Zenon, the escort guards, the Harmony Lock on the
        back wall and, once it is solved, the scrolls and the glowing olive seeds
      - the Parthenon Sunrise (880 wide, scrolls), the Great Panathenaea: Mother, Meidias, Exekias, Hector, Eleni,
        Sarpedon, Kallias, Philon and Argos, Kleon and his klepsydra, Thales, Kleobulina and Eudoxus in a row, and the
        Sunlit Acropolis Overlook at the far right
    - **The Three Owls Harmony Lock** (§20):
      - a round stone lock on the left with three niches (Craft, Civic Trust, Knowledge) on plaques, the olive-leaf ring
        around them and an owl-marked centre; the three relics and Athena's seal wait on a parchment tray on the right,
        with a box that explains what is pointed at;
      - drag a relic onto a niche, or click it and then click a niche; a right click puts it back. A wrong niche shakes,
        says "not quite" and sends the relic back (no penalty);
      - a left click on the ring turns it one step clockwise, a right click (or **R**) turns it back; lined up, it locks
        with a chord;
      - the seal goes in the centre **last**; earlier, Melo says "Not yet!";
      - **Ask Melo for Help** places one piece per press (the amphora, the coin stamp, the astrolabe, the ring, then the
        seal), so five presses always finish it;
      - the vault trembles by one pixel and a little dust falls until it is solved, more gently as pieces go in;
      - Leave keeps the pieces (also in the save); everything is drawn in code, so it needs no art.
    - **THE END** (`scenes/ui/TheEnd.tscn` + `src/ui/TheEnd.gd`, layer 40, §20): the room fades to warm sunrise gold,
      then a sunrise over the Acropolis with "THE END", Itaios and Melo side by side in identical portrait frames, and
      one button, **Return to Title**. No credits. Its picture is `art/backgrounds/bg_the_end.png`, painted in code
      while it is missing; its text is `data/ui/the_end.json`.
    - **Data:** `data/ch5/` `chapter.json`, `items.json`, `clues.json`, `suspects.json`, `myths.json`,
      `inspections.json`, `minigames.json`, `hints.json` and `rooms.json`:
      - 1 item, 1 clue, 1 suspect and 2 Myth & History entries;
      - the close-up `inspect_zenon_note`, with a pixel stand-in picture in `PottersEyeOverlay.tscn`;
      - 7 hint objectives (the pack's 4, plus 3 for going down to the vault, up to the sunrise and the Curtain Call);
      - 33 hotspots with their lines.
    - **Fifteen conversations** (72 lines) from the script, listed in §26. New speakers in `data/ui/speakers.json`:
      the Escort Guard and the Guards.
    - **Chapter 4 → Chapter 5:** Chapter 4's banner now says "Their next case: Chapter 5, The Acropolis & The Great
      Panathenaea!" and has **On to Chapter 5!**. It takes the partners to the Propylaea with **Athena's Olive-Leaf Seal**
      still in the satchel (`start_items`), leaving Chapter 4's other items behind. Chapter 5 is the last chapter
      (`finale`), so it shows THE END instead of a Chapter Complete banner.
    - **Engine additions** (small, and every Stage 1–10 feature works as before):
      - `chapter.json`'s `finale` and `start_items` (`GameData`); `GameUI` keeps or gives the start items when **On to
        Chapter N!** is pressed, and in the finale chapter shows THE END instead of the banner (also for the console's
        `chapter`).
      - `DialogueManager`: the line key `open_ending` (`OVERLAY_ENDING`); `GameUI.show_the_end()` opens THE END once the
        conversation has closed (§18).
      - `MiniGame` and `tools/validate_data.py`: the new UI text keys, `finale`, `start_items`, `open_ending` and
        `data/ui/the_end.json`.
  - **Choices made in this stage** (please confirm or change; see §13 Q76–Q86):
    - IDs are used as the pack gives them. Its four unprefixed flags got the `ch5_` prefix, and its suspect is
      `zenon_mastermind`, because `zenon` is Chapter 3's.
    - 34 connecting lines and a few labels were written where the script has none (§26 lists them).
    - The seal carries over from Chapter 4 and is used up by the Harmony Lock. Zenon's Chalk Note is a keepsake.
    - The rooms are a straight climb, and each way opens at a story step.
    - Three arrival cutscenes start when their room fades in (Hector, the Erechtheion and Zenon).
    - Zenon's three bluffs go in the script's order, and "Melo, what should we show him?" adds the clue she names if it
      is missing.
    - Every friend at the sunrise is a short conversation; the Curtain Call can be played at any time there.
    - **Never stuck:**
      - Every locked door or hotspot says what is missing, or stays hidden until it opens.
      - Melo's hints cover every step.
      - The Harmony Lock on the vault wall reopens the puzzle, and Ask Melo for Help can finish it.
      - Zenon's Clue button is there from his first bluff, a wrong clue costs nothing, and Melo names the right one.
      - Hector gives the seal back if it is somehow missing.
  - **How it was verified:** this stage **ran in the official Godot 4.3 build** (Linux, GL Compatibility on a virtual
    display), with real input to the game's own functions:
    - `python3 tools/validate_data.py`: **105 files, 0 errors, 0 warnings**.
    - A scripted playthrough from Chapter 4's banner to THE END and back to the title. **All 91 checks passed**,
      including:
      - Chapter 4's banner offering Chapter 5, and **On to Chapter 5!** landing at the Propylaea with only the seal in
        the satchel;
      - Hector's arrival, Pegasus leaving, the seal used on Hector (by the choice and from the satchel), the escort
        guards going ahead, the stairs opening, and both optional hotspots and their story note;
      - the Erechtheion's arrival, the tree locked before Driada Sense, the roots found, the slate close-up and its
        clue, the chalk note, the Caryatids' story, the cornice and the hidden stairs;
      - Zenon's arrival, a wrong clue, a bluff-2 clue presented too early, the three bluffs broken in order and the
        confession;
      - the Harmony Lock opening after the conversation, the seal used up, the gift's follow-up, Zenon and the guards
        leaving, and the stairs up;
      - all 13 friends at the sunrise, the Curtain Call setting `ch5_complete`, **no** chapter banner, THE END opening
        and revealing, and **Return to Title** reaching the title screen.
    - The Harmony Lock on its own. **All 20 checks passed**: the start, the hover labels with real mouse movement, a
      wrong niche, the seal too early, both ring directions, the ring locking and staying locked, the saved progress
      going through SaveManager's encode and decode and back, Melo's help order, the seal, and `minigame solve`.
    - Every Chapter 5 conversation line (72) and, for the first time in Godot, every Chapter 4 line (115) was measured
      in the real DialogueBox: **all fit** (the fullest uses 82% of the box).
    - Each room was screenshotted with its hotspots and walk markers drawn over it, and checked by eye; so were the
      lock, the close-up stand-in and THE END.
    - All 36 scenes (every room of Chapters 1–5, the five mini-games, THE END, GameUI, the title screen and
      Diagnostics) run on their own (F6) with no red errors. The two new scripts have no GDScript warnings with Godot's
      default warnings raised to errors.
    - **Not yet tried:** Chapter 4's rooms played through (Stage 10's steps), listening by ear (the test machine has no
      sound card), Windows, macOS, gamepads and an exported build.

  **Manual test: about 30 minutes. Open the project in Godot 4.3+ and press F5.**

  > The quickest way in is the console: start a **New Adventure**, press **F9** and type `room ch4_banquet_balcony`.
  > Click through the banquet's opening scene, press **F9** again and type `chapter`: Chapter 4's banner opens. (Or
  > finish Chapter 4 as in Stage 10.) Press **H** at any time: Melo's hint names the next step. Every room is a blockout
  > with checkerboard figures; that is expected until the art exists.

  *Chapter 4 leads on*

  1. **The banner.** Chapter 4's banner says **"Their next case: Chapter 5, The Acropolis & The Great Panathenaea!"**,
     with three buttons: **Keep exploring**, **On to Chapter 5!** in the middle, and **Play again**.
  2. Click **On to Chapter 5!**. The screen fades into **the Propylaea** in pre-dawn twilight. Press **I**: the satchel
     holds only **Athena's Olive-Leaf Seal** (even if you came by the console).

  *The Propylaea*

  3. **Hector starts by himself.** Itaios thanks Pegasus, and the wide checkerboard figure on the far left (Pegasus)
     disappears. Melo spots Hector's squad, Hector shouts *"Halt!"*, Itaios names Zenon, and Hector will not believe a
     hunch. *Efcharisto* is in blue italics, followed by *(thank you)*. Then the menu: **Show him Athena's Olive-Leaf
     Seal.** and **We'll be back soon!**. Pick **We'll be back soon!** for now.
  4. Click the **stairs** behind the guards (middle): Itaios says Hector's guards won't let anyone up without proof.
  5. Optional: the **Towering Marble Gateway** above the stairs (a story note, **The Acropolis & The Delian League**) and
     the **Flickering Bronze Torch** (a gag: it hops, a placeholder sound plays, and Melo is chilly).
  6. **The seal.** Press **I**, click **Athena's Olive-Leaf Seal**, then click **Hector**. (Talking to him and picking
     **Show him Athena's Olive-Leaf Seal.** does the same.) Itaios explains about Eris, the **Guards** cry *"A true seal of
     Athena! It's glowing!"*, Hector sends an escort, and Melo says *"Bravo, bronze-boots!"*. The two guards beside Hector
     disappear (they go ahead), and the seal stays in the satchel.
  7. Click the **stairs**: the Erechtheion.

  *The Erechtheion & Sacred Olive Tree*

  8. **The partners start by themselves.** Melo feels the Sacred Olive Tree, Itaios talks about the empty Acropolis and
     the allies' "gifts", Melo teases him about the Delian League, they spot blue-green chalk, an **Escort Guard** wonders
     where Zenon went, and Melo wants to use her Driada Sense.
  9. Click the **Sacred Olive Tree** (left of middle): Melo asks you to press **Tab**.
  10. **Driada Sense.** Press **Tab**. When the ring of leaves reaches the tree, Melo says *"Aha! Look where the roots
      point…"*, and a **hollow marble slab** and **Zenon's dropped slate note** appear by the roots.
  11. Click the **Hollow Marble Slab**: it won't budge, and Itaios says there must be a latch. Click the **High Marble
      Cornice** above the stone maidens (right): Melo does not know what to look for yet.
  12. **Potter's Eye.** Click **Zenon's Dropped Slate Note** (the cursor says **Inspect**). The close-up shows a chalk
      slate: three owls, the Caryatid porch with six maidens, and a **gold owl-latch circled in chalk** above them. Click
      the circled latch: clue **Hidden Caryatid Owl-Latch**. Close the close-up.
  13. Where the slate lay, **Zenon's Chalk Note** can now be picked up: it goes into the satchel (*"The Archons will want
      to see this!"*).
  14. **Send Melo.** Hover the cornice: **Send Melo to High Marble Cornice**. Click it. Melo flies up in sparkles, flips
      the latch and comes back: *"Opa! Secret passage, unlocked!"*. The slab is gone, and **hidden stairs** lead down.
  15. Optional: the **Porch of the Caryatids** (a story note, **The Erechtheion & Porch of the Caryatids**) and the
      **Three Rock Hollows** (far right: Poseidon's trident, and Melo's *"team olive tree wins every time"*).
  16. Click the **hidden stairs**: the vault.

  *The Parthenon Vault of Wisdom*

  17. **Zenon starts by himself.** The Escort Guard shouts *"Halt, Citizen Zenon!"*, Zenon pretends he was rescuing the
      relics, and the partners accuse him. Zenon's first bluff: *"Absurd! I am the Head Astronomer!…"*. A gold **Clue**
      button is above the box, with two choices: **Melo, what should we show him?** and **We need a moment to think.**.
  18. Optional: pick **We need a moment to think.** and click the **Harmony Lock** on the back wall: Melo wants the truth
      from Zenon first. Click Zenon again: he repeats his first bluff.
  19. **Three bluffs.**
      - Click **Clue** and present **Hidden Caryatid Owl-Latch**: "Hmm…" and *"Ha! A pretty little clue, but it proves
        nothing…"*. Present **Three Owls Margin Sketch** now: also "Hmm…", because it answers a later bluff.
      - Present **Tall Cloaked Buyer** (or **Blue-Green Chalk at the Mint**): **"Aha!"**, Itaios answers, and Zenon tries
        his second bluff, blaming Eudoxus.
      - Present **Three Owls Margin Sketch**: **"Aha!"**, and Zenon's third bluff blames the gods.
      - Present **Eris's Golden Apple Crest**: **"Aha!"**, Melo answers, Zenon confesses, the gears jam, and Itaios says
        *"Don't panic!…"*.
      - (Missing one of those clues? **Melo, what should we show him?** names it and adds it to the Scroll.)
  20. **The Three Owls Harmony Lock.** When the conversation closes, the lock opens by itself:
      - on the left a round stone lock with three empty niches (**Craft**, **Civic Trust**, **Knowledge**), the olive-leaf
        ring around them and an empty centre; on the right a tray with the **Bronze Astrolabe**, the **Grand Panathenaic
        Amphora**, the **Silver Owl Coin Stamp** and, below them, **Athena's seal**; "Lock pieces: 0 of 5" at the top.
        Every so often the picture trembles a little and dust falls;
      - point at a niche: its gift shows in the box. Point at a relic: its name;
      - drag the **astrolabe** onto **Craft**: the niche shakes, a gentle remark, and it goes back to the tray;
      - click the **seal**, then the centre: Melo says *"Not yet!…"*;
      - drag the **amphora** onto **Craft**: a bell, sparkles, and it locks;
      - **left-click** the olive-leaf ring to turn it a step, **right-click** (or **R**) to turn it back. When it lines
        up, a chord plays and it locks;
      - click **Ask Melo for Help**: a relic flies to its niche;
      - press **Esc** (Leave), then click the **Harmony Lock** on the vault wall: Melo says *"Welcome back!"* and the
        pieces are as you left them;
      - with every relic and the ring in place, put the **seal** in the centre: a high bell, **"The vault is in
        harmony!"**, and Melo's last remark. Click **Continue**.
  21. **The gift.** Zenon cannot believe the treasure is scrolls and **olive seeds**, Itaios answers him, and the Escort
      Guard leads him away: **Zenon and both guards disappear**, and the seal has left the satchel. The scrolls and
      seeds now glow in the vault (click them: Melo's line). The stairs on the left now lead **up**.

  *The Parthenon Sunrise*

  22. Climb the stairs: **the Great Panathenaea at sunrise**. The room scrolls; your friends stand in a row.
  23. **Reunions.** Click each friend: their line opens in the dialogue box. **Mother**, **Meidias** (his sandals),
      **Exekias**, **Guard Hector** (a honey cake for Melo), **Eleni** and **Sarpedon** (both answer), **Kallias**,
      **Philon** (or **Argos**), **Kleon** (he booms until his *klepsydra* runs dry) and **Thales**, **Kleobulina** or
      **Eudoxus** (Kleobulina and Thales answer).
  24. Press **H** three times: Melo's third hint names the Sunlit Acropolis Overlook. Press **M**: the four Chapter 5 pins
      sit on the Acropolis hill at the bottom of the map.
  25. **The Final Curtain Call.** Walk to the far right and click the **Sunlit Acropolis Overlook**. Itaios and Melo
      look back on the case and ahead to new mysteries; Melo ends with *"Count on it, partner! Pame!"*.
      - **No chapter banner** appears. The room fades to warm gold, a chime plays, and **THE END** appears: a painted
        sunrise over the Acropolis, "THE END" in gold, Itaios and Melo side by side in identical frames, and one button,
        **Return to Title**. There are no credits.
      - A click or Space during the fade shows it at once. Esc does nothing here.
  26. Click **Return to Title**: the title screen. Click **Continue**: you are back at the festival, and the friends and
      the Curtain Call (and THE END) can be played again.
  27. **Output panel:** only yellow `AssetLoader: missing …` lines, and **no red** (except the Chapter 1 lines of §13
      Q55, if you played Chapter 1).

  *Optional checks*

  28. **Chapters 1–4 still work:** play Stage 7's to 10's steps. Chapter 4's banner now has the third button (step 1
      above).
  29. **Saving:** in the middle of Chapter 5, go back to the title (Esc, **Title screen**) and click **Continue**: you
      are back in the same Chapter 5 room, with the same satchel and clues. A half-done Harmony Lock keeps its pieces.
  30. **Data check:** in a terminal, run `python3 tools/validate_data.py`. It ends with `0 error(s), 0 warning(s)`.
  31. **Each room on its own:** open any room in `scenes/rooms/ch5/` and press **F6**. It opens with no red errors, and
      the Propylaea, the Erechtheion and the vault start their arrival scene.
      `scenes/minigames/AcropolisVaultMiniGame.tscn` with **F6** starts the puzzle by itself.
  32. **Console:** press **F9**, then try `room ch5_parthenon_vault`, `item item_athena_seal`,
      `inspect inspect_zenon_note`, `minigame ch5_three_owls_lock`, `minigame solve` and `chapter` (in Chapter 5 it shows
      THE END).

- [x] **Stage 12: Art integration** (the owner's 77 generated pictures, wired into every room, character, portrait,
  item, close-up, flashback and mini-game)
  - Built on Stage 11. No data text, conversation or story step changed; only where things stand in the rooms and the
    hidden spots of the five close-ups moved, to match the art.
  - **Owner decisions in the request:**
    - Map every PNG in `raw_gpt_assets/` to the paths the game loads, crisp (Nearest, no mipmaps), with flat
      backgrounds removed from sprites, portraits and items.
    - Slice sprite sheets into animations; give single poses procedural motion (breathing, a walking bounce with
      flipping, Melo's float).
    - Replace the placeholders everywhere, check that no path is broken, and remove `raw_gpt_assets/`.
  - **Where this differs from the request** (the LOCKED rules win, and the owner was told):
    - The files go in `art/`, not `assets/` (§4), and mini-game pictures in `art/backgrounds/mg_<id>.png` (§5); there
      is no `minigames/` art folder.
    - No `SpriteFrames` `.tres` files: art may not be an `ext_resource` (§7). Animations are built at run time by
      `CharacterSprite` from the PNG strips, as before.
    - The pack has **no multi-frame sheets**: each character sheet holds one still pose per character. So nothing was
      sliced into animation frames, and every character got procedural motion (§27, §13 Q94).
  - **Delivered:**
    - **`tools/import_raw_art.py`** (Python 3, Pillow and NumPy; OpenCV for the partners' sprites): turns the raw folder
      into the **153 files** now in `art/` (§27 has the full map). It removes only the background colour connected to
      the picture's edge (so white clothes stay white), shrinks each figure with a filtered resize to its in-game size,
      and makes every edge fully opaque or fully clear, so nothing is scaled at run time and Nearest filtering stays crisp.
      - 27 room paintings and the title picture (480×270, as they are);
      - 26 character sprites (`<id>_idle.png`, one still pose each, feet on the bottom row);
      - 38 portraits (64×64): all six expressions for Itaios and Melo, `_neutral` for 26 other speakers;
      - 35 item and clue icons (24×24, with a 1 px dark outline);
      - 5 close-ups (256×192), 3 flashback panels (320×180) and 5 mini-game pictures;
      - 4 HUD buttons (16×16), the UI kit and the store capsule;
      - 5 painted props for story changes in a room (below).
    - **All 27 rooms re-laid** to their painting (§13 Q87): the floor outline and obstacles, every hotspot's shape and
      walk marker, the entry markers, the depth lines and every NPC. Two NPC nodes were added for Argos (the Stoa Poikile
      and the sunrise), where only a hotspot stood.
    - **`ArtProp`** (`src/core/ArtProp.gd`): a small painted picture drawn over a room painting while a flag condition
      holds, for story changes the painting cannot show (§27). Five rooms use one: the satchel gone from under the stool,
      the chicken decoy on the workbench, the open grate and pipe in the Fountain House, the tuning key gone from Apollo's
      pillar, and the hidden stairs in the Erechtheion.
    - **Procedural motion** (`CharacterSprite`): single-frame art breathes (the upper body rises 1 px every few seconds,
      each character at its own pace), nods while its own conversation line types, and bobs a pixel per step while
      walking or flying. Itaios and Melo walk and fly with their idle pose while their strips are missing. Melo's float,
      the flipping and the depth scale are unchanged. Every move is in whole pixels.
    - **Portraits:** a speaker with only a `_neutral` portrait uses it for every expression (`PortraitFrame`), instead
      of a checkerboard.
    - **Mini-games** use their painted parts when the picture exists, and draw themselves in code when it does not
      (`MiniGame.load_art()` and `art_region()`, §20): the decoy amphora's shards, the terracotta pipe tiles (with a warm
      glow along the echo), the painted Sky Dome fading in once aligned, the eight Olympian medallions, and the vault's
      relics, seal and painted lock fading in once in harmony.
    - **Close-ups:** the hidden spots in `data/ch1`–`ch5/inspections.json` moved onto the painted details.
    - **Import settings:** `project.godot` gains `[importer_defaults]` for textures (Lossless, no mipmaps, no VRAM
      compression for 3D), and every `.import` file in `art/` says the same (§3).
    - **`tools/validate_data.py`:** NPC idle art and the partners' idle art are now expected (`--assets`); a portrait
      expression may fall back to `_neutral`; walk and fly strips are optional; `ArtProp` paths and flags are checked.
    - **Removed:** `raw_gpt_assets/` (its pictures are in `art/`; the tool can make them again from a copy).
  - **Choices made in this stage** (please confirm or change; see §13 Q87–Q95):
    - The rooms follow their 480-wide paintings, and the sunrise crowd stands in two rows.
    - Painted items that are taken but cannot be covered cleanly stay in the picture.
    - Stand-ins are made from other art for what the pack lacks (§27 lists them).
    - Adults are drawn a head taller than the partners; each NPC's `frame_size` is its sprite's size.
    - The UI kit's panels are imported but not used; the store capsule is kept in `art/ui/`.
  - **How it was verified:** this stage **ran in the official Godot 4.3 build** (Linux, GL Compatibility on a virtual
    display), with the art imported by Godot itself:
    - `python3 tools/validate_data.py`: **105 files, 0 errors, 0 warnings**. With `--assets`, the only missing pictures
      are the `shoppers` portrait and the 11 achievement pictures (and the sounds and voices, as before).
    - Every one of the 27 rooms was screenshotted and checked by eye: the painting, the partners and the NPCs standing
      on the painted floor at a believable size, with hotspots and walk markers drawn over it.
    - Each painted prop was shown with its flag off and on; Itaios walked left and right; a conversation showed both
      portrait frames; the satchel and the Scroll showed their icons; the forged-shard close-up and the flashback
      opened; every mini-game was shown unsolved and solved; the Chapter Complete banner, THE END and the title screen
      showed their portraits and pictures. **No script errors.**
    - With `art/` moved out of the project, the 27 rooms and the 5 mini-games were shown again: the blockouts and
      code-drawn puzzles came back, with no errors.
    - **Not yet tried:** each chapter played from start to finish with the new room layouts, Windows, macOS, Retina
      screens and an exported build.

  **Manual test: about 20 minutes. Open the project in Godot 4.3+ and let it import (the first time takes a minute), then
  press F5.**

  > Most steps use the console (**F9**) to jump around. Type a command and press Enter; F9 closes it again.

  *Title and the first room*

  1. **The title screen** shows the painted evening picture, and **Itaios and Melo** stand beside the menu (Melo bobs).
  2. Click **New Adventure**, type a name and click **Start!**. **Itaios's House** is a painting, not a blockout.
     Mother, Itaios and Melo are painted figures; nobody is a checkerboard.
  3. **Mother's conversation** shows painted portraits in both frames. While Mother's line types, her figure in the room
     nods a little; when Itaios or Melo speak, their face changes with the line (happy, surprised…). Every other speaker
     keeps one face.
  4. **Breathing:** after the conversation, watch Mother and the partners for a few seconds. Each one's upper body rises
     by one pixel now and then, at a different pace. Melo also floats up and down.
  5. **Walking:** click the floor left and right. Itaios turns to face the way he walks, bobs a pixel per step, and is
     smaller near the back. Melo follows.
  6. The top-left map and Scroll buttons, the Melo button and the gear are painted icons now.
  7. Press **Tab**, then click the **Satchel** under the stool: it disappears from the painting (a painted patch).
     Fetch the apron with Melo: it goes into the satchel (press **I**: painted icons), but the apron stays painted on the
     rafter (§13 Q88).

  *A tour of the rooms*

  8. Press **F9** and type `room ch1_workshop`, then `room ch2_agora_square`, `room ch3_sundial_courtyard`,
     `room ch4_cloud_gates`, `room ch5_panathenaea_sunrise` (or click names in the **Rooms** tab). Each room is its
     painting, one screen wide, with its NPCs on the floor. Pegasus at the Cloud Gates is a big winged horse; Argos the
     dog stands at the sunrise. Press **Tab** in each: the outlines sit on the painted things.
  9. **Painted props:** in the console, go to the room, then type the flag:
     - `room ch1_workshop`, then `flag ch1_vase_rebuilt true`: the chicken decoy appears on the workbench.
     - `room ch2_fountain_house`, then `flag ch2_pipes_solved true`: the grate opens on a clay pipe.
     - `room ch4_apollo_terrace`, then `flag ch4_got_tuning_key true`: the key on the pillar is gone.
     - `room ch5_erechtheion`, then `flag ch5_vault_stairs_open true`: stairs appear by the olive tree.
     `unflag <name>` puts each back.

  *Close-ups, the flashback and the puzzles*

  10. `inspect inspect_forged_shard`: the painted shard. Click the **stamp in the middle**: it is found. Try
      `inspect inspect_herma_base`, `inspect inspect_sundial_base`, `inspect inspect_chaos_trinkets` and
      `inspect inspect_zenon_note` too.
  11. `flashback ch1_origin_memory`: three painted storybook panels.
  12. `minigame ch1_vase_reconstruction`: the painted decoy amphora (with its chicken) is cut into shards.
  13. `minigame ch2_agora_pipes`: painted terracotta tiles; the connected ones glow warm.
  14. `minigame ch3_constellation_dome`, then `minigame solve`: the painted Sky Dome fades in over the rings.
  15. `minigame ch4_olympian_symbols`: the symbols are painted gold medallions.
  16. `minigame ch5_three_owls_lock`: painted relics and Athena's seal; `minigame solve`: the painted lock fades in.
      (Continue after solving starts that puzzle's follow-up conversation, as in play.)

  *The end screens*

  17. `chapter` in any Chapter 1–4 room: the banner shows the partners' painted happy portraits. In
      `room ch5_panathenaea_sunrise`, `chapter` shows THE END with the same two portraits.
  18. **Output panel:** yellow `AssetLoader: missing …` lines only (the shoppers' portrait, achievement pictures, sounds
      and voices), and **no red** (except the Chapter 1 lines of §13 Q55, if you played them).

  *Optional checks*

  19. **Crash-proof:** close the game, move the `art` folder out of the project folder, and press F5. Everything plays
      with the blockouts and checkerboards, as before Stage 12. Move it back.
  20. **Data check:** `python3 tools/validate_data.py` ends with `0 error(s), 0 warning(s)`.
  21. **Re-running the tool** (only with a copy of the raw pictures): see §27.

- [x] **Stage 13: Fixes from the owner's Godot 4.7.2 test** (the title screen, character scale, dialogue portraits and
  animation)
  - Built on Stage 12. No data text, conversation, story step or hotspot changed, except the title screen's heading.
  - **Owner decisions in the request:**
    - Title screen: centre every window (the name box, Profiles, Settings) with a full-screen dim and a CenterContainer,
      no hard-coded offsets; fit them inside 480×270; Enter in the name box confirms; the title becomes **"Blame the
      Gods!"**; warm parchment, terracotta and bronze menu buttons. (`project.godot` was already 480×270,
      `canvas_items`, `keep`.)
    - Bigger characters in every room: adults about 30–35% of the room's height at mid-floor, Itaios and Melo about
      75–80% of an adult, feet anchored at the bottom centre.
    - Dialogue portraits inside their frames (full rect with a 2–3 px margin, keep aspect, clipped), both shown, the
      speaker lit and the listener dimmed; the closed satchel bar must not peek into the bottom edge.
    - Procedural animation for single-frame art. Asked during the stage, the owner chose **pixel-safe** motion over real
      rotation and squash (§13 Q99): a 1-pixel lean, squash and stretch by repeating or leaving out one row, and Melo's
      wing flutter as a slice of her art that moves 0–2 pixels. So §2 and §3 stay as they are.
  - **Delivered** (§28 has the details):
    - **Title screen** (`TitleScreen.gd` / `.tscn`, `data/ui/title_screen.json`): "Blame the Gods!"; every dialog and
      the Profiles panel sit in a CenterContainer inside their dim; the name box (236×74) wraps its question; Enter (or
      keypad Enter) in it starts the adventure in Godot 4.3 and 4.7.2. The partners stand beside the menu at their new
      size.
    - **Menu buttons** (`PixelUI.style_menu_button()`, new `make_menu_button_box()`): a parchment plate in a bronze
      bevel with an ink outline, notched corners and a terracotta line; honey-gold with terracotta text when pointed at;
      pressed sinks; disabled fades. The five title-menu buttons use it; the smaller buttons inside the windows keep
      their Stage 6 gold style.
    - **Settings menu** (`SettingsMenu.tscn`): Dim → CenterContainer → a 316×262 holder with the scroll and its content.
      `SettingsMenu.gd` is unchanged.
    - **Bigger characters:** `tools/import_raw_art.py` made the 26 character sprites again, larger (adults 85–101 px, the
      partners on a 52×70 canvas), straight from the raw pictures, so nothing is scaled up at run time. Every NPC's
      `frame_size` in the 23 rooms that have NPCs follows its sprite. The depth scale is now 0.86 at the back and 1.14 at
      the front (`BaseRoom`), so mid-floor is 1.0. Melo hovers 13 px up and 39 px to the side. The import tool's hints
      for Itaios were fixed, so the painting's floor no longer shows between his legs.
    - **Arrival spots** moved in seven rooms, so nobody arrives hidden behind an NPC (§13 Q103).
    - **Portraits** (`PortraitFrame.gd`): the picture is a child of its frame, anchored to the full rect inside the
      border, keeping its aspect, and the frame clips it. The talking bob moves its anchors. Both frames stay one script.
    - **Satchel** (`ItemSatchel.gd` / `.tscn`): the closed bar is fully off screen; a new invisible 5-px `Lip` control
      at the bottom edge opens it.
    - **Animation** (`CharacterSprite.gd`, rewritten; `Melo.tscn`): a stride that follows the distance walked (the
      whole figure rises 1 px every other quarter step, the hips squash and stretch), a 1-px lean into the walk, a
      talking bounce, the breathing of Stage 12, and Melo's wing flutter (faster while flying). Every move is in whole
      pixels; nothing is rotated or resampled. The public functions are unchanged.
  - **Choices made in this stage** (please confirm or change; see §13 Q97–Q103):
    - Only the title screen's heading says "Blame the Gods!".
    - The sizes follow the percentages, not the literal 1.5–1.7×.
    - Profiles and Settings are taller than 180 to fit their rows.
    - The closed satchel has no visible tab.
  - **How it was verified:** this stage **ran in the official Godot 4.3 and 4.7.2 builds** (Linux, GL Compatibility on
    a virtual display), with real mouse and key events:
    - Both versions: the title screen, the name box (Enter starts the game), the replace question, Profiles and Settings
      were screenshotted and are centred; the satchel opens at the bottom edge and closes again; the Detective Scroll,
      the Chapter Complete banner and THE END show their portraits inside the frames; no script errors.
    - Godot 4.3, on a fresh import: all 103 scripts and scenes load with no errors.
    - Godot 4.7.2: all 27 rooms screenshotted and checked by eye; the arrivals through the doors of the seven changed
      rooms shot again; a walk across Itaios's House recorded frame by frame and zoomed in, to see the stride, the
      squash, the lean and the wing flutter. A script checked every entry marker against every NPC, and that every entry
      marker is on its floor and clear of obstacles.
    - `python3 tools/validate_data.py`: **105 files, 0 errors, 0 warnings**. With `--assets`, the same missing art as
      in Stage 12 (the shoppers' portrait and the 11 achievement pictures), and the sounds.
    - **Not reproduced:** the portraits overlapping their frames and the cut-off dialogs the owner saw did not show on
      Linux at any window size (§13 Q100). The layouts were rebuilt anyway.
    - **Not yet tried:** Windows, macOS, a real mouse, Retina screens, gamepads and an exported build.

  **Manual test: about 15 minutes. Open the project in Godot 4.3+ and press F5.**

  *The title screen*

  1. The title says **Blame the Gods!** in gold. The five buttons are parchment plates in bronze frames; pointing at one
     turns it honey-gold with terracotta letters. Itaios and Melo stand either side of the menu (Melo bobs).
  2. Click **New Adventure**. The picture dims and the name box sits in the middle of the screen, nothing cut off. Type a
     name and press **Enter**: the adventure starts (no need to click **Start!**).
  3. Later, go back to the title (Esc, **Title screen**). **Profiles** and **Settings** each open in the middle of the
     screen over a dim; Esc closes them. Drag the window's corner, or press F11: they stay centred.

  *Bigger characters and their motion*

  4. In Itaios's House, Mother is about a third as tall as the room, and Itaios about three quarters as tall as her.
  5. Mother's conversation: both portraits sit inside their frames. The one listening is dimmer. While Mother's line
     types, her figure in the room bounces gently.
  6. Click the floor far to the left, then far to the right. Itaios rises a pixel every other step, his hips dip, and
     his upper body leans a pixel into the walk; he turns to face the way he goes. Melo follows a moment later, floats
     up and down, and her wings flutter (faster while she flies).
  7. Stand still for a few seconds: everyone breathes, each at their own pace.
  8. No strip shows at the bottom of the screen. Move the mouse to the very bottom edge, in the middle: the satchel
     slides up. Move away: it slides down again. **I** pins it open.

  *A tour*

  9. Press **F9** and type `room ch5_propylaea`: Pegasus stands on the left and the partners in front of him. Try
     `room ch5_panathenaea_sunrise`, `room ch5_parthenon_vault` and `room ch4_sky_forge`: nobody is hidden behind
     someone else.
  10. Press **J**, then **Suspects**: the portrait sits inside its frame. Type `chapter` in the console: the banner's
      two portraits sit inside their frames.
  11. **Output panel:** yellow `AssetLoader: missing …` lines only, and **no red** (except the Chapter 1 lines of §13
      Q55, if you played them).

  *Optional checks*

  12. **Data check:** `python3 tools/validate_data.py` ends with `0 error(s), 0 warning(s)`.
  13. **Re-running the art tool** (only with a copy of the raw pictures): see §27; it makes the Stage 13 sizes.

### Next stage (proposed, waiting for the owner's go-ahead)
- **Stage 14, polish for release (every chapter is built, and its art is in):**
  - The owner's answers to §13 Q1 (store SDKs), Q28 / Q34 (after the banner), Q32 (Readable font), Q37–Q45
    (Chapter 1), Q46–Q55 (Chapter 2, and the 25 long Chapter 1 lines), Q56–Q65 (Chapter 3), Q66–Q75 (Chapter 4),
    Q76–Q86 (Chapter 5 and the ending), Q87–Q95 (the art) and Q97–Q103 (Stage 13).
  - Every chapter played through with the Stage 12 room layouts and the Stage 13 sizes, and fixes for anything that
    stands in the wrong place.
  - Chapter 4 played through live in Godot (Stage 10's steps), and fixes for anything it finds.
  - Splitting the 25 long Chapter 1 lines (§13 Q55), so a full playthrough logs no red errors.
  - A Pause menu (Resume, Settings, Detective Scroll, Title screen) on layer 40, if wanted instead of Esc opening Settings.
  - AudioManager: ducking music under voice, ready for voice acting.
  - The art still missing (§12: the shoppers' portrait, THE END's picture, the achievement pictures, the partners'
    walk and fly strips, and whatever Q88–Q91 decide), and then the sound pass.

---

## 16. Rooms, Characters & Cursor (built in Stage 1, updated in Stages 2–13)

**Making a room.** Scene → *New Inherited Scene* from `scenes/core/BaseRoom.tscn`, save it as `scenes/rooms/chN/<room_id>.tscn`, then set:
- `room_id`. The background loads from `art/backgrounds/bg_<room_id>.png`, or from `background_path` if set. The room also needs an entry in `data/chN/rooms.json` (§10) before doors and the City Map can reach it.
- `room_size`. This is only used while the background art is missing; real art sets the size itself. Wider than 480 = a scrolling room.
- `scale_at_top` and `scale_at_bottom` (defaults 0.86 and 1.14 since Stage 13; 0.78 and 1.05 before).
- `arrival_conversation_id` and `arrival_condition` (Stage 7): a conversation that starts by itself once the room has
  faded in, while the flag condition holds, for example `ch1_arrest` with `!ch1_saw_arrest`. Let the conversation set
  that flag, so it plays once. A room run on its own with F6 starts it too.

| Node | What to do with it |
|---|---|
| `Background` | Nothing; BaseRoom loads it. Placeholder geometry goes in a child node in the **`blockout` group**. It shows only while the background art is missing, and hides the checkerboard. Since Stage 8, a blockout prop listed in a hotspot's `linked_visuals` stays hidden while the hotspot's `hide_when_flag` holds, also when the room reloads (`BaseRoom.is_blockout_shown()`). Since Stage 9 it also stays hidden until the hotspot's `show_when_flag` holds. A blockout may animate itself with an `AnimationPlayer` (Chapter 3's study lamps and Chapter 4's forge fire flicker), because it holds no art. Since Stage 12, a story change the painting cannot show is an `ArtProp` under `Background/ArtProps` (§27): it draws a painted picture over the painting while its `show_when_flag` holds, and nothing while the blockout shows. |
| `WalkableArea` | Draw the floor **outline** in its NavigationPolygon. Add a `NavigationObstacle2D` child (with *Affect Navigation Mesh* on) over each piece of furniture on the floor. BaseRoom re-bakes the floor on load, so it never goes stale. |
| `DepthBounds/TopY`, `BottomY` | Put TopY where the floor meets the back wall and BottomY at the front edge of the floor. Only their y matters. |
| `YSortEntities` | Itaios, Melo, NPCs, and props people can walk behind. Each prop's origin goes at its base on the floor. An NPC is a `Node2D` with `src/core/Npc.gd` and its `npc_id` set, with its origin at the feet (art: `art/characters/<npc_id>/<npc_id>_idle.png`). Since Stage 7 its `hide_when_flag` hides it while a flag condition holds, for someone who leaves after a cutscene; hide its hotspot with the same flag. Start the condition with `!` for someone who arrives later (Chapter 3's Pegasus: `!ch3_pegasus_summoned`). Its `frame_size` (default 52×70 since Stage 13, 48×64 before) is the art's frame size; Pegasus is 96×72 (§13 Q60). Since Stage 12 each NPC's `frame_size` is its painted sprite's size (adults 72–86 tall, Pegasus 97×100, §27, §13 Q94); since Stage 13 adults are 85–101 tall and Pegasus 115×118 (§28). |
| `ForegroundProps` | Things always in front of the characters. |
| `Hotspots` | `Area2D` nodes with `src/core/Hotspot.gd` and a collision shape. Set `hotspot_id` (it must exist in `rooms.json`), `interaction_type` and `walk_marker_offset` (where Itaios stands, or where Melo flies for `MELO_REACH`; the editor draws it as a dashed line and a dot). The other properties are in §17. A `TALK` hotspot with a `conversation_id` starts that conversation (§18). |
| `EntryMarkers` | One `EntryMarker` per way in. `Default` is used for the City Map, the console and fresh starts; add one named after each neighbouring room ID for its door. Tick `facing_left` to have the partners look left on arrival. |
| `Camera2D` | Nothing; BaseRoom drives it. (The SmartCursor and the Detective Scroll live in the persistent `GameUI`, §17.) |

**Characters.**
- `Itaios.walk_to(target_pos, callback)` and `Melo.fly_to(target_pos, callback)`: a new call (or `Itaios.stop()`, or `Melo.follow()`) cancels the previous callback. This is how clicking elsewhere cancels a queued interaction.
- Both use `CharacterSprite`, so they share the same 52×70 canvas (48×64 before Stage 13), the same shadow and the same depth curve. Melo's node is the floor point she hovers above, so her depth and draw order match Itaios's when she is beside him.
- Body positions stay exact. Only the drawn art snaps to whole pixels, so slow walking stays smooth.
- Characters move in `_process`, not `_physics_process`, so 120 Hz and 144 Hz screens stay smooth. NavigationAgent2D only plans the path.
- Process order each frame: Itaios (0), then Melo (1, she follows his new position), then BaseRoom (10), then the camera (11). Nothing lags a frame behind.

**Clicks.** The `interact` action (left click, gamepad A):
- On the floor: walk there.
- On a hotspot: walk to its walk marker, then emit `BaseRoom.hotspot_reached(hotspot, partner)` and run the hotspot's action (§17). A `TALK` hotspot with a `conversation_id` starts that conversation (§18).
- On a `MELO_REACH` hotspot: Itaios stops and Melo flies to the walk marker. When her lines end, she flies back.
- Off the floor (walls): walk to the closest floor point.
- While an item is held: a hotspot gets the item used on it. Anywhere else, the item is put back and nobody walks.
- While a line is on screen: the click only skips the line.
- Hidden hotspots (`hide_when_flag`, and since Stage 9 `show_when_flag`) cannot be hovered or clicked.
- While a conversation, the Detective Scroll, Potter's Eye, a flashback, a mini-game, the chapter banner or (since Stage 6) the Settings menu is open, the room ignores clicks and the cursor is the plain arrow (`BaseRoom.is_world_input_blocked()`, `GameUI.is_modal_open()`).
- Since Stage 6, a hotspot reached (not a door) counts once towards the `hotspots_used` achievement statistic, and Driada Sense and magic found count too (§21).

**Built-in fallbacks.**
- When a cursor icon (`art/ui/ui_cursor_<verb>.png`), a UI icon (`ui_hud_map`, `ui_hud_scroll`, `ui_hud_melo`, `ui_satchel`, `ui_map_pin`, `ui_map_pin_here`, `ui_close`), the map (`ui_city_map`), a close-up (§19) or a room background is missing, the file is still requested through AssetLoader, so it appears in `get_missing_assets()`. But the game draws a built-in pixel glyph (`PixelGlyph.gd`), the map's parchment blockout, the close-up's `PixelBlockout` or the room's blockout instead of the checkerboard, so the sandbox stays readable.
- Item icons always show the standard checkerboard placeholder, like character art.
- Character art always shows the standard checkerboard placeholder.

**Physics layers.** Layer 1 `characters` (Itaios's body). Layer 2 `hotspots` (found by a point query, not by mouse picking).

**Constants that move later.** `BaseRoom.ACTION_INTERACT` (and the action names in GameUI, DialogueBox and DetectiveScroll) will move to an input singleton once it exists (§11). The interaction tick and `GameUI.play_sound()` already play through AudioManager (`AudioManager.SOUND_INTERACT`, `AudioManager.play_sfx()`); the voice player in `Subtitles` moves there with voice acting.

---

## 17. Interaction Loop, Satchel, Travel & Debug Tools (built in Stage 2)

**GameState** (autoload, `src/autoload/GameState.gd`). This is the single source of truth, and it is what SaveManager will save.
- Variables: `current_chapter`, `current_room`, `inventory`, `clues`, `suspects` (suspect ID → notes), `myths`, `flags`, `unlocked_rooms` and `playtime_seconds`.
  Since Stage 4 also `read_myths` and `found_details` (inspection ID → the detail IDs found).
- Read the variables freely, but **change them only through its functions**, so the signals fire:
  - items: `add_item`, `remove_item`, `has_item`;
  - clues, suspects and myths: `add_clue`, `remove_clue`, `add_suspect_note`, `unlock_myth`, and since Stage 4
    `lock_myth`, `mark_myth_read`, `is_myth_unread`, `get_unread_myth_count`;
  - Potter's Eye (Stage 4): `mark_detail_found`, `is_detail_found`, `clear_found_details`;
  - flags: `set_flag`, `get_flag`, `clear_flag`, `is_flag_set`, `check_condition`, `check_all_conditions`;
  - rooms: `unlock_room`, `is_room_unlocked`;
  - whole state: `reset`, `to_dict`, `from_dict`.
- Signals: `inventory_changed`, `item_added`, `item_removed`, `clues_changed`, `suspects_changed`, `myths_changed`, `details_changed` (Stage 4), `flags_changed(flag_name, value)`, `room_changed(room_id, previous_room_id)`, `unlocked_rooms_changed` and `state_reset`.
- Flags are `bool` or `int`. A flag that was never set counts as false or 0. In conditions, `"!flag"` means "not set".
- `add_item` refuses item IDs that are not in any `items.json`, so typos show up as red errors.

**SceneRouter** (autoload, `src/autoload/SceneRouter.gd`).
- `go_to_room(room_id, entry_id = "")` fades out (0.35 s), loads `scenes/rooms/<chapter>/<room_id>.tscn`, puts Itaios on the matching `EntryMarker` with Melo beside him, then fades in (0.4 s).
- A door's entry is the room it leads from. Map and console travel use `Default`. An unknown entry falls back to `Default` with a red error.
- Clicks and hotkeys are ignored while the screen is dark. `is_transitioning()` tells you when that is.
- It creates `scenes/ui/GameUI.tscn` once, at start-up, and keeps it alive. The room UI is shown only while a `BaseRoom` is on screen, so Diagnostics keeps the normal mouse.
- Other functions: `reload_room()`, `go_to_scene(path)`, `get_current_room()`, `get_ui()`, and since Stage 6
  `go_to_title()` (closes every overlay, then fades to `TitleScreen.tscn`; call `SaveManager.return_to_title()`, which
  saves first). Signals: `room_change_started` and `room_change_finished` (SaveManager auto-saves after the second).

**GameData** (`src/core/GameData.gd`, static and read-only). It loads and caches the files in §10 for every chapter:
- items: names, descriptions and icons;
- rooms: names, map pins, scene paths and the start room;
- hotspots: names, sounds and lines for each situation;
- combinations (`find_combination(a, b)`) and fallback lines;
- voice paths and HUD text;
- since Stage 3: clue names and descriptions, myth titles and texts, speakers (name plate and blip voice), and
  `find_conversation_path(conversation_id)` (§18);
- since Stage 4: suspects, inspections, hint objectives and Melo's hint and Driada lines, clue summaries and pictures,
  the inspection a clue comes from (`get_clue_inspection`), and myth kinds (§19);
- since Stage 5: flashbacks (`get_flashback`, `is_flashback_seen`), mini-games (`get_minigame`,
  `find_minigame_for_scene`), chapter info (`get_chapter_info`), each chapter's clue and myth IDs for the banner's
  totals, and a combination's `sets_flag` (§20).

It reports duplicate IDs and unknown items as red errors.

**Hotspot** (`src/core/Hotspot.gd`). The cursor verb comes from `interaction_type`:

| `interaction_type` | Cursor | What happens after Itaios (or Melo) arrives |
|---|---|---|
| `EXAMINE` | Look | Plays its lines. Since Stage 7, with a `conversation_id` it starts that conversation instead, like `TALK` |
| `PICKUP` | Pick up | Adds `gives_item_id` to the satchel, then plays its lines |
| `USE_TARGET` | Use | Empty-handed: its lines. With `required_item_id`: `success` lines, uses the item up (`consumes_required_item`) and sets `sets_flag`. With another item: `wrong_item` lines |
| `TALK` | Talk | With a `conversation_id`: starts that conversation (§18). Without one: plays its lines |
| `GAG_CLICKPOINT` | Use | Its `linked_visuals` hop and wobble in whole pixels, its `sfx` plays, then a funny line |
| `MELO_REACH` | Send Melo | **Melo** flies to the walk marker, flutters in a burst of sparkles, gives `gives_item_id` and `gives_clue_id` if set, plays her lines and flies back. With a `conversation_id` she flies back and the conversation starts instead (Stage 4). Since Stage 7, once its `sets_flag` is set she gives nothing again |
| `INSPECT_ZOOM` | Inspect | Opens Potter's Eye on `inspection_id` (§19). Without one, the same as `EXAMINE` |
| `DOOR` | Go to | Sets `sets_flag`, then `SceneRouter.go_to_room(target_room_id, target_entry_id)` |

- Other properties:
  - `display_name`: empty means the name in `rooms.json`, or the target room's name for a door.
  - `required_flag`: until it is met, the `locked` lines play instead.
  - `hide_when_flag`: when it is met, the hotspot and its `linked_visuals` disappear. For example, the workshop's fresh clay hides on `ch1_took_soft_clay` once it is picked up.
  - `show_when_flag` (Stage 9): the opposite. The hotspot and its `linked_visuals` stay hidden **until** it is met.
    With `hide_when_flag` as well, something can appear at one story step and go at a later one: Chapter 3's
    reflecting pool shows on `ch3_took_mirror` and hides again on `ch3_found_mirror_prism`.
  - `sets_flag`: set when the action completes.
  - `linked_visuals`: blockout or prop nodes that belong to it.
  - `hover_priority`: wins when hotspots overlap.
  - `gives_myth_id` (Stage 7): a Myth & History entry unlocked, with a "new story" note, the first time the action
    succeeds. Any type except `DOOR`.
  - `sensed_flag` and `sensed_clue_id` (Stage 7): set and recorded the first time Melo's Driada Sense reaches the
    hotspot, magic or not. Its `sensed` lines (§10) play then, once.
  - Using a satchel item on a `TALK` or `EXAMINE` hotspot whose conversation has an `item_starts` entry for that item
    starts the conversation at that node (Stage 7, §10). Sarpedon's honey-fig trade works this way.
  - `has_mythic_magic`: real mythic magic (Eris's meddling, not a mortal's trick). Melo's Driada Sense shows it in
    purple and gold (§19).
  - `magic_sensed_flag` (Stage 4): set the first time Driada Sense finds that magic.
  - `gives_clue_id` (Stage 4): a clue recorded, with a "new clue" note, the first time the action succeeds. Any type except `DOOR`.
  - `inspection_id` (Stage 4): the close-up an `INSPECT_ZOOM` hotspot opens.
  - `flashback_id` (Stage 5): a storybook flashback that opens after the hotspot's lines, until it has been watched.
    After that its `done` lines play (or `default`, if it has none). Any type except `DOOR`.
  - `minigame_id` (Stage 5): a mini-game. With a `required_item_id`, using that item on the hotspot opens it (after
    `required_flag`, like `USE_TARGET`); a normal click still does the hotspot's usual action. Without one, a normal
    click opens it. Any type except `DOOR`.
    - Since Stage 8, with a `sets_flag` and `success` lines as well: the first time the item is used, the `success`
      lines play (and the item is used up if `consumes_required_item`), then the mini-game opens. Once `sets_flag` is
      set, a plain click reopens the mini-game until its own `sets_flag` (it is solved) is set, so the item is not
      needed again. Chapter 2's grate works this way. A hotspot without a `sets_flag` (Chapter 1's workbench) works as
      before.
- Values are saved by number in scenes, so **only add new interaction types at the end** of the enum.

**Spoken lines (`Subtitles`, layer 20).**
- `BaseRoom.say_next(key, beats, anchor)` plays the next beat for that key.
- Each line appears above its speaker's head. Itaios's lines are warm orange, Melo's leaf green, everyone else's white. Lines wrap at 190 px.
- A line stays for at least 2 s, or longer for long text or the voice clip. A click, Space or Enter skips it.
- Voice comes from `audio/voice/chN/<line_id>.ogg` through AssetLoader. A missing clip plays the chirp and the text still shows (§7, rule 4).

**ItemSatchel (layer 30).**
- A slim terracotta-and-parchment bar at the bottom middle. It slides up when the mouse touches its lip and when an item arrives. Press I (or click the bag icon) to pin it open.
  Since Stage 13 the closed bar is fully off screen, and the lip is an invisible 5-pixel strip along the bottom edge below it (`ItemSatchel.is_mouse_over()`, §28).
- Ten 24×24 slots, with scroll arrows if there are more items. Hovering a slot shows the item's name and description.
- Left-click an item to hold it on the cursor. Click it again, click an empty slot, or right-click to put it back.
- Click a held item onto another item to combine them (`combinations.json`), or hear a fallback line if they don't combine.

**CityMap (layer 30).**
- Opens with the top-left map button or M. It shows one pin per unlocked room at its `map_position`; the gold pin is the current room.
  Since Stage 8 only the current chapter's rooms get pins (§13 Q49).
- Clicking a pin travels there. The X, Esc or right-click closes it.
- The map art is `art/ui/ui_city_map.png` (480×270). Until it exists, the scene's parchment blockout of Athens and the Mount Olympus inset is shown.

**DebugConsole (layer 100, debug builds only).**
- F9 or `` ` `` toggles it; Esc closes it.
- Tabs: Rooms (jump anywhere, unlock all, open Diagnostics), Items, Clues, Flags (toggle; numbers count up) and State (reset, print).
- The command line accepts `room <id>`, `item <id>`, `drop <id>`, `clue <id>`, `unclue <id>`, `flag <name> [true|false|number]`, `unflag <name>`, `unlock <id|all>`, `reset`, `state` and `help`.
- Since Stage 4 also `myth <id>`, `unmyth <id>`, `suspect <id>` (adds them to the Scroll), `inspect <id>` (opens a close-up),
  `uninspect <id>` (forgets its found details), `hint` and `sense`. The State tab also shows the unread myths, the found
  details and the current hint objective.
- Since Stage 5 also `flashback <id>` (plays it, even if already watched), `minigame <id>` (opens it), `minigame solve`
  (finishes the open one at once) and `chapter` (shows the Chapter Complete banner; since Stage 11, THE END in the
  finale chapter).
- Since Stage 6 also `save` (saves the profile now, if the game is settled), `load <slot>`, `slots` (lists the three
  slots), `ach` (lists this profile's achievements), `ach <id>` (unlocks one), `unach <id|all>` and `title`.
- In a release build it deletes itself on start.

**SmartCursor additions.**
- Labels are built from `cursor.json` templates, for example "Pick up Lump of Clay" or "Use Lump of Clay on Potter's Wheel".
- While an item is held, its icon replaces the cursor icon.
- `GameUI` decides each frame whether the cursor describes a UI button, a satchel item or the room. During a
  conversation, or while the Detective Scroll is open, it is the plain arrow.
- Since Stage 4: the **Inspect** verb (`ui_cursor_inspect.png`, a magnifying glass) for `INSPECT_ZOOM` hotspots. Over a
  Potter's Eye picture it becomes a glowing golden glass, named after a found detail when it is over one.

---

## 18. Dialogue, Portraits & Present Clue (built in Stage 3)

**How the pieces fit.**

| Piece | Job |
|---|---|
| `DialogueManager` (autoload) | Loads and checks a conversation, decides what is said next, applies flags, clues and myths. Owns the DialogueBox. |
| `DialogueBox` (CanvasLayer 20) | Draws the panel, both portrait frames, typing text, choices and notes. Reads clicks and keys. |
| `PortraitFrame` | One portrait with its name plate. The box has two (left and right), both this same script. |
| `DetectiveScroll` (CanvasLayer 30) | Three tabs since Stage 4 (§19). Browse with J, or pick a clue to present (the other tabs are locked then). One for the whole game, in the persistent `GameUI` (§17). |
| `GameState` (autoload, §17) | Remembers flags, clues and myths (`set_flag`, `add_clue`, `unlock_myth`); in memory until SaveManager exists. |
| `AudioManager` (autoload) | Text blips, chimes and conversation music. |
| `GameData` (§17) | Looks up speaker names and blips, clue names and myth titles, and finds conversation files. |

Short remarks from hotspots stay as subtitles (§17). The DialogueBox is for real conversations.

**Starting a conversation.** Give a `TALK` hotspot a `conversation_id` (Itaios walks there first), or call
`DialogueManager.start("<conversation_id>")`. The file is `data/chN/dialogue/<conversation_id>.json`.

**The JSON schema.** Unknown keys, wrong types, unknown speakers, clues, myths or nodes, and bad sides or expressions
are all reported as red errors that name the file and line. Broken lines are skipped and the rest still plays.

| Top-level key | Required | Meaning |
|---|---|---|
| `conversation_id` | yes | Must equal the file name. |
| `start_node` | no | First node (default `"start"`). |
| `conditional_starts` | no | `[{ "required_flag": <condition or list>, "node": "<node_id>" }]` (Stage 5). The first entry whose conditions all hold is where the conversation begins; otherwise `start_node`. This is how an NPC says something new on later visits. |
| `participants` | no | `{ "left": "<speaker_id>", "right": "<speaker_id>" }`: who is in the frames before anyone speaks. |
| `music` | no | A track in `audio/music/` to crossfade to; the previous music returns when the conversation ends. |
| `nodes` | yes | `{ "<node_id>": [ line, line, ... ] }`. A node may have no lines (a pure choice menu). |
| `choices` | no | `{ "<node_id>": [ choice, ... ] }`: shown after that node's lines. The box fits **4** at once. |
| `next_nodes` | no | `{ "<node_id>": "<node_id>" }`: where to go after a node's lines when it has no choices. |
| `present_clue_targets` | no | `{ "<clue_id>": "<node_id>" }`. If present, the **Clue** button shows at every choice menu (a suspect conversation). Since Stage 7 a value may also be a list `[{ "required_flag"?, "node" }]`: the first entry whose conditions all hold is the target; if none holds, the clue counts as wrong. |
| `wrong_clue_nodes` | with targets | Node IDs played in turn when the presented clue is not a target. |
| `item_starts` | no | `{ "<item_id>": "<node_id>" }` (Stage 7). Using that item on the speaker's hotspot opens the conversation at that node. |

| Line key | Required | Meaning |
|---|---|---|
| `line_id` | yes | Unique ID, for example `ch1_hector_0001`. The future voice file is `audio/voice/chN/<line_id>.ogg`. |
| `speaker` | yes | A speaker ID from `data/ui/speakers.json`. |
| `text` | yes | BBCode plus the `[greek]` tag (§10). It must fit 4 lines; a longer line logs a red error. |
| `side` | no | `"left"` or `"right"`. If it is left out, the speaker's current frame is used. Otherwise NPCs go right, the partners go opposite an NPC, and Itaios goes left / Melo right when only the partners talk. |
| `expression` | no | `neutral` (default), `happy`, `surprised`, `thinking`, `worried` or `suspicious`. |
| `set_flag`, `add_clue`, `add_myth_entry` | no | One ID or a list of IDs. These happen when the line appears. A new clue or myth shows a note and plays a sparkle. |
| `add_item`, `remove_item` | no | One item ID or a list (Stage 5). Applied when the line appears; a new item plays the item blip. |
| `pronunciation_notes`, `direction` | no | Notes for voice actors and artists (Stage 7): `{ "word": "how to say it" }` and a stage direction. Never shown. |
| `open_inspection`, `open_minigame` | no | An inspection ID or a mini-game ID (Stage 10). When the conversation reaches its end, `DialogueManager` emits `overlay_requested(kind, id)` and `GameUI` opens that close-up or mini-game on the next frame. A conversation closed from outside opens nothing. |
| `open_ending` | no | `true` (Stage 11). When the conversation reaches its end, `DialogueManager` emits `overlay_requested("ending", "")` and `GameUI.show_the_end()` fades THE END in over the room (§20). Chapter 5's Final Curtain Call works this way. A conversation closed from outside opens nothing. |

| Choice key | Required | Meaning |
|---|---|---|
| `label` | yes | Plain text (tags are removed). |
| `next_node` | yes | A node ID, or `"end"` to close the conversation. |
| `required_flag` | no | Show only while this condition holds: a flag name, or `!flag` for "not set" (`""` = always). Same rule as hotspots (§17). Since Stage 5 it may be a list: all must hold. |
| `hide_if_flag` | no | Hide while this condition holds (for example, once a question has been answered). Since Stage 5 it may be a list: hidden while all hold. |

**Flow.** After a node's last line, the conversation goes to its first match in this list:
1. its choices (if any are visible);
2. its `next_nodes` entry;
3. the choice menu a clue was presented from;
4. the end.

Choices already picked are drawn in faded ink.

**Present Clue.** At a choice menu, the Clue button (or J) opens the Scroll in present mode.
- **Present** with a target clue: the "Aha!" chime and banner, then the target node.
- **Present** with any other clue: a soft "Hmm...", then the next `wrong_clue_nodes` entry. Nothing is lost or locked.
- **Back** or Esc returns to the same menu.
- After the reaction, the conversation comes back to that same menu unless the reaction node says otherwise.

**Portraits.**
- Files: `art/portraits/<speaker_id>/<speaker_id>_<expression>.png`, a horizontal strip of 64×64 frames drawn
  **facing right**.
  - Frame 0 is the closed mouth and frame 1 the open mouth: the 2-frame talking animation.
  - A single frame also works; it bobs 1 px while talking.
- The right frame mirrors real art so both characters face the middle. Placeholders are never mirrored, so their
  labels stay readable.
- The speaker is full brightness and animates; the listener uses `PortraitFrame.LISTENER_TINT` (§6).

**Typing and input.**
- 40 characters per second, with short pauses after punctuation and a blip every second letter. The text size is 9 px.
- Since Stage 6, Settings > Text speed scales the typing (`SaveManager.get_text_speed_scale()`: Slow 0.5, Normal 1,
  Instant shows the whole line). The Readable font switches the text, choices and notes (§21). A line too long for the
  box is a red error with the standard font. With the Readable font it is set at 8 px instead, and no error is reported.
- While the Settings menu is open, typing waits (Stage 6).
- Left click anywhere, Space, Enter or gamepad A finishes the line, then advances. Enter is ignored while Alt is held.
- At choices, the first Space, Enter or A only highlights a choice, so skipping text never picks one by accident.

**Sounds.**
- Blip voices (`AudioManager.BLIP_ITAIOS`, `BLIP_MELO`, `BLIP_NPC`) are made in code and play on the SFX bus. Each
  speaker picks one in `speakers.json`, with an optional `blip_pitch`.
- `audio/sfx/ui_aha.ogg`, `ui_clue_added.ogg` and `ui_wrong_clue.ogg` are loaded through AssetLoader. While a file is
  missing, a built-in chime plays instead, and the file is still listed in `get_missing_assets()`.

**Hiding other UI.** Any node in the `hide_during_dialogue` group is hidden while a conversation is open and shown
again afterwards. `GameUI` puts the HUD and the Item Satchel in it. When a conversation starts, `GameUI` also stops
subtitles, closes the City Map and Potter's Eye and puts a held item back, and it ignores M, I, J, H, E and Tab until
the conversation ends.

---

## 19. Detective Scroll, Potter's Eye & Melo's Toolkit (built in Stage 4)

**How the pieces fit.**

| Piece | Job |
|---|---|
| `HUD` (layer 10) | The map and Scroll buttons (top left), the Melo button and its three hint pips (top right, left of the Settings gear since Stage 6), the unread badge on the Scroll button, and a note at the top for clues and myths found outside conversations (`show_toast`). |
| `DetectiveScroll` (layer 30) | The three tabs. One for the whole game, in `GameUI`. |
| `PottersEyeOverlay` (layer 30) | The close-up. One for the whole game, in `GameUI`. |
| `HintSystem` | A `RefCounted` owned by `GameUI` (`GameUI.hints`). Picks the current objective and the next tier. |
| `DriadaSense` | A `Node2D` that `BaseRoom.use_driada_sense()` adds to the room for 3.5 s. |
| `SparkleBurst` | A whole-pixel star burst: `SparkleBurst.spawn(parent, position, palette)`, gold (`GOLD`) or purple and gold (`MAGIC`). |
| `PixelBlockout` | A `TextureRect` drawn from rows of palette letters, used as a stand-in picture while close-up art is missing. |
| `GameUI` | Routes keys and buttons: `open_scroll()`, `open_potters_eye(id)`, `request_hint()`, `use_driada_sense()`, and `award_clue(id)` / `award_myth(id)` (with the note and sound). `is_modal_open()` is true while the Scroll or Potter's Eye is open. |

**Detective Scroll.**
- `open_to_browse()` (J or the Scroll button) and `open_for_presenting(callback)` (DialogueManager) work as in Stage 3.
  New: `open_tab(tab)`, `select_entry(id)`, `get_entry_ids()`, `get_selected_entry()` and `is_examine_available()`.
- **Clues:** the clues in the order found. The list shows each clue's picture and name. The details show the picture,
  the name, the `summary` in italics and the full description.
  - **Examine Again** appears when a Potter's Eye detail gives the clue (`GameData.get_clue_inspection`). It emits
    `examine_requested`, and `GameUI` closes the Scroll and opens the close-up.
  - In present mode, **Present** takes its place and the other two tabs are locked.
- **Suspects:** those whose `appears_when` holds, or whom GameState knows (`add_suspect_note`).
  - The portrait sits under the list. It is a `PortraitFrame`, so the portrait rules of §18 apply.
  - The details show the name, **Who** (role), **Alibi** and **Our notes** (`DetectiveScroll.get_visible_notes(id)`).
  - The Scroll refreshes whenever a flag, clue, suspect or myth changes, so new notes simply appear.
- **Myth & History:** the unlocked entries, each labelled *Myth* or *History* above its text.
  - An unread entry has a gold dot. Selecting it calls `GameState.mark_myth_read`. Opening the tab selects the first
    unread entry.
  - The red badge (the unread count) sits on the tab and on the HUD's Scroll button.
- Long lists and long notes scroll, with a parchment-and-terracotta scroll bar.

**Potter's Eye.**
- `GameUI.open_potters_eye(id)` is called by an `INSPECT_ZOOM` hotspot, Examine Again, E (the last close-up) or the
  console. It closes the City Map and the Scroll, hides the satchel and plays `ui_potters_eye`.
- It closes with Esc, E, a right click or Close, and also when the room changes or a conversation starts.
- Layout: the picture area (256×192) on the left; the "Clues to find" checklist with "Found N of M" on the right; and a
  remark strip at the bottom, where Itaios's and Melo's lines show with their names in their colours (voice clips as in §17).
- The picture is `image`, or `art/backgrounds/insp_<id>.png`, drawn at its own size and centred. While it is missing,
  the overlay shows the `PixelBlockout` child of `Blockouts` named after the inspection, or the usual checkerboard.
- Clicks on the picture:
  - Inside a detail's circle, the first time: GameState records it, sparkles and `ui_sparkle` play, its clue and myth are
    awarded with notes, its flag is set, the checklist ticks it, and its lines play. The last one also plays
    `complete_lines` and sets the inspection's `sets_flag`.
  - On a detail already found: its lines play again.
  - Anywhere else: the current remark is skipped.
- Found details stay found, because they are part of `GameState.to_dict()`.
- The SmartCursor is the glowing golden glass (`SmartCursor.VERB_INSPECT`) over the picture, named after a found
  detail when it is over one.

**Melo's hints.**
- `GameUI.request_hint()` asks `HintSystem.next_hint()`. The current objective is the first in `hints.json` whose
  `available_when` all hold and whose `done_when` do not all hold.
- Each hint gives the next tier: 1 a nudge, 2 a myth clue, 3 the next step. Tier 3 repeats. With no objective left,
  the `all_done` lines play.
- The tier goes back to 1 when a flag, clue or item changes, when the state resets, and when the current objective
  changes. The HUD's pips show how many tiers have been given (`hints_given_changed`).
- A hint plays `ui_hint` and is said as subtitles. H is ignored while a hint is still being said; any other subtitle
  is cut short.

**Send Melo.** On a `MELO_REACH` hotspot, Melo flies to the walk marker. Then `BaseRoom.celebrate_melo()` makes her hop
(`Melo.flutter()`) inside a gold `SparkleBurst` with `ui_sparkle`. She gives `gives_item_id` and `gives_clue_id`,
says her lines and flies back, or flies back and starts `conversation_id`.

**Driada Sense.**
- `GameUI.use_driada_sense()` calls `BaseRoom.use_driada_sense()`. It is ignored while one is running, during a
  conversation, while the Scroll, Potter's Eye, City Map or DebugConsole is open, and during room fades.
- A ring of golden olive leaves grows from Melo (`Melo.get_body_center()`) over 0.9 s, and `ui_driada_sense` plays.
  As the ring reaches each active hotspot, a small sparkle burst pops and a dashed, twinkling outline appears around
  its collision shape. Hidden hotspots are skipped. Everything lasts 3.5 s and fades over the last 0.6 s.
- A hotspot with `has_mythic_magic` gets a pulsing purple-and-gold outline and purple sparkles. The first one
  the ring reaches plays `ui_mythic_magic` and Melo's next `driada_sense.magic` line, and sets its `magic_sensed_flag`.
  A room without magic shows only gold.
- `BaseRoom.driada_sense_started(found_magic)` is emitted when it starts.

**Sample wiring (Chapter 1).** The Stage 4 samples this table listed were replaced in Stage 7. Chapter 1 now uses these
features in the Pavilion: the shard's close-up (`inspect_forged_shard`), the rafters' real magic, which Driada Sense
finds, and Send Melo to the rafters for the scroll scrap (§22).

---

## 20. Flashbacks, Mini-Games, Chapter Complete & the Chapter 1 Slice (built in Stage 5)

**How the pieces fit.**

| Piece | Job |
|---|---|
| `FlashbackOverlay` (layer 30) | The storybook flashback viewer. One for the whole game, in `GameUI` (`GameUI.flashback`). |
| `MiniGameManager` (layer 30) | Opens a mini-game scene as a modal overlay, keeps unfinished progress, and hands out the rewards. In `GameUI` (`GameUI.minigames`). |
| `MiniGame` (`src/core/MiniGame.gd`) | The base class of every mini-game scene. |
| `VaseReconstructionMiniGame` | Chapter 1's mini-game (`scenes/minigames/`, `src/minigames/`). |
| `RemarkStrip` (`src/ui/RemarkStrip.gd`) | A parchment strip that shows the partners' remarks one line at a time, with voice clips. Used by mini-games. |
| `ChapterComplete` (layer 40) | The "Chapter complete!" banner. In `GameUI` (`GameUI.chapter_complete`). |
| `TheEnd` (layer 40) | The game's last screen (Stage 11). In `GameUI` (`GameUI.the_end`). |
| `GameUI` | `open_flashback(id)`, `open_minigame(id)`, `show_chapter_complete(chapter)`, and since Stage 11 `show_the_end()`. `is_modal_open()` is also true while one of these is open, so the room ignores clicks and keys. |
| `tools/validate_data.py` | Checks every data file before the game runs (below). |

**Flashbacks** (`data/chN/flashbacks.json`, §10).
- A hotspot's `flashback_id` opens one after the hotspot's lines, until it has been watched (§17). `GameUI.open_flashback(id)`
  and the console's `flashback <id>` open one directly. None opens during a conversation, a room fade or with no room.
- It closes the City Map and the Scroll, hides the satchel and plays `ui_flashback` (a harp run).
- Layout: "A memory: {title}" at the top, the help line top left, **Skip** top right, the 320×180 panel in the middle
  (drawn at its own size, never scaled), one dot per panel under it, and the caption box at the bottom.
- Captions type at 40 characters per second, like the DialogueBox. A left click, Space, Enter or gamepad A finishes the
  line, then goes on. After a panel's last line the page turns (`ui_page_turn`) to the next panel.
- Voice clips play from `audio/voice/chN/<line_id>.ogg` on the Voice bus; a missing clip plays the chirp (§7).
- Watched to the end, or closed with Skip or Esc: `sets_flag` is set, `myth` is unlocked with a HUD note, and
  `finished(flashback_id)` is emitted. Closing any other way (a room change, the console) does not count as watched.

**Mini-games** (`data/chN/minigames.json`, §10).
- **Making one:**
  1. Make a scene `scenes/minigames/<Name>.tscn` whose root is a full-screen (480×270) `Control`, with the script
     `src/minigames/<Name>.gd`, which `extends MiniGame`.
  2. Add a record to `data/chN/minigames.json` with `"scene": "<Name>"`.
  3. Give a hotspot its `minigame_id` (§17), or open it with `GameUI.open_minigame(id)`.
- **The base class** (`MiniGame`):
  - The manager calls `begin(record, progress)`, which calls the subclass's `_begin(progress)`.
  - A subclass overrides `get_progress()` (what to keep if the player leaves), `get_cursor_verb()`, `get_hover_label()`
    and `solve_instantly()` (for the console).
  - It calls `_mark_solved()` once when the puzzle is done, `_request_continue()` when the player is ready to go back,
    and `_request_leave()` to stop early.
  - Helpers: `get_setting_float()`, `get_setting_bool()` and `get_setting_array()` read the record's `settings`;
    `next_beat(situation)` takes turns through the record's `lines`; `ui_text(key)` reads `data/ui/minigames.json`.
  - Calling `_begin_if_run_alone()` at the end of `_ready()` lets the scene start itself with F6.
- **The manager** (`MiniGameManager`): `launch(id)`, `close()`, `is_open()`, `get_game()`, `get_saved_progress(id)` and
  `forget_progress(id)`. Signals: `opened`, `closed` and `completed(minigame_id)`.
  - While a mini-game is open, Itaios stops, Melo comes back to his side, the satchel hides and the room ignores clicks.
  - Solved: `sets_flag` is set and `consumes_item` leaves the satchel at once, so nothing is lost if the game closes.
  - Continue: the overlay closes, `gives_clue` and `gives_myth` are awarded with HUD notes, `completed` is emitted and
    `follow_up_conversation` starts.
  - Leave, Esc or a room change: the progress is kept until the game closes (or the state resets) and given back next time.

**The Vase Reconstruction** (`ch1_vase_reconstruction`).
- Layout: the title, "Pieces: N of M" and the instructions along the top; the faint dotted outline of the amphora on the
  left and the loose shards on the right; the remark strip at the bottom left; and the buttons **Ask Melo for Help**,
  **Turn pieces** and **Leave** (then **Continue**) at the bottom right.
- The picture is `art/backgrounds/mg_<id>.png` (up to 280×176, transparent around the pot), through AssetLoader. While it
  is missing, a built-in pale-clay amphora (100×150, drawn in code) stands in. Its `motif` setting (Stage 7) paints
  Eris's golden apple on it (the default) or Chapter 1's lopsided chicken.
- The picture is cut along jagged lines into four bands across the pot. `row_splits` says how many shards each band
  breaks into (default `[1, 2, 2, 2]`, 7 shards). Every pixel belongs to exactly one shard, so the pieces always fit.
- Dragging (left mouse) lifts a shard with `sfx_piece_lift`. Within `magnet_radius` (30 px) of its spot it is pulled
  gently towards it. Dropped within `snap_tolerance` (16 px), it clicks in with `sfx_clay_clink` and sparkles, and the
  `snap` lines take turns. Dropped anywhere else, it stays there (inside the play area).
- **Turn pieces** starts off (`rotation_default`). Switched on, the loose shards turn by quarter turns, and a right click
  or **R** turns the shard under the mouse. Only upright shards click in. Quarter turns keep the pixel art square (§3).
- **Ask Melo for Help** floats the loose shard nearest its spot along a gentle arc into place, with her `help` lines.
- Line situations: `intro` (the first time), `resume` (coming back), `snap`, `help` and `complete`.
- The last shard plays the "Aha!" chime and the `complete` lines, and the Leave button becomes Continue.

**The Agora Pipe** (`ch2_agora_pipes`, Stage 8, `AgoraPipeMiniGame`).
- Layout: the title, "Echo: N of M pipes" and the instructions along the top; in the middle a cut-away of the ground,
  with the Bouleuterion and its bronze bell inlet on the left, the board, and the Herma on the right; the remark strip at
  the bottom left; and **Ask Melo for Help** and **Leave** (then **Continue**) at the bottom right.
- Everything is drawn in code with whole-pixel rectangles (earth, terracotta pipes with collars, gold rivets), so it
  needs no picture.
- The board is `columns` × `rows` tiles (6 × 5 = 30, up to 32×32 pixels each). The `path` tiles (10 in Chapter 2) are
  the route from the inlet to the outlet; each starts turned the wrong way. The other tiles are decoy elbows, straights
  and T-pieces, turned at random (a fixed seed, so the board is the same every time).
- A left click turns a tile a quarter turn clockwise; a right click, or **R** over a tile, turns it back. Quarter turns
  keep the pixel art square (§3). A tile turning plays `sfx_piece_lift`.
- The echo spreads from the inlet through every pipe whose openings meet. Those pipes glow teal, and a pulse runs along
  them like a sound wave. Each time it reaches further along the route, `sfx_clay_clink` plays with a sparkle.
- **Ask Melo for Help** turns `help_locks` (2) route tiles the right way and locks them with gold rivets: the
  `tricky_tiles` first, then any other wrong route tiles. Locked tiles no longer turn.
- When the echo reaches the Herma: the "Aha!" chime, sparkles, "The echo is through!", the `complete` lines, and Leave
  becomes Continue.
- Leaving keeps the tile turns and locks (`get_progress()`), in the save too. Line situations: `intro`, `resume`,
  `help` and `complete`.

**The Constellation Dome** (`ch3_constellation_dome`, Stage 9, `ConstellationDomeMiniGame`).
- Layout: the title, "Rings aligned: N of M" and the instructions along the top; the Sky Dome on the left (three bronze
  rings around the North Star, on a night sky); Kleobulina's **Golden Scroll** on the right, a star chart showing where
  each constellation belongs, with its name; the remark strip at the bottom left; and **Ask Melo for Help** and
  **Leave** (then **Continue**) at the bottom right.
- Everything is drawn in code (the bronze rings, the twinkling stars, the scroll), so it needs no picture. The Golden
  Scroll's heading is the item's name from `items.json`.
- `rings` lists 1 to 3 rings, from the inside out. Each carries constellations (`ursa_major`, `lyra`, `pegasus` and
  `orion` are drawn in code) and starts `start` steps away from home; one turn is `steps` steps (12, so 30° each).
- A left click on a ring turns it one step clockwise; a right click, or **R** over a ring, turns it back. The turn
  animates, and every star is drawn at a whole pixel (§3). A turn plays `sfx_piece_lift`, and hovering a ring names it
  ("Turn the Lyra & Pegasus ring").
- When a ring is back home it **locks**: a gold rim, gold lines from its stars to the North Star, sparkles, its own
  chord (`AudioManager.SOUND_STAR_CHORDS`: C, F, then G major) and a `snap` remark (Melo's `help` remark when she
  turned it). A locked ring no longer turns.
- **Ask Melo for Help** turns the next ring in `help_order` (the outer ring first in Chapter 3) the short way home and
  locks it.
- When every ring is locked: the "Aha!" chime, "The sky is aligned!", the `complete` lines, and Leave becomes Continue.
- Leaving keeps each ring's turn and lock (`get_progress()`), in the save too. Line situations: `intro`, `resume`,
  `snap`, `help` and `complete`.

**The Olympian Crest Lock** (`ch4_olympian_symbols`, Stage 10, `OlympianSymbolsMiniGame`).
- Layout: the title, "Symbols matched: N of M" and the instructions along the top; Athena's round golden crest on the
  left (a rim, an olive wreath in the middle, one socket per Olympian on a ring, and each god's name on a plaque outside
  it, clockwise from the top); a parchment tray on the right with the symbols and a box that explains what is pointed
  at; the remark strip at the bottom left; and **Ask Melo for Help** and **Leave** (then **Continue**) at the bottom
  right.
- Everything is drawn in code: the crest, and each symbol as a 16×16 pixel picture shown at 1× or 2×, never at an
  in-between size (§3). It needs no picture.
- `olympians` lists up to 8 gods (Chapter 4: Zeus, Hera, Athena, Hermes, Apollo, Hephaestus, Aphrodite and Poseidon).
  Pointing at a god shows their `domain` (the clue to their symbol); pointing at a symbol shows its `symbol_name`.
- Drag a symbol onto a socket, or click it to pick it up and click a socket. A right click, or a click anywhere else,
  puts it back. Picking one up plays `sfx_piece_lift`.
- A right match locks: its own bell (`AudioManager.SOUND_CREST_CHIMES`, a note higher each time), sparkles, the
  plaque turns gold, and a `snap` remark. A wrong match is gentle: the socket shakes, `ui_wrong_clue` plays, a `wrong`
  remark, and the symbol goes back to the tray, with no penalty.
- **Ask Melo for Help** flies the next unmatched symbol in `help_order` to its god (0.55 s) and locks it, with a `help`
  remark.
- When all are matched: the "Aha!" chime, the crest shines, "The Crest Gate is open!", the `complete` lines, and
  Leave becomes Continue.
- Leaving keeps the matched symbols (`get_progress()`: `{"placed": [olympian IDs]}`), in the save too. Line
  situations: `intro`, `resume`, `snap`, `wrong`, `help` and `complete`.

**The Three Owls Harmony Lock** (`ch5_three_owls_lock`, Stage 11, `AcropolisVaultMiniGame`).
- Layout: the title, "Lock pieces: N of M" and the instructions along the top; the round stone lock of Athena's vault on
  the left (a rim, the olive-leaf ring, one niche per relic with its gift on a plaque, and an owl-marked centre); a
  parchment tray on the right with the relics, Athena's seal in a gold-rimmed slot below them, and a box that explains
  what is pointed at; the remark strip at the bottom left; and **Ask Melo for Help** and **Leave** (then **Continue**) at
  the bottom right.
- Everything is drawn in code: the lock, and each relic and the seal as a 16×16 pixel picture shown at 1× or 2×, never at
  an in-between size (§3). It needs no picture. The seal's name is the `seal_item`'s name from `items.json`.
- `relics` lists 1 to 3 relics, clockwise from the upper left (Chapter 5: the Grand Panathenaic Amphora for Craft, the
  Silver Owl Coin Stamp for Civic Trust and the Bronze Astrolabe for Knowledge). Pointing at a niche shows its gift;
  pointing at a relic or the seal shows its name. The pieces are the relics, the ring and the seal (5 in Chapter 5).
- Drag a relic onto a niche, or click it to pick it up and click a niche. A right click, or a click anywhere else, puts
  it back. Picking one up plays `sfx_piece_lift`. The right niche locks it with a bell (`SOUND_CREST_CHIMES`: C, E, then
  G) and sparkles, and a `snap` remark. A wrong niche is gentle: it shakes, `ui_wrong_clue` plays, a `wrong` remark, and
  the relic goes back to the tray.
- The olive-leaf ring has `ring_steps` steps (8) and starts `ring_start` steps out (3). A left click turns it one step
  clockwise; a right click, or **R** over it, turns it back. The turn animates the short way, and every leaf is drawn
  at a whole pixel. At step 0 it locks: the first star chord (`SOUND_STAR_CHORDS`), sparkles and a `ring` remark. A
  locked ring no longer turns.
- The seal goes in the centre **last**. Before the relics and the ring are done, it shakes back with a `seal_early`
  remark. Placed, it rings the high C.
- **Ask Melo for Help** does the next piece in `help_order` (relic IDs, `"ring"` and `"seal"`; the seal only once the
  rest is done): a relic or the seal flies to its place (0.55 s), or the ring turns home, with a `help` remark and
  `ui_hint`.
- While it is unsolved the lock rumbles now and then: the picture trembles by one pixel and a little dust falls, less
  often as pieces go in. Gentle, never scary (§2).
- When every piece is in: the "Aha!" chime, the lock glows, "The vault is in harmony!", the `complete` lines, and Leave
  becomes Continue. `consumes_item` (the seal) leaves the satchel at once.
- Leaving keeps the pieces (`get_progress()`: `{"placed": [relic IDs], "ring": step, "ring_locked", "seal"}`), in the
  save too. Line situations: `intro`, `resume`, `snap`, `wrong`, `ring`, `seal_early`, `help` and `complete`.

**Painted parts** (Stage 12). The four puzzles drawn in code use the mini-game's picture (`art/backgrounds/mg_<id>.png`)
when it exists, through `MiniGame.load_art()` (null while it is missing, which is still listed as missing) and
`MiniGame.art_region()` (one region of it). Each falls back to its own drawing, piece by piece. The layouts are fixed
(§27): the pipe tiles are a 32×32 strip (straight, elbow, T, cross, stone, glow); the Sky Dome is one picture that
fades in once the rings are aligned; the medallions are 32×32 pictures in a row with 16×16 copies under them; the vault
picture is the painted lock (150×180) followed by the amphora, coin stamp, astrolabe and seal in the same 32 + 16
layout, and the lock fades in once it is in harmony. The Vase Reconstruction cuts its picture into shards, as before.

**Chapter Complete.**
- `data/chN/chapter.json` names the chapter's `complete_flag`. When that flag becomes set, `GameUI` waits until no
  conversation, overlay, City Map or room fade is in the way, then shows the banner with `ui_chapter_complete`. It shows once per game.
- The banner: "Chapter {number} Complete!", the chapter's title, Itaios and Melo side by side in identical portrait frames
  (happy), "Clues found" and "Stories found" (out of the chapter's own `clues.json` and `myths.json`), the time played,
  and a line about the next chapter.
- **Keep exploring** (or Esc) closes it. **Play again** resets GameState and starts again in the first room. The console's
  `chapter` shows it at any time.
- Since Stage 8, when the next chapter's `chapter.json` names a `first_room` that exists, the banner says
  "Their next case: Chapter N, <title>!" and shows a third button in the middle, **On to Chapter N!**
  (`next_chapter_requested`). `GameUI` then removes the satchel items of other chapters and takes the partners to that
  room; the auto-save after the room change saves the new chapter. Otherwise it says "Itaios and Melo will return in
  Chapter N!" with the two buttons.
- Since Stage 9, a chapter's `chapter.json` may name the next chapter before it is built (`next_title`). While the next
  chapter has no `first_room`, the banner then says "Their next adventure: Chapter N, <next_title>!" (`next_teaser`)
  with the two buttons. Chapter 3 named "Mount Olympus" until Stage 10 built Chapter 4, and Chapter 4 named "The
  Acropolis" until Stage 11 built Chapter 5.
- Since Stage 11, the next chapter's `chapter.json` may list `start_items`: when **On to Chapter N!** is pressed, those
  items stay in the satchel, or are given if missing, and every other earlier item is left behind as before. Chapter 5
  brings Athena's Olive-Leaf Seal.
- Since Stage 11, the game's last chapter (`"finale": true`, Chapter 5) never shows the banner: its last conversation
  opens THE END instead (below). In that chapter the console's `chapter` shows THE END.
- Since Stage 6, completing the chapter also counts as a solved puzzle (an auto-save), and **Play again** keeps the
  same profile slot, so the fresh game replaces the finished one at the next auto-save (§13 Q34). Achievements are kept.

**THE END** (Stage 11, `TheEnd`, layer 40).
- `GameUI.show_the_end()` opens it, when a conversation line with `open_ending` has been said (§18; Chapter 5's Final
  Curtain Call) or with the console's `chapter` in the finale chapter. It does nothing without a room on screen or while
  it is already open.
- The room fades to warm sunrise gold (1.5 s), then the last screen fades in over it (1.3 s) with
  `ui_chapter_complete`: a sunrise over the Acropolis, "THE END" in gold, Itaios and Melo side by side in identical
  portrait frames (happy, §6), and one button, **Return to Title**. There is **no credits roll**.
- The picture is `art/backgrounds/bg_the_end.png` (480×270) through AssetLoader; while it is missing, a sunrise is painted
  in code. The text is `data/ui/the_end.json` (`heading`, `return_button`).
- A left click, Space or Enter during the fade shows the whole screen at once; then only the button reacts. Esc does
  nothing, so the Settings menu does not open over it. The satchel hides and the room ignores clicks and keys while it is
  open (`is_modal_open()`).
- **Return to Title** saves the profile and goes back to the title screen (`SaveManager.return_to_title()`), as the
  Settings menu's **Title screen** does. The finished profile stays in the last room (§13 Q85).

**The Chapter 1 vertical slice** that Stage 5 built was replaced in Stage 7 by the full chapter. §22 has its walkthrough,
§23 has Chapter 2's, §24 Chapter 3's, §25 Chapter 4's and §26 Chapter 5's.

**`tools/validate_data.py`** (Python 3 standard library only, in `tools/`, which Godot ignores).
- Run `python3 tools/validate_data.py` from the project folder after every data change. It prints one line per problem
  (`ERROR` or `WARNING`, with the file and the entry) and a summary, and exits with 1 if there are errors.
- It checks:
  - **Syntax:** strict UTF-8 JSON with no duplicate keys, comments or trailing commas (it suggests which).
  - **Unique IDs** across all chapters (items, clues, myths, suspects, inspections, rooms, hotspots, flashbacks,
    mini-games, hint objectives and conversations), and **unique `line_id`s** in every file.
  - **References:** every item, clue, myth, inspection, conversation, flashback, mini-game, room and speaker ID, and
    every node a conversation can go to, must exist. A conversation's file name must equal its `conversation_id`.
  - **Schemas:** the keys and types of §10 and §18, choice menus that could show more than 4 choices, nodes that can
    never be reached, and mini-game instructions longer than about 36 characters.
  - **Room scenes:** each `Hotspot` in `scenes/rooms/chN/*.tscn` must be listed in `rooms.json`, and the items, clues,
    inspections, conversations, flashbacks, mini-games and door targets it names must exist.
  - **Flags** that are tested somewhere but never set by anything (a warning: a dead end).
  - **`project.godot`:** the six autoloads of §4 are registered as global singletons (the `*`) at
    `res://src/autoload/<name>.gd`, in §4's order, and their scripts have no `class_name`; `run/main_scene` is set to a
    scene that exists (the title screen). Without the autoloads, Godot cannot compile any script that uses one, and the
    Output panel fills with hundreds of `Identifier "AudioManager" not declared in the current scope` parse errors.
- `--assets` also lists missing art and audio as warnings, `--release` makes them errors (§12), and `--quiet` prints
  errors only.

---

## 21. Saving, Title Screen, Settings & Achievements (built in Stage 6)

**How the pieces fit.**

| Piece | Job |
|---|---|
| `SaveManager` (autoload, after AudioManager) | The three profile slots, silent auto-save, `settings.cfg`, applying the settings, and F11 / Alt+Enter everywhere. |
| `AchievementManager` (autoload, before SceneRouter) | Loads `data/achievements.json`, records play statistics, unlocks achievements, saves them in the profile, and calls the two store stubs. |
| `TitleScreen` (main scene, layer 40) | New Adventure, Continue, Profiles, Settings and Quit, plus the name and confirm dialogs. Background: `TitleBackdrop`. |
| `SettingsMenu` (layer 40) | The Settings scroll. One in `GameUI` (Esc or the HUD gear in a room), one in `TitleScreen`. |
| `AchievementToast` (layer 10, in `GameUI`) | The "Achievement unlocked!" card. Cards queue up and wait for a clear room. |
| `GameFonts` (`src/core/GameFonts.gd`) | The Readable font: a Theme given to registered text controls while the setting is on. |
| `GameUI` | `open_settings()`, `is_settings_open()`, `get_save_data()` / `load_save_data()`, `set_menu_cursor()` (lends the SmartCursor to the title screen) and `close_everything()`. |

**Save files** (`user://saves/slot_<n>.json`, n = 1–3; JSON written with `JSON.stringify`):

| Key | Holds |
|---|---|
| `format`, `save_version`, `game_version` | `"itaios_and_melo_save"`, the file layout version (1), and `application/config/version` |
| `profile` | `{"name", "created_unix"}`: the detective name (at most 14 characters; "Detective N" if left empty) |
| `summary` | `{"chapter", "room_id", "playtime_seconds", "saved_unix"}`: what the Profiles panel shows, without loading the game |
| `game_state` | `GameState.to_dict()` (§17): items, clues, suspects, myths, read myths, found details, flags, map rooms, playtime |
| `dialogue` | `DialogueManager.get_save_data()`: the choices already asked (faded in menus) |
| `ui` | `GameUI.get_save_data()`: the last Potter's Eye close-up (for E) and every half-done mini-game's pieces |
| `achievements` | `AchievementManager.to_dict()`: unlocked IDs with their times, statistics and counted keys |

- Values that JSON cannot keep exactly (whole numbers, `Vector2`, `Vector2i`, dictionaries with number keys) go through
  `SaveManager.encode_value()` / `decode_value()`. Mini-game progress uses them.
- **Safe writing:** the new save goes to `slot_n.json.tmp`, the previous file becomes `slot_n.json.bak`, then the `.tmp`
  takes its place. If `slot_n.json` cannot be read, the `.bak` is used (one red error). If neither can, the slot shows
  "This save could not be read" and can be deleted or replaced. Nothing crashes.
- A save is loaded room-first: GameState, then conversations and the UI, then the partners fade into the saved room at
  its `Default` entry (an unknown room falls back to the start room).

**Auto-save.** A profile is "active" from New Adventure, Continue or Play until it goes back to the title.
- `SaveManager.request_autosave(reason)` asks for a save. It happens on the first frame the game is **settled**:
  a profile is active, a room is on screen, and there is no fade, conversation, flashback or mini-game.
- Requests come from: every finished room change, `notify_puzzle_solved(id)`, a new achievement, and a new game. A save
  also happens when the window closes (if settled) and before going back to the title.
- **Solved puzzles** (`notify_puzzle_solved`): a mini-game solved, a Potter's Eye close-up finished, the right item used
  on a `USE_TARGET`, two items combined, the right clue presented, and a chapter completed. **A new puzzle type must
  call `SaveManager.notify_puzzle_solved("<kind> <id>")` when it is solved.**
- With no active profile (a room run with F6, Diagnostics) nothing is ever written.

**Profiles** (TitleScreen):
- **New Adventure:** the very first time it goes straight to the name box for slot 1. Otherwise it shows the slot
  picker. An occupied slot asks before it is replaced. The old adventure stays on disk until the new game's first
  auto-save.
- **Continue:** the slot saved most recently. It is disabled when there is none.
- **Profiles:** Play, Rename and Delete per slot. A damaged slot offers Delete.
- `SaveManager.start_new_game(slot, name)`, `load_slot(slot)`, `delete_slot(slot)`, `rename_slot(slot, name)`,
  `get_slot_summary(slot)`, `get_latest_slot()`, `has_any_save()`, `get_active_slot()`, `return_to_title()`.
  Signals: `profiles_changed`, `game_saved(slot)`, `game_loaded(slot)`, `puzzle_solved(id)`.

**Settings** (`user://settings.cfg`, a ConfigFile; the key `"<section>/<key>"` is the section and key):

| Setting key | Values (default first) | What it does |
|---|---|---|
| `audio/master_volume`, `audio/music_volume`, `audio/sfx_volume` | 1.0 … 0.0 | `AudioManager.set_bus_volume()` on Master, Music, SFX |
| `accessibility/text_speed` | `normal`, `slow`, `instant` | Typing speed ×1, ×0.5, or whole lines. On `slow`, self-advancing lines stay ×1.5 longer |
| `accessibility/readable_font` | `false`, `true` | `GameFonts.refresh_all()` |
| `display/window_mode` | `windowed`, `borderless_fullscreen` | `DisplayServer.window_set_mode()` (FULLSCREEN is borderless) |
| `display/integer_scale` | `true`, `false` | `Window.content_scale_stretch`: INTEGER or FRACTIONAL (§3) |

- Read them with `SaveManager.get_setting(key)` and the helpers `get_text_speed_scale()`, `is_text_instant()`,
  `get_reading_time_scale()`, `is_readable_font()`, `is_fullscreen()`. Change them with `set_setting(key, value)`.
  The value is checked, applied at once, saved half a second later, and `settings_changed(key)` is emitted.
- A broken or missing `settings.cfg` means the defaults (one red error if it exists but cannot be read).
- **New text boxes** should follow the settings:
  - Multiply typing speed by `get_text_speed_scale()` and finish at once when `is_text_instant()`.
  - Multiply self-advancing reading times by `get_reading_time_scale()`.
  - Call `GameFonts.register(control)` on reading text (on a container, it covers everything inside).
  - Set font sizes with `add_theme_font_size_override`, never inside a font, so the readable font keeps the same sizes.

**The Readable font** (`GameFonts`): `art/ui/ui_font_readable.ttf` (+ optional `_bold.ttf`) through
`AssetLoader.load_font()`; otherwise a `SystemFont` (Atkinson Hyperlegible, OpenDyslexic, Lexend, Verdana, Tahoma,
Segoe UI, Helvetica Neue, Arial, DejaVu Sans), falling back to Godot's own font. Italics are drawn upright; bold stays
bold. Registered today: DialogueBox text, choices and notes; Subtitles; RemarkStrip; FlashbackOverlay captions; Potter's
Eye remarks; the Detective Scroll's prompt, list, header and details.

**Achievements** (`data/achievements.json`, §10):

| Key | Required | Meaning |
|---|---|---|
| `id` | yes | snake_case, unique |
| `name`, `description` | yes | Shown on the card (name) and for the stores |
| `trigger` | yes | What unlocks it (below) |
| `icon` | no | A file name in `art/ui/` without `.png` (default `ui_ach_<id>`, 16×16; a laurel wreath while missing) |
| `hidden` | no | `true` for a secret achievement (for the store dashboards) |
| `steam_api_name` | no | Default `ACH_<ID IN CAPITALS>` |
| `epic_id` | no | Default the ID |

| Trigger | Keys | Unlocks when |
|---|---|---|
| `flag` | `when`: a flag condition or a list (all must hold, `!flag` allowed) | the condition holds |
| `count` | `of`: `clues` or `myths`; `chapter`? (`ch1`…); `all`? (needs a chapter); `at_least`? (default 1) | that many found (in that chapter), or all of the chapter's |
| `stat` | `stat` (below); `at_least`? (default 1) | the statistic reaches the number |

Statistics (`AchievementManager.record(stat, key)`; with a key, each key counts once):

| Stat | Recorded by |
|---|---|
| `hotspots_used` | BaseRoom, when the partners reach a hotspot that is not a door (key: hotspot ID) |
| `hints_asked` | GameUI, every hint Melo gives |
| `driada_sense_used` | BaseRoom, every Driada Sense |
| `mythic_magic_sensed` | BaseRoom, when Driada Sense reveals magic (key: hotspot ID) |
| `clues_presented_right` | AchievementManager, on DialogueManager's `clue_presented` with the right clue (key: conversation/clue) |
| `inspections_completed` | PottersEyeOverlay, when a close-up's last detail is found (key: inspection ID) |
| `minigames_solved` | MiniGameManager, when a mini-game is solved (key: mini-game ID) |

- Achievements are checked whenever flags, clues or myths change, or a statistic is recorded. They belong to the
  **profile**: a new adventure starts with none, and loading a profile restores its own without showing cards again.
- `unlock(id)` emits `achievement_unlocked(id)` (the card), asks for an auto-save, and calls `_sync_steam(id)` and
  `_sync_epic(id)`. Loading a profile calls both for every unlocked achievement again (quietly), so unlocks earned offline
  reach the store.
- **PLATFORM HOOKS.** `_sync_steam()` and `_sync_epic()`, at the end of `AchievementManager.gd`, are the only code that
  will ever talk to a store. Today they only print in debug builds. `EXPORT_GUIDE.md` §7 explains how to fill them in
  once §13 Q1 is decided.

**The title screen.**
- **Art:** `art/backgrounds/bg_title.png` (480×270) replaces the painted backdrop. `art/ui/ui_title_logo.png` (up to 300×64)
  replaces the text logo. `art/characters/<id>/<id>_idle.png` for **both** partners puts them beside the menu (first
  frame; Melo bobs).
- **Music:** `audio/music/mus_title.ogg`. Text: `data/ui/title_screen.json`. Since Stage 13 the heading is **Blame the
  Gods!** (`title`), the menu buttons are drawn by `PixelUI.make_menu_button_box()`, and every dialog and panel is
  centred by a dim and a CenterContainer (§28).
- **Input:** Esc closes the open dialog or panel. Keyboard and gamepad move between buttons (`ui_*` actions).
- It borrows the persistent SmartCursor as a plain arrow (`GameUI.set_menu_cursor(true)`), so the cursor looks the same
  everywhere.

---

## 22. Chapter 1: The Case of the Backwards Stamp (built in Stage 7)

Chapter 1 is the owner's QA'd script and JSON pack, in seven rooms. Its data is in `data/ch1/` (`data/ch1/README.md`
lists the files) and its rooms are in `scenes/rooms/ch1/`. The script's words are used exactly. Long speeches are split at
sentence ends into two lines by the same speaker, so every line fits the DialogueBox. The pack's stage directions and
pronunciation notes are kept on each line (`direction`, `pronunciation_notes`, §10) but never shown.

**The rooms.** Each room joins the City Map the first time the partners walk in. Only the House is on the map at the
start (§13 Q42).

| Room (`room_id`) | Map pin | Ways out | Hotspots (type) | Notes |
|---|---|---|---|---|
| Itaios's House (`ch1_house`) | 70, 100 | Front door → Olive Lane (needs `ch1_got_apron`) | Mother (TALK), Cracked Bowl, Satchel (PICKUP, needs Driada Sense), Apron on the Rafter (MELO_REACH) | The tutorial. Arrival cutscene `ch1_mother` |
| Sunlit Olive Lane (`ch1_olive_lane`) | 58, 165 | House (left); Workshop (right, needs `ch1_heard_hector_shout`) | Melo's Olive Tree (flashback), Shrine of Athena (conversation) | |
| Meidias's Workshop (`ch1_workshop`) | 150, 158 | Olive Lane (right); Courtyard (left) | Fresh Clay (PICKUP), Shelf of Pigment Jars (a story), Wobbly Kiln Amphora (GAG), Half-Finished Owl Sketch, Arched Window, Meidias's Workbench (the mini-game), Chicken Decoy Amphora (after the mini-game) | 640 wide. Arrival cutscene `ch1_arrest`; NPCs Hector and Meidias leave after it |
| Kerameikos Courtyard (`ch1_courtyard`) | 150, 108 | Workshop (left); Pigment Alley (middle); Dipylon Gate (right) | Exekias (TALK), Clay Settling Pit, Drying Amphorae (GAG) | |
| Dipylon Gate (`ch1_dipylon_gate`) | 112, 84 | Courtyard (left); Pavilion (right, needs `ch1_hector_allowed_pavilion`) | Guard Hector (TALK), Meidias (TALK) | |
| Festival Display Pavilion (`ch1_pavilion`) | 210, 128 | Dipylon Gate (left) | Broken Clay Shard (INSPECT_ZOOM), Shadowy Rafters (MELO_REACH, real magic), Panathenaic Banner, Bronze Incense Burner (GAG) | Arrival cutscene `ch1_pavilion_arrival` |
| Pigment & Clay Alley (`ch1_pigment_alley`) | 96, 136 | Courtyard (left) | Sarpedon (TALK, the fig trade), Blue Pigment Bowl, Sleepy Alley Goat (GAG) | |

**Walkthrough.** Melo's hints (`data/ch1/hints.json`, 18 objectives) follow this order, but the player need not:
steps 8–11 go in any order, Sarpedon (16–18) can come at any time after the arrest, and steps 13–15 in any order once
the Pavilion is open. Exekias (19) needs steps 13 and 18.

| # | Where | How | What it gives | Flag set |
|---|---|---|---|---|
| 1 | House | Arriving: `ch1_mother` starts by itself | Item `item_honey_figs` | `ch1_house_intro_done` |
| 2 | House | Driada Sense reaches the satchel (`sensed_flag`) | Melo's `sensed` line | `ch1_sensed_house` |
| 3 | House | Satchel (`PICKUP`, `required_flag = ch1_sensed_house`); it gives no item (§13 Q40) | | `ch1_found_satchel` |
| 4 | House | Apron (`MELO_REACH`, `required_flag = ch1_found_satchel`) | Item `item_apron` | `ch1_got_apron` |
| 5 | Olive Lane | Melo's olive tree (`EXAMINE`, `flashback_id = ch1_origin_memory`) | The flashback; myth `myth_driades` | `ch1_saw_origin_flashback` |
| 6 | Olive Lane | Shrine of Athena (`EXAMINE`, `required_flag = ch1_saw_origin_flashback`, conversation `ch1_lane_shrine`) | Myth `myth_athena_olive`; Hector's shout | `ch1_heard_hector_shout` |
| 7 | Workshop | Arriving: `ch1_arrest` starts by itself | Myth `myth_panathenaea`; Hector and Meidias leave; both join Suspects | `ch1_meidias_led_away`, `ch1_saw_arrest` |
| 8 | Workshop | Fresh clay on the wheel (`PICKUP`) | Item `item_soft_clay` | `ch1_took_soft_clay` |
| 9 | Dipylon Gate | Hector (`ch1_hector`): "What are the Guard's orders?" | The Pavilion opens | `ch1_hector_allowed_pavilion` |
| 10 | Dipylon Gate | Meidias (`ch1_meidias_gate`): "Your kiln-stamp was on the ostraka (clay shards)." | Item `item_kiln_stamp` | `ch1_has_real_stamp` |
| 11 | Satchel | Combine `item_kiln_stamp` + `item_soft_clay` (the stamp is kept) | Item `item_real_impression` | `ch1_has_real_impression` |
| 12 | Pavilion | Arriving: `ch1_pavilion_arrival` starts by itself | | `ch1_pavilion_arrived` |
| 13 | Pavilion | Shard (`INSPECT_ZOOM`, `required_flag = ch1_has_real_impression`, close-up `inspect_forged_shard`): details `hs_backwards_stamp` and `hs_pale_clay` | Clue `clue_backwards_stamp` | `ch1_found_backwards_stamp`, `ch1_found_pale_clay`, `ch1_inspected_forged_shard` |
| 14 | Pavilion | Driada Sense reaches the rafters (`has_mythic_magic`, `sensed_clue_id`) | Clue `clue_eris_tingle`; the rafters' own `sensed` lines | `ch1_sensed_eris_magic` |
| 15 | Pavilion | Rafters (`MELO_REACH`, `required_flag = ch1_sensed_eris_magic`) | Item `item_scroll_scrap`, clue `clue_chalk_scroll` | `ch1_found_scroll_scrap` |
| 16 | Pigment Alley | Sarpedon (`ch1_sarpedon`): "Offer him the Honey-Fig Snack.", or use `item_honey_figs` on him (`item_starts`) | The figs are eaten | `ch1_met_sarpedon`, `ch1_fed_sarpedon` |
| 17 | Pigment Alley | Sarpedon: "Pale clay & blue-green chalk" | Clue `clue_cloaked_buyer` | `ch1_asked_sarpedon_buyer` |
| 18 | Pigment Alley | Sarpedon: "Exekias" | The midnight sack | `ch1_heard_midnight_sack`, `ch1_sarpedon_talked` |
| 19 | Courtyard | Exekias (`ch1_exekias`): present `clue_backwards_stamp`. The target needs `ch1_heard_midnight_sack` and `!ch1_exekias_confessed` (§13 Q41) | "Aha!", the confession, item `item_shard_bag` | `ch1_exekias_confessed` |
| 20 | Workshop | Use `item_shard_bag` on the workbench (`USE_TARGET`, `minigame_id = ch1_vase_reconstruction`) | Uses up the bag; the chicken decoy appears on the workbench | `ch1_vase_rebuilt` |
| 21 | Workshop | The follow-up conversation `ch1_decoy_revealed` | Clue `clue_decoy_vase` | `ch1_decoy_revealed` |
| 22 | Dipylon Gate | Hector (opens on `evidence_start`): present `clue_decoy_vase`. Scene 7 (`finale`) | "Aha!" and the finale | `ch1_complete` |
| 23 | – | `chapter.json`'s `complete_flag` is `ch1_complete` | The Chapter Complete banner; achievement `ch1_clear` | |

- Clues: all 5 are needed to finish. Stories: 3 come on the way (steps 5–7). The other 2 are optional: the pigment
  shelf (`myth_kerameikos`) and Hector's "How does the Kerameikos Guard work?" (`myth_asebeia`).
- **Never stuck.** Every locked door or hotspot says what is missing. Without the impression, the shard explains how
  to make one. The kiln-stamp and the impression are never used up. Melo's tier-3 hint always names the exact next
  click. Hector's evidence menu has "Melo, what should we show him?".

**The conversations** (`data/ch1/dialogue/`):

| Conversation | Where and when | Notes |
|---|---|---|
| `ch1_mother` | House: arriving, then Mother on later visits (`again`) | Gives the figs |
| `ch1_lane_shrine` | Olive Lane: the Shrine of Athena (an `EXAMINE` hotspot) | Ends with Hector's shout |
| `ch1_arrest` | Workshop: arriving the first time | Hector's and Meidias's figures leave at "Pame, Citizen Meidias!" |
| `ch1_hector` | Dipylon Gate | 5 topics (two menus); `evidence_start` and the finale once the decoy is found; `after_case` |
| `ch1_meidias_gate` | Dipylon Gate | 4 topics (two menus), the kiln-stamp; `after_case` |
| `ch1_pavilion_arrival` | Pavilion: arriving the first time | |
| `ch1_sarpedon` | Pigment Alley | Starts hungry; the trade (`item_starts`); then 4 topics (two menus) |
| `ch1_exekias` | Courtyard | 3 topics (Midnight sack after Sarpedon), the conditional Present Clue target |
| `ch1_decoy_revealed` | After the Vase Reconstruction (`follow_up_conversation`) | Itaios and Melo, in identical frames |

**Engine additions** (all optional, so earlier content works unchanged):

| Where | What | See |
|---|---|---|
| `BaseRoom` | `arrival_conversation_id`, `arrival_condition` | §16 |
| `Hotspot` | `gives_myth_id`, `sensed_flag`, `sensed_clue_id`; `EXAMINE` + `conversation_id`; item trades; `MELO_REACH` gives once | §17 |
| `DriadaSense` | `hotspot_revealed(hotspot)` signal; `sensed` lines | §10, §19 |
| `DialogueManager` | `item_starts`, `has_item_start()`, `start_with_item()`; conditional `present_clue_targets`; `pronunciation_notes`, `direction` | §10, §18 |
| `Npc` | `hide_when_flag` | §16 |
| `Subtitles` | Strips BBCode and `[greek]` tags (`TextFormat.to_plain`) | §17 |
| `VaseReconstructionMiniGame` | `settings.motif` (`"apple"` or `"chicken"`) | §20 |
| `tools/validate_data.py` | Checks all of the above, plus `chapter.json`'s `pronunciation_guide` | §20 |

**Lines not in the script** (§13 Q38). The game needs these 67 lines, and the script does not have them. Everything else
is the script, word for word. Their `line_id`s are in `data/ch1/` like every other line. Please approve or rewrite them.

| # | Where | Line |
|---|---|---|
| 1 | Mother, later visits | **Mother:** Ela (come on), Itaios—Meidias is waiting! And don't forget your apron. |
| 2 | Hector, evidence menu hint | **Melo:** Open the Clue button and show Hector our rebuilt chicken amphora! |
| 3 | Hector, wrong clue 1 | **Hector:** Hmm. Interesting, apprentice—but that won't convince the Archons! |
| 4 | Hector, wrong clue 2 | **Hector:** Rules are rules—evidence is evidence! And that isn't undeniable evidence. |
| 5 | Exekias, wrong clue 1 | **Exekias:** Hmph! That proves nothing, apprentice. A potter's stamp never lies! |
| 6 | Exekias, wrong clue 2 | **Exekias:** Is that supposed to impress me? My glaze is more interesting than that! |
| 7 | House, cracked bowl | **Itaios:** Black on one side, red-orange on the other. Real Attic red-figure firing! |
| 8 | House, cracked bowl | **Melo:** Fascinating. Truly. Now can we please go? |
| 9 | House, satchel before Driada Sense | **Melo:** Something's hiding under that stool... Let me show you my Driada Sense—press Tab! |
| 10 | House, apron before the satchel | **Melo:** First things first, sleepyhead: where's your satchel? |
| 11 | House, door before the apron | **Itaios:** I can't go to the workshop without my satchel and my apron! |
| 12 | Olive Lane, shrine before the flashback | **Melo:** Athena's shrine can wait a moment. Come say good morning to my tree first! |
| 13 | Olive Lane, workshop door before Hector's shout | **Melo:** What's the rush? Olive Lane is the prettiest street in Athens. Let's look around first! |
| 14 | Workshop, workbench (from the pack's hint text) | **Itaios:** Meidias's workbench has plenty of light for reassembling pottery. |
| 15 | Dipylon Gate, Pavilion before Hector's permission | **Itaios:** We'd better ask Guard Hector before we go anywhere near the crime scene. |
| 16 | Pavilion, rafters after the scrap | **Melo:** Nothing else up here but dust and a very surprised spider. |
| 17 | Pavilion, rafters before Driada Sense | **Melo:** That beam is giving me goosebumps... Let me use my Driada Sense first! |
| 18 | Fallback, item with item | **Itaios:** Those two don't go together—even Meidias wouldn't try that! |
| 19 | Fallback, item with item | **Melo:** Mixing those? That's a recipe for a very confused satchel. |
| 20 | Fallback, item on hotspot | **Melo:** Nope. Not even a Driada (tree nymph) could make that work. |
| 21 | Fallback, item on hotspot | **Itaios:** Hmm, that doesn't belong here. |
| 22 | Potter's Eye intro | **Itaios:** Our real stamp impression on the left, the crime-scene shard in the middle. Let's compare them! |
| 23 | Mini-game, resume | **Melo:** Welcome back! The pieces waited for us. |
| 24 | Mini-game, snap | **Itaios:** Click! A perfect fit. |
| 25 | Mini-game, snap | **Melo:** Ooh, that one was tricky! |
| 26 | Mini-game, snap | **Itaios:** Look, the painted belly is coming together. |
| 27 | Mini-game, snap | **Melo:** We're getting good at this! |
| 28 | Mini-game, help | **Melo:** Here, let me help! Whoosh... right where it belongs. |
| 29 | Mini-game, help | **Melo:** A little Dryad breeze, and... there! |
| 30 | Mini-game, help | **Melo:** Teamwork! This one goes just here. |
| 31 | Hint: sense 1 | **Melo:** Lost something again, sleepyhead? Good thing you know a real Driada (tree nymph)! |
| 32 | Hint: sense 2 | **Itaios:** Dryads can feel everything around them, like roots feeling the soil. Melo's Driada Sense works the same way! |
| 33 | Hint: sense 3 | **Melo:** Press Tab, or right-click my button at the top, to use my Driada Sense! |
| 34 | Hint: satchel 1 | **Melo:** Did you see where my Driada Sense shimmered? |
| 35 | Hint: satchel 2 | **Itaios:** Last night I sat on my stool to sketch... and then? |
| 36 | Hint: satchel 3 | **Melo:** Click your satchel, tucked under the wooden stool. |
| 37 | Hint: apron 1 | **Itaios:** A potter's apprentice can't work without an apron. |
| 38 | Hint: apron 2 | **Melo:** Some things are too high for apprentices... but not for wings! |
| 39 | Hint: apron 3 | **Melo:** Click the apron up on the rafter, and I'll fly up and fetch it. |
| 40 | Hint: tree 1 | **Melo:** Pame (let's go) down Olive Lane! My tree is right on the way. |
| 41 | Hint: tree 2 | **Itaios:** Every Driada (tree nymph) is bound to her tree. Melo's still has the clay smudge from the day we met! |
| 42 | Hint: tree 3 | **Melo:** Go out the door to Olive Lane and click my olive tree. |
| 43 | Hint: shrine 1 | **Itaios:** We always stop at the little shrine on Olive Lane for luck. |
| 44 | Hint: shrine 2 | **Melo:** Athena gave Athens its very first olive tree. Say thank you! |
| 45 | Hint: shrine 3 | **Melo:** Click the Shrine of Athena on Olive Lane. |
| 46 | Hint: workshop 1 | **Melo:** Did you hear Hector yelling? Something's wrong at the workshop! |
| 47 | Hint: workshop 2 | **Itaios:** Meidias's workshop is at the far end of Olive Lane. |
| 48 | Hint: workshop 3 | **Melo:** Walk through the workshop door at the end of Olive Lane. |
| 49 | Hint: clay 1 | **Itaios:** We'll need something soft to press a real stamp into. |
| 50 | Hint: clay 2 | **Melo:** Attic clay is full of iron, and Meidias always has some on the wheel. |
| 51 | Hint: clay 3 | **Melo:** Pick up the fresh clay on Meidias's potter's wheel. |
| 52 | Hint: stamp 1 | **Melo:** Meidias asked us to visit him at the Dipylon Gate. |
| 53 | Hint: stamp 2 | **Itaios:** Dipylon means 'Two Gates.' It's just past the Kerameikos Courtyard. |
| 54 | Hint: stamp 3 | **Melo:** Go to the Dipylon Gate, talk to Meidias and ask about his kiln-stamp. |
| 55 | Hint: permission 1 | **Itaios:** The Pavilion is a crime scene. We should ask before we go in. |
| 56 | Hint: permission 2 | **Melo:** Hector loves rules. Maybe he'll tell us what his orders are? |
| 57 | Hint: permission 3 | **Melo:** Talk to Guard Hector and ask: "What are the Guard's orders?" |
| 58 | Hint: magic 1 | **Melo:** Hector heard cackling up in the Pavilion rafters. Owls don't cackle! |
| 59 | Hint: magic 2 | **Itaios:** If it really was magic, a Driada (tree nymph) would feel it. |
| 60 | Hint: magic 3 | **Melo:** In the Pavilion, press Tab to use my Driada Sense on the rafters. |
| 61 | Hint: scrap 1 | **Melo:** Something tickly is still up on that beam... |
| 62 | Hint: scrap 2 | **Itaios:** High places are Melo's department. |
| 63 | Hint: scrap 3 | **Melo:** Click the shadowy rafters in the Pavilion to send me up there! |
| 64 | Hint: ask 1 | **Melo:** Sarpedon's memory is back. Time for questions! |
| 65 | Hint: ask 2 | **Itaios:** Who bought pale clay and blue-green chalk? And what about Exekias? |
| 66 | Hint: ask 3 | **Melo:** Talk to Sarpedon: ask about the pale clay & chalk, then about Exekias. |
| 67 | Driada Sense, later magic | **Melo:** My wings are still tingling! Giggly, chaotic magic was up there... |

---

## 23. Chapter 2: The Voice of the Herma (built in Stage 8)

Chapter 2 is the owner's QA'd script and JSON pack, in five rooms around the Agora. Its data is in `data/ch2/`
(`data/ch2/README.md` lists the files) and its rooms are in `scenes/rooms/ch2/`. As in Chapter 1, the script's words are
used exactly: long speeches are split into two lines by the same speaker, at a sentence end (or, in three one-sentence
speeches, after a dash or a colon). A line that says a word from the chapter's `pronunciation_guide` carries it in its
`pronunciation_notes`, and the pack's stage directions are kept as `direction` (§10). The pack's hints had no speaker,
so each tier was given to Itaios or Melo.

The chapter starts from Chapter 1's banner (**On to Chapter 2!**, §20): `chapter.json`'s `first_room` is
`ch2_agora_square`. Chapter 1's satchel items stay behind; clues, stories, flags and achievements carry over (§13 Q48).

**The rooms.** The Agora is the hub (§13 Q52). Each room joins the City Map the first time the partners walk in, and the
map shows only Chapter 2's rooms (§13 Q49).

| Room (`room_id`) | Map pin | Ways out | Hotspots (type) | Notes |
|---|---|---|---|---|
| Agora Square & Herma (`ch2_agora_square`) | 214, 150 | Stoa Poikile (far left, needs `ch2_heard_about_philon`); Bouleuterion (middle, needs `ch2_found_ostrakon`); Mint (right, needs `ch2_inspected_herma_base`); Fountain House (far right, needs `ch2_has_pipe_blueprint`) | Marble Herma (INSPECT_ZOOM), Eleni (TALK) | 640 wide. Arrival cutscene `ch2_agora_arrival` |
| Athenian Mint (`ch2_mint`) | 272, 162 | Agora (right) | Kallias (TALK), Empty Bronze Anvil (EXAMINE, a clue), Heavy Sack of Silver Blanks (GAG) | Arrival cutscene `ch2_kallias` |
| Stoa Poikile (`ch2_stoa_poikile`) | 198, 120 | Agora (right) | Philon (TALK), High Marble Ledge (MELO_REACH), Argos (GAG, a story) | Arrival cutscene `ch2_philon` |
| Public Fountain House (`ch2_fountain_house`) | 238, 192 | Agora (left) | Rusted Iron Grate (USE_TARGET, the mini-game), Clay Pipe Elbow (MELO_REACH, real magic; after the mini-game), Painted Clay Hydria, Lion-Head Water Spout (GAG) | Arrival cutscene `ch2_fountain_arrival` |
| Bouleuterion (`ch2_bouleuterion`) | 156, 146 | Agora (left) | Kleon (TALK), Basket of Ostraka, Klepsydra (GAG) | Arrival cutscene `ch2_kleon` |

**Walkthrough.** Melo's hints (`data/ch2/hints.json`, 7 objectives) follow this order. Eleni's olive oil (step 2) can
come at any time before the grate, and the optional story topics at any time.

| # | Where | How | What it gives | Flag set |
|---|---|---|---|---|
| 1 | Agora | Arriving: `ch2_agora_arrival` starts by itself (the Herma booms, the shoppers run) | | `ch2_agora_arrived` |
| 2 | Agora | Eleni (`ch2_eleni`): "Can we borrow a little olive oil?" | Item `item_olive_oil` | `ch2_met_eleni`, `ch2_got_olive_oil` |
| 3 | Agora | Herma (`INSPECT_ZOOM`, close-up `inspect_herma_base`): detail `hs_herma_mortar`. Its `complete_lines` are Kallias's shout from the Mint doorway | Clue `clue_hollow_herma`; the Mint opens | `ch2_inspected_herma_base` |
| 4 | Mint | Arriving: `ch2_kallias` starts by itself | | `ch2_met_kallias` |
| 5 | Mint | Kallias: "Where does that water-drain in the floor lead?" | The Stoa Poikile opens; the anvil can be searched | `ch2_heard_about_philon` |
| 6 | Mint | Anvil (`EXAMINE`, `required_flag = ch2_heard_about_philon`) | Clue `clue_mint_chalk` (needed for "4 of 4", not to finish) | `ch2_checked_anvil` |
| 7 | Stoa Poikile | Arriving: `ch2_philon` starts by itself (the persuasion) | | `ch2_met_philon`, `ch2_philon_bargain` |
| 8 | Stoa Poikile | Ledge (`MELO_REACH`, `conversation_id = ch2_philon`): Melo fetches the weight, then the conversation opens at `trade` | Item `item_scroll_weight`, swapped for `item_pipe_blueprint`; the Fountain House opens | `ch2_got_scroll_weight`, `ch2_has_pipe_blueprint` |
| 9 | Fountain House | Arriving: `ch2_fountain_arrival` starts by itself | | `ch2_fountain_arrived` |
| 10 | Fountain House | Use `item_olive_oil` on the grate (`USE_TARGET`, `minigame_id = ch2_agora_pipes`, kept in the satchel): its `success` lines, then the mini-game (§17) | The Agora Pipe puzzle | `ch2_grate_oiled` |
| 11 | Fountain House | Solve the puzzle (a click on the grate reopens it) | The grate hides, the Clay Pipe Elbow shows | `ch2_pipes_solved` |
| 12 | Fountain House | Driada Sense reaches the elbow (`has_mythic_magic`) | Its `sensed` lines | `ch2_sensed_echo_magic` |
| 13 | Fountain House | Elbow (`MELO_REACH`, `required_flag = ch2_sensed_echo_magic`, conversation `ch2_echo_pebble`) | Clues `clue_echo_pebble` and `clue_kleon_ostrakon`; the Bouleuterion opens | `ch2_herma_silenced`, `ch2_found_ostrakon` |
| 14 | Bouleuterion | Arriving: `ch2_kleon` starts by itself | | `ch2_met_kleon` |
| 15 | Bouleuterion | Kleon: present `clue_kleon_ostrakon` (target while `!ch2_complete`) | "Aha!" and the confession, ending with the lead to the Philosophers' Grove | `ch2_kleon_confessed`, `ch2_complete` |
| 16 | – | `chapter.json`'s `complete_flag` is `ch2_complete` | The Chapter Complete banner ("will return in Chapter 3") | |

- Clues: 3 are needed to finish, and the Mint anvil's is the fourth. Stories: all 5 are optional topics or gags: Eleni's
  "What's it like working in the Agora every day?" (`myth_agora`), Kallias's "What exactly was stolen?"
  (`myth_owl_coins`, with `item_silver_coin`), Argos (`myth_argos`), Philon's "Water pipes" (`myth_aqueduct`) and
  Kleon's "What does demokratia actually mean?" (`myth_demokratia`).
- Chapter 2 has no `combinations.json`: two items that don't combine play Chapter 1's fallback lines (§10).
- **Never stuck.** Every locked door or hotspot says what is missing. Melo's tier-3 hint always names the exact next
  click. The pipe puzzle reopens without the oil, and Ask Melo for Help can finish it. Kleon's Clue button is there from
  his first menu, and a wrong clue costs nothing.

**The conversations** (`data/ch2/dialogue/`):

| Conversation | Where and when | Notes |
|---|---|---|
| `ch2_agora_arrival` | Agora: arriving the first time | Scene 1 Part A: the Herma (speaker `herma`, in italics) and the Shoppers (`shoppers`) |
| `ch2_eleni` | Agora: Eleni | Scene 1 Part B, 5 topics (two menus); the olive oil |
| `ch2_kallias` | Mint: arriving, then Kallias | Scene 2, 4 topics (two menus); the silver coin |
| `ch2_philon` | Stoa Poikile: arriving, Philon, and after the ledge | Scene 3: the persuasion, the trade (`trade`, after Melo fetches the weight), then 4 topics (two menus). Before the trade he repeats his request (`waiting`) |
| `ch2_fountain_arrival` | Fountain House: arriving the first time | Scene 4, lines 1–2 |
| `ch2_echo_pebble` | Fountain House: the Clay Pipe Elbow | Scene 4, lines 7–11: the Echo-Pebble and the ostrakon. Afterwards one line (`empty`) |
| `ch2_kleon` | Bouleuterion: arriving, then Kleon | Scene 5: 4 topics (two menus), Present Clue with two wrong-clue reactions, the confession, then `after_case` |

Scene 4's lines 3–4 are the grate's `success` lines, line 5 the mini-game's `complete` line and line 6 the elbow's
`sensed` line. Scene 1 Part C is the Herma close-up (`inspections.json`), and the optional hotspots' lines are in
`rooms.json`.

**Engine additions** (all optional, so earlier content works unchanged):

| Where | What | See |
|---|---|---|
| `chapter.json`, `GameData` | `first_room`; `get_next_chapter()`, `get_item_chapter()` | §10 |
| `ChapterComplete`, `GameUI` | **On to Chapter N!** and `next_chapter_requested` | §20 |
| `CityMap` | Only the current chapter's pins | §17 |
| `Hotspot` | `success` lines before a mini-game; a click reopens an unsolved one | §17 |
| `BaseRoom`, `Hotspot` | Hidden blockout props stay hidden when a room loads (`is_blockout_shown()`); fixes Chapter 1's decoy amphora | §16 |
| `AgoraPipeMiniGame` | The pipe puzzle and its `settings` | §10, §20 |
| `PottersEyeOverlay.tscn` | The `inspect_herma_base` pixel stand-in | §19 |
| `tools/validate_data.py` | `first_room` and the new UI text keys | §20 |

**Lines not in the script** (§13 Q38). The game needs these 24 lines, and the script does not have them. Their
`line_id`s are in `data/ch2/` like every other line. Please approve or rewrite them.

| # | Where | Line |
|---|---|---|
| 1 | Agora, Mint door before the Herma close-up | **Melo:** The Mint? That's where Athens makes its silver coins. Let's figure out this shouting statue first! |
| 2 | Agora, Stoa door before Kallias's drain | **Melo:** The Stoa Poikile can wait—something strange is going on right here in the Agora! |
| 3 | Agora, Fountain House door before the blueprint | **Itaios:** The Fountain House? Not yet, Melo—we don't even know where to look over there. |
| 4 | Agora, Bouleuterion door before the ostrakon | **Itaios:** That's the Bouleuterion (Council House). We can't just barge in on the Council without a very good reason! |
| 5 | Mint, anvil before Kallias's drain | **Itaios:** That's where the stamp vanished. Let's hear the whole story from Kallias first. |
| 6 | Fountain House, elbow before Driada Sense | **Melo:** That clay elbow is giving me goosebumps... Let me use my Driada Sense first! |
| 7 | Fountain House, elbow after the pebble | **Melo:** Nothing else in that pipe now but a very quiet echo. |
| 8 | Potter's Eye intro (the Herma) | **Itaios:** Potter's Eye time! Let's take a close look at the bottom of this Herma. |
| 9 | Kleon, wrong clue 1 | **Kleon:** Bah! Is that supposed to rattle a true Athenian orator? Next! |
| 10 | Kleon, wrong clue 2 | **Kleon:** Hmph! My tunic is still spotless, and that proves nothing! |
| 11 | Mini-game, intro | **Itaios:** The Bouleuterion pipe comes in on the left, and the Herma is on the right. Let's turn the twisted joints until they line up! |
| 12 | Mini-game, resume | **Melo:** Welcome back! The pipes waited for us. |
| 13 | Mini-game, help | **Melo:** These two were the trickiest. There—locked in place! |
| 14 | Mini-game, help | **Melo:** A little Dryad breeze, and... click, click! |
| 15 | Hint: Kallias 1 | **Melo:** Did you hear Kallias shouting? Something priceless vanished from the Mint! |
| 16 | Hint: Kallias 2 | **Itaios:** Kallias works right above those old pipes. He might know where they lead. |
| 17 | Hint: Kallias 3 | **Melo:** Go into the Athenian Mint, talk to Kallias, and ask where the water-drain in the floor leads. |
| 18 | Hint: sense 1 | **Melo:** Something about that clay pipe elbow feels... giggly. |
| 19 | Hint: sense 2 | **Itaios:** If a god or goddess meddled with these pipes, a Driada (tree nymph) would feel it. |
| 20 | Hint: sense 3 | **Melo:** In the Public Fountain House, press Tab to use my Driada Sense on the clay pipe elbow. |
| 21 | Hint: pebble 1 | **Melo:** Something tickly is still stuck inside that pipe... |
| 22 | Hint: pebble 2 | **Itaios:** Small, tight places are Melo's department. |
| 23 | Hint: pebble 3 | **Melo:** Click the clay pipe elbow in the Fountain House to send me in! |
| 24 | Driada Sense, later magic | **Melo:** My wings are still tingling! That giggly, chaotic magic was hiding right inside that pipe... |

Script lines used twice: Philon's request (`waiting`, the second half of his bargain line), Kleon's after-the-case line
(*"Shh! Keep your voice down!"*), Melo's rusted-grate line (the grate's `default` and the arrival), and Melo's last line
of the chapter (the hints' `all_done`).

Other text written for Stage 8: the submenu labels ("About this morning...", "About the theft...", "About the
Council...", "Stoa Poikile & water pipes...", "Back to the case.", "We'll be back soon!"), the mini-game's title "Connect
the Echo-Pipe" and instructions "Click a pipe to turn it!", the hotspot name "Clay Pipe Elbow", the four suspects'
alibis, and the UI texts "Echo: {placed} of {total} pipes", "The echo is through!", "Their next case: Chapter {next},
{title}!" and "On to Chapter {next}!".

---

## 24. Chapter 3: The Backwards Sundial & The Sky Dome (built in Stage 9)

Chapter 3 is the owner's QA'd script and JSON pack, in six rooms around the Philosophers' Grove. Its data is in
`data/ch3/` (`data/ch3/README.md` lists the files) and its rooms are in `scenes/rooms/ch3/`. As in Chapters 1 and 2, the
script's words are used exactly: long speeches are split at sentence ends into two lines by the same speaker (one of
Eudoxus's into three). A line that says a word from the chapter's `pronunciation_guide` carries it in its
`pronunciation_notes`, and the pack's stage directions are kept as `direction` (§10). The pack's hints had no speaker,
so each tier was given to Itaios or Melo.

The chapter starts from Chapter 2's banner (**On to Chapter 3!**, §20): `chapter.json`'s `first_room` is
`ch3_sundial_courtyard`. Chapter 2's satchel items stay behind; clues, stories, flags and achievements carry over
(§13 Q48). Its own `next_title` is "Mount Olympus", so its banner names Chapter 4 before Chapter 4 exists (§13 Q63).

**The rooms.** The Sundial Courtyard is the hub (§13 Q57). Each room joins the City Map the first time the partners walk
in, and the map shows only Chapter 3's rooms (§13 Q49).

| Room (`room_id`) | Map pin | Ways out | Hotspots (type) | Notes |
|---|---|---|---|---|
| Olive Grove & Sundial Courtyard (`ch3_sundial_courtyard`) | 304, 98 | Scroll Library (far left, needs `ch3_inspected_sundial`); Muses' Garden (right, needs `ch3_inspected_sundial`); Zenon's Study (far right, the hill path, needs `ch3_found_mirror_prism`) | Thales (TALK), Sundial of Apollo (INSPECT_ZOOM), Ancient Grove Olive Tree, Stone Well (GAG) | 640 wide. Arrival cutscene `ch3_thales` |
| Open-Air Scroll Library (`ch3_scroll_library`) | 282, 110 | Courtyard (right) | Kleobulina (TALK), Empty Gilded Scroll Stand, Stack of Scrambled Riddle Scrolls (GAG) | Arrival cutscene `ch3_kleobulina`. Not needed to finish |
| The Muses' Garden (`ch3_muses_garden`) | 328, 110 | Courtyard (left) | Bronze Mirror on the Arch (MELO_REACH), Bronze Reflecting Pool (EXAMINE, real magic; shown once the mirror is taken), Bay Laurel Tree, Statue of Urania (GAG) | Arrival cutscene `ch3_garden_arrival` |
| Zenon's Study (`ch3_astronomer_study`) | 300, 78 | Courtyard (left); Observatory Dome (the stairs, right, needs `ch3_asked_zenon_suspect`) | Zenon (TALK), Zenon's Cluttered Desk (EXAMINE, a clue), Brass Celestial Sphere (GAG) | Dark and shuttered; its blockout lamps flicker (an `AnimationPlayer` in the blockout). Arrival cutscene `ch3_zenon` |
| Hilltop Observatory Dome (`ch3_observatory_dome`) | 318, 62 | Study (left); Starlight Overlook (the terrace, right, needs `ch3_dome_aligned`) | Eudoxus (TALK), Brass Star-Ring Table (USE_TARGET, the mini-game), Constellation Wall Mural (a story), Squeaky Bronze Sighting Tube (GAG) | Arrival cutscene `ch3_eudoxus`. Eudoxus leaves after the alignment (§13 Q59) |
| The Starlight Overlook (`ch3_starlight_overlook`) | 340, 76 | Dome (left) | Shrine of Pegasus (EXAMINE, conversation), Pegasus (EXAMINE; shown once he is summoned) | Arrival cutscene `ch3_overlook_arrival`. Pegasus's NPC frames are 96×72 (§13 Q60) |

**Walkthrough.** Melo's hints (`data/ch3/hints.json`, 8 objectives) follow this order. Kleobulina's library (steps 4–5)
is optional; the hints suggest it only until the prism is found. The optional story topics can come at any time.

| # | Where | How | What it gives | Flag set |
|---|---|---|---|---|
| 1 | Courtyard | Arriving: `ch3_thales` starts by itself | | `ch3_met_thales` |
| 2 | Courtyard | Thales: "What's actually wrong with the sundial?" | The sundial can be inspected | `ch3_asked_thales_sundial` |
| 3 | Courtyard | Sundial (`INSPECT_ZOOM`, `required_flag = ch3_asked_thales_sundial`, close-up `inspect_sundial_base`): detail `hs_reflected_beam` | Clue `clue_reflected_sunbeam`; the library and the garden open | `ch3_inspected_sundial` |
| 4 | Library | Arriving: `ch3_kleobulina` starts by itself | | `ch3_met_kleobulina` |
| 5 | Library | Kleobulina: "About the theft..." → "What was stolen from the library?" and "Who around here uses blue-green chalk?" | Eudoxus is covered in blue-green chalk | `ch3_asked_kleobulina_scroll`, `ch3_asked_kleobulina_chalk` |
| 6 | Garden | Arriving: `ch3_garden_arrival` starts by itself | | `ch3_garden_arrived` |
| 7 | Garden | Mirror (`MELO_REACH`) | Item `item_bronze_mirror`; the pool appears (`show_when_flag`) | `ch3_took_mirror` |
| 8 | Garden | Driada Sense reaches the pool (`has_mythic_magic`) | Its `sensed` lines | `ch3_sensed_pool_magic` |
| 9 | Garden | Pool (`EXAMINE`, `required_flag = ch3_sensed_pool_magic`, conversation `ch3_sun_spark_prism`) | Item `item_gear_key`, clue `clue_mirror_prism`; the pool hides; the hill path opens | `ch3_lifted_prism`, `ch3_found_mirror_prism` |
| 10 | Study | Arriving: `ch3_zenon` starts by itself | | `ch3_met_zenon` |
| 11 | Study | Zenon: "Who do you think took it?" | The stairs to the Dome open | `ch3_asked_zenon_suspect` |
| 12 | Study | Desk (`EXAMINE`) | Clue `clue_three_owls_sketch` (needed for "3 of 3", not to finish); Zenon's third topic | `ch3_saw_three_owls_sketch` |
| 13 | Dome | Arriving: `ch3_eudoxus` starts by itself | | `ch3_met_eudoxus` |
| 14 | Dome | Eudoxus: present `clue_mirror_prism` (target while `!ch3_eudoxus_cleared`) | "Aha!"; item `item_muses_scroll` | `ch3_eudoxus_cleared` |
| 15 | Dome | Use `item_gear_key` on the star table (`USE_TARGET`, `required_flag = ch3_eudoxus_cleared`, `minigame_id = ch3_constellation_dome`; the key is used up): its `success` lines, then the mini-game (§17) | The Constellation Dome | `ch3_star_table_unlocked` |
| 16 | Dome | Solve the puzzle (a click on the table reopens it) | Uses up `item_muses_scroll`; the follow-up `ch3_dome_starlight`; Eudoxus leaves; the terrace opens | `ch3_dome_aligned`, `ch3_eudoxus_left` |
| 17 | Overlook | Arriving: `ch3_overlook_arrival` starts by itself | | `ch3_overlook_arrived` |
| 18 | Overlook | Shrine (`EXAMINE`, conversation `ch3_pegasus`) | Myth `myth_pegasus`; Pegasus appears | `ch3_pegasus_summoned`, `ch3_complete` |
| 19 | – | `chapter.json`'s `complete_flag` is `ch3_complete` | The Chapter Complete banner ("Their next adventure: Chapter 4, Mount Olympus!") | |

- Clues: 2 are needed to finish, and Zenon's desk is the third. Stories: 3 are optional topics or hotspots: Thales's
  "What does 'philosopher' actually mean?" (`myth_philosophia`), Kleobulina's "Who are the Nine Muses?" (`myth_muses`)
  and the Dome's mural (`myth_constellations`). The fourth, `myth_pegasus`, comes on the way.
- Chapter 3 has no `combinations.json`: two items that don't combine play Chapter 1's fallback lines (§10).
- **Never stuck.** Every locked door or hotspot says what is missing. Melo's tier-3 hint always names the exact next
  click. Once the Gear Key is in, the puzzle reopens without it, and Ask Melo for Help can finish it. Eudoxus's Clue
  button is there from his first menu, and a wrong clue costs nothing.

**The conversations** (`data/ch3/dialogue/`):

| Conversation | Where and when | Notes |
|---|---|---|
| `ch3_thales` | Courtyard: arriving, then Thales | Scene 1: 4 topics in the script's order, the first two in a submenu ("About philosophers...", §13 Q56) |
| `ch3_kleobulina` | Library: arriving, then Kleobulina | Scene 2: 4 topics, the middle two in a submenu ("About the theft...") |
| `ch3_garden_arrival` | Garden: arriving the first time | Scene 3, lines 1–2 |
| `ch3_sun_spark_prism` | Garden: the reflecting pool | Scene 3: the prism and the Gear Key |
| `ch3_zenon` | Study: arriving, then Zenon | Scene 4: 3 topics; the owls topic once the desk is seen |
| `ch3_eudoxus` | Dome: arriving, then Eudoxus | Scene 5: 3 topics, Present Clue with two wrong-clue reactions, cleared by the prism |
| `ch3_dome_starlight` | After the Constellation Dome (`follow_up_conversation`) | The starlight beam; Eudoxus runs to tell Kleobulina |
| `ch3_overlook_arrival` | Overlook: arriving the first time | Scene 6: the view over Athens and the idea of Mount Olympus |
| `ch3_pegasus` | Overlook: the Shrine of Pegasus | Scene 6: the inscription, the summoning (§13 Q61), Pegasus's whinny (speaker `pegasus`, in italics, §13 Q62); `after_case` |

The sundial close-up's lines are in `inspections.json`, the mini-game's in `minigames.json`, and the optional hotspots'
lines in `rooms.json`.

**Engine additions** (all optional, so earlier content works unchanged):

| Where | What | See |
|---|---|---|
| `Hotspot` | `show_when_flag`: hidden until a flag condition holds | §17 |
| `chapter.json`, `GameData`, `ChapterComplete` | `next_title`; the banner's `next_teaser` line | §10, §20 |
| `AudioManager` | `SOUND_STAR_CHORDS` and three built-in lyre chords | §8 |
| `ConstellationDomeMiniGame` | The Sky Dome and its `settings` | §10, §20 |
| `PottersEyeOverlay.tscn` | The `inspect_sundial_base` pixel stand-in | §19 |
| `MiniGame`, `DebugConsole`, `tools/validate_data.py` | The new UI text keys; `show_when_flag` flags; `next_title` | §20 |

**Lines not in the script** (§13 Q38). The game needs these 31 lines, and the script does not have them. Their
`line_id`s are in `data/ch3/` like every other line. Please approve or rewrite them.

| # | Where | Line |
|---|---|---|
| 1 | Courtyard, sundial before Thales's answer | **Itaios:** Let's ask Thales what's going on with his sundial first. |
| 2 | Courtyard, library door before the close-up | **Itaios:** The library can wait. First, let's figure out why that sundial has two shadows! |
| 3 | Courtyard, garden gate before the close-up | **Melo:** Ooh, a garden! But let's figure out this backwards sundial first. |
| 4 | Courtyard, hill path before the prism | **Itaios:** That path climbs up to the astronomers' study. Let's solve the sundial mystery first. |
| 5 | Garden, pool before Driada Sense | **Melo:** That water is glowing like it swallowed the sun... Let me use my Driada Sense first! |
| 6 | Study, stairs before Zenon's answer | **Itaios:** Let's hear what Zenon has to say before we climb up to the Observatory. |
| 7 | Dome, star table, empty-handed | **Itaios:** Three bronze star-rings, all jammed out of place. Let's try the Gear Key on this star table! |
| 8 | Dome, star table before Eudoxus is cleared | **Itaios:** Something is jammed inside these gears. Let's ask Eudoxus what happened up here last night. |
| 9 | Dome, star table with the Gear Key | **Itaios:** Click! The Gear Key fits. Now let's set the stars right, just like the Golden Scroll shows! |
| 10 | Dome, star table after the alignment | **Melo:** Orion, Pegasus, Lyra and the Great Bear—all lined up with the North Star! |
| 11 | Dome, terrace door before the alignment | **Melo:** Let's fix the Sky Dome before we go wandering out onto that terrace! |
| 12 | Eudoxus, wrong clue 1 | **Eudoxus:** Um... that's interesting, but it doesn't explain the laugh in the ceiling! |
| 13 | Eudoxus, wrong clue 2 | **Eudoxus:** I don't see how that helps! The stars are still spinning backwards in my head! |
| 14 | Potter's Eye intro (the sundial) | **Itaios:** Potter's Eye time! One sun, but two shadows on the Sundial of Apollo... let's find where the second one comes from. |
| 15 | Mini-game, intro | **Itaios:** The Golden Scroll shows where every constellation belongs around the North Star. Let's turn the three bronze rings until the dome matches it! |
| 16 | Mini-game, resume | **Melo:** Welcome back! The stars waited for us. |
| 17 | Mini-game, snap | **Melo:** Listen! That ring is singing! |
| 18 | Mini-game, snap | **Itaios:** Locked in—just like on the scroll! |
| 19 | Mini-game, help | **Melo:** Let me give this ring a little Dryad push... there! |
| 20 | Mini-game, help | **Melo:** Whoosh! One more ring right where the scroll says. |
| 21 | Mini-game, complete | **Melo:** All three rings are singing together! The sky is back in place! |
| 22 | Hint: Thales 1 | **Melo:** That philosopher is arguing with a shadow! Let's find out what's bothering him. |
| 23 | Hint: Thales 2 | **Itaios:** Thales knows this sundial better than anyone. He can tell us what's wrong with it. |
| 24 | Hint: Thales 3 | **Melo:** Talk to Thales and ask: "What's actually wrong with the sundial?" |
| 25 | Hint: Kleobulina 1 | **Itaios:** Thales said the Golden Scroll of the Muses vanished from the library. Let's ask the librarian about it! |
| 26 | Hint: Kleobulina 2 | **Melo:** Kleobulina loves riddles—but right now she's stuck in a real one. Who leaves blue-green chalk behind? |
| 27 | Hint: Kleobulina 3 | **Melo:** In the Scroll Library, ask Kleobulina about the theft, then: "Who around here uses blue-green chalk?" |
| 28 | Hint: Zenon 1 | **Melo:** Mirrors, prisms, a stolen scroll... Somebody up at the Observatory must know something! |
| 29 | Hint: Zenon 2 | **Itaios:** The astronomers' study is up the hill path from the courtyard. Zenon is the Head Astronomer. |
| 30 | Hint: Zenon 3 | **Melo:** Go up the hill path to Zenon's Study, talk to Zenon and ask: "Who do you think took it?" |
| 31 | Driada Sense, later magic | **Melo:** My wings are still tingling! That giggly, chaotic magic was hiding right in that glowing pool... |

Script lines used twice: Melo's last line of the chapter (*"Hold on tight, partner! Next stop: Mount Olympus! Pame!"*:
the summoning's end, the shrine after the case, and the hints' `all_done`), and Pegasus's whinny (the summoning, and a
click on Pegasus afterwards).

Other text written for Stage 9: the submenu labels ("About philosophers...", "About the theft...", "Back to the case.",
"We'll be back soon!"), the mini-game's title "Align the Sky Dome" and instructions "Turn the rings to match the
scroll!", the hotspot names "Bronze Mirror on the Arch", "Bronze Reflecting Pool" and "Brass Star-Ring Table", the four
suspects' alibis, and the UI texts "Rings aligned: {placed} of {total}", "The sky is aligned!", "Turn the {name} ring"
and "Their next adventure: Chapter {next}, {title}!".

---

## 25. Chapter 4: The Court of Mount Olympus (built in Stage 10)

Chapter 4 is the owner's QA'd script and JSON pack, in five rooms on Mount Olympus. Its data is in `data/ch4/`
(`data/ch4/README.md` lists the files) and its rooms are in `scenes/rooms/ch4/`. As in Chapters 1–3, the script's words
are used exactly: long speeches are split at sentence ends into two lines by the same speaker. A line that says a word
from the chapter's `pronunciation_guide` carries it in its `pronunciation_notes`, and the pack's stage directions are kept
as `direction` (§10). The pack's hints had no speaker, so each tier was given to Itaios or Melo.

The chapter starts from Chapter 3's banner (**On to Chapter 4!**, §20): `chapter.json`'s `first_room` is
`ch4_cloud_gates`. Chapter 3's satchel items stay behind; clues, stories, flags and achievements carry over
(§13 Q48). Its own `next_title` is "The Acropolis", so its banner names Chapter 5 before Chapter 5 exists.

**The rooms.** A straight path up the mountain (§13 Q72). Each room joins the City Map the first time the partners walk
in; the Cloud Gates are on it from the start. The map shows only Chapter 4's rooms (§13 Q49), in its Mount Olympus inset.

| Room (`room_id`) | Map pin | Ways out | Hotspots (type) | Notes |
|---|---|---|---|---|
| The Cloud Gates (`ch4_cloud_gates`) | 404, 92 | Apollo's Terrace (the golden gates, far right, needs `ch4_has_winged_pass`) | Hermes (TALK), Pegasus in the Cloud Stable, Cloud Balcony Overlook | 640 wide. Arrival cutscene `ch4_hermes`. NPCs Pegasus (96×72 frames, Chapter 3's art, §13 Q60) and Hermes |
| Apollo's Terrace of Light & Music (`ch4_apollo_terrace`) | 386, 80 | Cloud Gates (left); Sky-Forge (right, needs `ch4_has_laurel_seal`) | Apollo (TALK), High Cloud-Pillar (MELO_REACH), Floating Music Stand, Floating Golden Notes (GAG) | Arrival cutscene `ch4_apollo` |
| Hephaestus's Sky-Forge (`ch4_sky_forge`) | 432, 86 | Terrace (left); Sanctuary (right, needs `ch4_found_eris_crest`) | Hephaestus (TALK), Aphrodite (TALK), Celestial Forge-Lens (INSPECT_ZOOM), Aphrodite's Floating Rose-Petal Mirror (GAG), Clockwork Bronze Owl (GAG) | Arrival cutscene `ch4_sky_forge`. The furnace flickers (an `AnimationPlayer` in the blockout) |
| Athena's Sanctuary of Wisdom (`ch4_athena_sanctuary`) | 420, 70 | Forge (left); Banquet Balcony (the Crest Gate, right, needs `ch4_crest_unlocked`) | Athena (TALK), Olympian Crest Lock (EXAMINE, the mini-game), Athena's Sacred Owl (GAG), Cloud-Rim Overlook | Arrival cutscene `ch4_athena`. The Crest Lock and the gate's bars hide once it is solved |
| Grand Banquet Balcony (`ch4_banquet_balcony`) | 408, 58 | Sanctuary (left) | Zeus, Hera and Eris (TALK, one conversation) | Arrival cutscene `ch4_banquet`. Eris leaves after the case (§13 Q73) |

**Walkthrough.** Melo's hints (`data/ch4/hints.json`, 5 objectives, the pack's own text, §13 Q66) follow this order.
The optional story topics, Athena's vault and the gags can come at any time.

| # | Where | How | What it gives | Flag set |
|---|---|---|---|---|
| 1 | Cloud Gates | Arriving: `ch4_hermes` starts by itself | | `ch4_met_hermes` |
| 2 | Cloud Gates | Hermes: "May we have a Visitor's Pass?" | Item `item_winged_pass`; the golden gates open | `ch4_has_winged_pass` |
| 3 | Terrace | Arriving: `ch4_apollo` starts by itself | | `ch4_met_apollo` |
| 4 | Terrace | Apollo: "Why is your lyre out of tune?" (the conversation closes after it) | The pillar can be reached | `ch4_asked_apollo_lyre` |
| 5 | Terrace | Pillar (`MELO_REACH`, `required_flag = ch4_asked_apollo_lyre`, `conversation_id = ch4_apollo`): Melo fetches the key, then the conversation opens at `key_returned` (Topic 3, §13 Q67) | Item `item_tuning_key`, given back at once for `item_laurel_seal`; the forge door opens | `ch4_got_tuning_key`, `ch4_has_laurel_seal` |
| 6 | Forge | Arriving: `ch4_sky_forge` starts by itself | | `ch4_met_hephaestus` |
| 7 | Forge | Hephaestus or Aphrodite: "Will you look through your forge-lens with us?" (`open_inspection`) | Potter's Eye opens on `inspect_chaos_trinkets` when the conversation closes; the Celestial Forge-Lens reopens it | `ch4_asked_forge_lens` |
| 8 | Forge | Close-up detail `hs_golden_apple` | Clue `clue_eris_apple_crest`; the sanctuary door opens | `ch4_found_eris_crest` |
| 9 | Sanctuary | Arriving: `ch4_athena` starts by itself | | `ch4_met_athena` |
| 10 | Sanctuary | Athena: "How do we get past that golden gate?" (`open_minigame`) | The Crest Lock opens when the conversation closes; the Olympian Crest Lock hotspot reopens it | `ch4_asked_athena_gate` |
| 11 | Sanctuary | Solve the Crest Lock; its follow-up `ch4_athena` opens at `seal` | Item `item_athena_seal`; the lock hides and the Crest Gate opens | `ch4_crest_unlocked`, `ch4_has_athena_seal` |
| 12 | Banquet | Arriving: `ch4_banquet` starts by itself | | `ch4_met_eris` |
| 13 | Banquet | Present `clue_eris_apple_crest` (target while `!ch4_complete`) | "Aha!", Eris's confession, clue `clue_zenon_culprit`; Eris leaves | `ch4_eris_exposed`, `ch4_eris_banished`, `ch4_complete` |
| 14 | – | `chapter.json`'s `complete_flag` is `ch4_complete` | The Chapter Complete banner ("Their next adventure: Chapter 5, The Acropolis!") | |

- Clues: 1 is needed to finish (the Golden Apple Crest) and 1 comes with the finale (Zenon); Athena's "What is the thief
  trying to unlock?" (`clue_vault_of_wisdom`, flag `ch4_asked_athena_vault`) is the third. Stories: all 6 are optional
  topics: Hermes's winged sandals (`myth_hermes`) and "Why do the Olympians seem so... human?"
  (`myth_olympians_nature`), Apollo's Trojan War (`myth_trojan_war`, once the Laurel Seal is given), the forge's "How did
  you two end up married?" (`myth_hephaestus_aphrodite`), Athena's "Are you the mastermind behind the Trojan Horse?"
  (`myth_athena_wisdom`) and Zeus's "Lord Zeus, what do you rule over?" (`myth_zeus_hera`).
- Suspects: each god joins the Suspects tab when met (`appears_when`); Eris gets a note once she is exposed.
- Chapter 4 has no `combinations.json` (Chapter 1's fallback lines play, §10) and no Driada Sense step: the pack names
  none, so no hotspot has `has_mythic_magic`. Tab still outlines every hotspot.
- **Never stuck.** Every locked door or hotspot says what is missing. Melo's tier-3 hint always names the next step.
  The forge-lens and the Crest Lock in the room reopen the close-up and the puzzle, and Ask Melo for Help can finish the
  puzzle. The banquet's Clue button is there from its first menu, and a wrong clue costs nothing.

**The conversations** (`data/ch4/dialogue/`):

| Conversation | Where and when | Notes |
|---|---|---|
| `ch4_hermes` | Cloud Gates: arriving, then Hermes | Scene 1: 5 topics (two menus, "About Hermes & the Olympians...", §13 Q67); the Visitor's Pass |
| `ch4_apollo` | Terrace: arriving, Apollo, and after Melo fetches the key | Scene 2: Topics 1, 2 and 4 in the menu (4 once the Laurel Seal is given, 2 until then); Topic 3 (`key_returned`) plays when the key comes back |
| `ch4_sky_forge` | Forge: arriving, then Hephaestus or Aphrodite | Scene 3: 3 topics; the forge-lens topic opens Potter's Eye (`open_inspection`) |
| `ch4_athena` | Sanctuary: arriving, Athena, and after the Crest Lock (`follow_up_conversation`) | Scene 4: 3 topics; the gate topic opens the Crest Lock (`open_minigame`); `seal` gives the Olive-Leaf Seal |
| `ch4_banquet` | Banquet Balcony: arriving, then Zeus, Hera or Eris | Scene 5: 2 topics, Present Clue with two wrong-clue reactions, Eris exposed and Zenon named, then `after_case` |

The rest of the forge scene (Itaios spotting the apple, Aphrodite's outburst and Hephaestus's "There's your hard proof")
is the close-up's own lines in `inspections.json` (§13 Q68). The mini-game's lines are in `minigames.json`, and the
optional hotspots' lines in `rooms.json`.

**Engine additions** (all optional, so earlier content works unchanged):

| Where | What | See |
|---|---|---|
| `DialogueManager`, `GameUI` | The line keys `open_inspection` and `open_minigame`; the `overlay_requested` signal | §10, §18 |
| `AudioManager` | `SOUND_CREST_CHIMES` and eight built-in bells | §8 |
| `OlympianSymbolsMiniGame` | The Olympian Crest Lock and its `settings` | §10, §20 |
| `PottersEyeOverlay.tscn` | The `inspect_chaos_trinkets` pixel stand-in | §19 |
| `MiniGame`, `tools/validate_data.py` | The new UI text keys and line keys | §20 |

**Lines not in the script** (§13 Q38). The game needs these 18 lines, and the script does not have them. Their
`line_id`s are in `data/ch4/` like every other line. Please approve or rewrite them.

| # | Where | Line |
|---|---|---|
| 1 | Cloud Gates, golden gates before the pass | **Itaios:** Those golden gates are sealed tight. We'll need Lord Hermes's permission to go any further! |
| 2 | Terrace, cloud-pillar before the lyre topic | **Melo:** Something is glinting way up on that cloud-pillar... Let's ask Lord Apollo why his lyre sounds so sad first! |
| 3 | Terrace, forge door before the Laurel Seal | **Melo:** Apollo's lyre still sounds like a frog in a bucket. Let's help him first—he might know who's behind those sparks! |
| 4 | Forge, forge-lens before the lens topic | **Itaios:** That's Lord Hephaestus's forge-lens. Let's ask him before we touch it! |
| 5 | Forge, sanctuary door before the Golden Apple Crest | **Itaios:** Let's find that hidden maker's mark first. Then we'll have real proof for Lady Athena! |
| 6 | Sanctuary, Crest Lock before the gate topic | **Melo:** Ooh, a golden lock covered in Olympian symbols! Let's ask Lady Athena about it first. |
| 7 | Sanctuary, Crest Gate before the lock is solved | **Itaios:** The Crest Gate won't budge until every Olympian symbol is in its place. |
| 8 | Eris, wrong clue 1 | **Eris:** Ha! Is *that* your proof? Even a sleepy satyr could do better! |
| 9 | Eris, wrong clue 2 | **Eris:** Boring! Lord Zeus, these little mortals are wasting your whole evening! |
| 10 | Mini-game, intro | **Itaios:** Eight Olympians around the crest, and eight symbols. Let's give every god the symbol that belongs to them! |
| 11 | Mini-game, resume | **Melo:** Welcome back! The Olympians waited for us. |
| 12 | Mini-game, snap | **Melo:** Perfect match! Listen to it chime! |
| 13 | Mini-game, snap | **Itaios:** Click! That one belongs right there. |
| 14 | Mini-game, wrong | **Melo:** Hmm, not quite! Think about what that god looks after. |
| 15 | Mini-game, wrong | **Itaios:** That symbol belongs to somebody else. Let's try another god! |
| 16 | Mini-game, help | **Melo:** Psst—this one's easy for a Dryad! There! |
| 17 | Mini-game, help | **Melo:** Here, I'll fly this one over for you! |
| 18 | Mini-game, complete | **Melo:** All eight Olympians, all eight symbols! The Crest Gate is opening! |

Script lines used twice: Zeus's farewell (*"Well done, brave potter's apprentice…"* and *"Hold high Athena's
Olive-Leaf Seal…"*: the finale and `after_case`), and Melo's last line of the chapter (*"Next stop: The Acropolis!
Pame!"*: the finale and the hints' `all_done`).

Other text written for Stage 10: most choice labels (the script names topics, not questions, for example "The cursed
Herma in the Agora" and "Did you curse the sundial and the scrolls?"), the submenu labels ("About Hermes & the
Olympians...", "Back to the case.", "We'll be back soon!"), the hotspot names "Pegasus in the Cloud Stable" and "High
Cloud-Pillar", the mini-game's title "The Olympian Crest Lock", its instructions "Give each Olympian their symbol!", the
eight gods' domains and symbol names, the five suspects' alibis, and the UI texts "Symbols matched: {placed} of
{total}", "The Crest Gate is open!", "Pick up the {name}", "Give the {item} to {name}" and "Point at a god or a symbol
to learn more!".

---

## 26. Chapter 5: The Acropolis & The Great Panathenaea (built in Stage 11)

Chapter 5 is the owner's QA'd script and JSON pack, in four rooms on the Acropolis, and it is the game's last chapter.
Its data is in `data/ch5/` (`data/ch5/README.md` lists the files) and its rooms are in `scenes/rooms/ch5/`. As in
Chapters 1–4, the script's words are used exactly: long speeches are split at sentence ends into two lines by the same
speaker, and Kleon's reunion line is split at its stage direction. A line that says a word from the chapter's
`pronunciation_guide` carries it in its `pronunciation_notes`, and the pack's stage directions are kept as `direction`
(§10). The pack's hints had no speaker, so each tier was given to Itaios or Melo.

The chapter starts from Chapter 4's banner (**On to Chapter 5!**, §20): `chapter.json`'s `first_room` is
`ch5_propylaea`, and its `start_items` keep **Athena's Olive-Leaf Seal** in the satchel (§13 Q76). Chapter 4's other
satchel items stay behind; clues, stories, flags and achievements carry over (§13 Q48). Its `finale` is `true`: when
`ch5_complete` is set there is no Chapter Complete banner, and the Final Curtain Call opens **THE END** (§20).

**The rooms.** A straight climb up the Acropolis (§13 Q80). Each room joins the City Map the first time the partners walk
in; the Propylaea is on it from the start. The map shows only Chapter 5's rooms (§13 Q49), on the Acropolis hill at the
bottom of the map's Athens.

| Room (`room_id`) | Map pin | Ways out | Hotspots (type) | Notes |
|---|---|---|---|---|
| The Propylaea (`ch5_propylaea`) | 262, 214 | Erechtheion (the stairs, middle, needs `ch5_propylaea_open`) | Guard Hector (TALK), Towering Marble Gateway (a story), Flickering Bronze Torch (GAG) | 640 wide, pre-dawn. Arrival cutscene `ch5_hector`. NPCs Pegasus (96×72 frames, leaves at once), Hector, two escort guards (leave once the seal is shown) and two stair guards. The torch flickers (an `AnimationPlayer` in the blockout) |
| Erechtheion & Sacred Olive Tree (`ch5_erechtheion`) | 286, 196 | Propylaea (left); the Parthenon Vault (the hidden stairs, shown once `ch5_vault_stairs_open`) | Athena's Sacred Olive Tree (EXAMINE, Driada Sense), Zenon's Dropped Slate Note (INSPECT_ZOOM), Zenon's Chalk Note (PICKUP), Hollow Marble Slab, High Marble Cornice (MELO_REACH), Porch of the Caryatids (a story), Three Rock Hollows | 640 wide. Arrival cutscene `ch5_erechtheion_arrival`. Two escort guards stand watch |
| Parthenon Vault of Wisdom (`ch5_parthenon_vault`) | 306, 204 | Erechtheion (the stairs, left, until the arrest); the Parthenon Sunrise (the same stairs, after the arrest) | Zenon (TALK), Three Owls Harmony Lock (EXAMINE, the mini-game), Scrolls & Eternal Olive Seeds (after the mini-game) | Underground, torch-lit. Arrival cutscene `ch5_zenon`. Zenon and the escort guards leave after the arrest |
| Parthenon Sunrise — Panathenaea (`ch5_panathenaea_sunrise`) | 326, 192 | the Parthenon Vault (the stairs, far left) | Mother, Meidias, Exekias, Guard Hector, Eleni, Sarpedon, Kallias, Philon, Argos, Kleon, Thales, Kleobulina, Eudoxus (all TALK), Sunlit Acropolis Overlook (EXAMINE, the Final Curtain Call) | 880 wide, the festival at sunrise. Every returning friend stands in a row; the overlook is at the far right |

**Walkthrough.** Melo's hints (`data/ch5/hints.json`, 7 objectives: the pack's 4 and 3 written ones) follow this
order. The optional story hotspots and the reunions can come at any time.

| # | Where | How | What it gives | Flag set |
|---|---|---|---|---|
| 1 | Propylaea | Arriving: `ch5_hector` starts by itself; Pegasus leaves after Itaios's first line. If the seal is missing, Melo's line gives it back (§13 Q76) | | `ch5_met_hector`, `ch5_pegasus_departed` |
| 2 | Propylaea | Use `item_athena_seal` on Hector (`item_starts`), or pick "Show him Athena's Olive-Leaf Seal." (the seal is kept) | The escort guards go ahead; the stairs open | `ch5_propylaea_open` |
| 3 | Erechtheion | Arriving: `ch5_erechtheion_arrival` starts by itself | | `ch5_erechtheion_arrived` |
| 4 | Erechtheion | Driada Sense reaches the olive tree (`sensed_flag`; the tree's `required_flag` until then) | Its `sensed` line; the slab and the slate note appear | `ch5_sensed_olive_roots` |
| 5 | Erechtheion | Slate note (`INSPECT_ZOOM`, close-up `inspect_zenon_note`): detail `hs_caryatid_latch` | Clue `clue_vault_latch`; the chalk note appears | `ch5_found_vault_latch` |
| 6 | Erechtheion | Chalk note (`PICKUP`, optional, §13 Q79) | Item `item_zenon_slate_note` | `ch5_took_slate_note` |
| 7 | Erechtheion | Cornice (`MELO_REACH`, `required_flag = ch5_found_vault_latch`, conversation `ch5_vault_stairs`) | The slab hides and the hidden stairs show | `ch5_vault_stairs_open` |
| 8 | Vault | Arriving: `ch5_zenon` starts by itself, ending on bluff 1 | Zenon joins the Suspects tab | `ch5_met_zenon` |
| 9 | Vault | Present `clue_cloaked_buyer` or `clue_mint_chalk` (§13 Q81) | "Aha!" and bluff 2 | `ch5_bluff1_broken` |
| 10 | Vault | Present `clue_three_owls_sketch` | "Aha!" and bluff 3 | `ch5_bluff2_broken` |
| 11 | Vault | Present `clue_eris_apple_crest` | "Aha!", the confession; the last line's `open_minigame` opens the Harmony Lock when the conversation closes | `ch5_zenon_confessed` |
| 12 | Vault | Solve the Harmony Lock (the Lock hotspot, `required_flag = ch5_zenon_confessed`, reopens it) | Uses up `item_athena_seal`; the follow-up `ch5_vault_gift`; Zenon and the guards leave; the gift shows; the stairs lead up | `ch5_vault_stabilized`, `ch5_zenon_arrested` |
| 13 | Vault | The stairs up (`DOOR`, `sets_flag`) | The Parthenon Sunrise | `ch5_reached_sunrise` |
| 14 | Sunrise | The reunions: 13 friends, 9 short conversations (optional, §13 Q84) | | |
| 15 | Sunrise | The Sunlit Acropolis Overlook (`EXAMINE`, conversation `ch5_curtain_call`) | The last line's `open_ending` fades THE END in (§20) | `ch5_complete` |
| 16 | – | `chapter.json`'s `complete_flag` is `ch5_complete`, and `finale` is `true` | No banner: THE END and **Return to Title** | |

- Clues: 1, the Hidden Caryatid Owl-Latch, needed to finish. Stories: 2, both optional hotspots: the Towering Marble
  Gateway (`myth_acropolis`) and the Porch of the Caryatids (`myth_erechtheion`). The cross-examination uses clues from
  Chapters 1–4.
- Suspects: `zenon_mastermind` ("Zenon (Mastermind)", Zenon's portrait, §13 Q78) joins when the partners meet him; his
  second note appears once he confesses.
- Chapter 5 has no `combinations.json` (Chapter 1's fallback lines play, §10) and no `has_mythic_magic` hotspot: Eris is
  grounded, so Driada Sense finds the olive roots in gold only.
- **Never stuck.** Every locked door or hotspot says what is missing, or stays hidden until it opens. Melo's tier-3 hint
  always names the next step. Hector gives the seal back if it is missing. Zenon's Clue button is there from his first
  bluff, a wrong clue costs nothing, and "Melo, what should we show him?" names the clue and adds it if it is missing.
  The Harmony Lock on the vault wall reopens the puzzle, and Ask Melo for Help can finish it. The Curtain Call needs
  nothing but reaching the sunrise.

**The conversations** (`data/ch5/dialogue/`):

| Conversation | Where and when | Notes |
|---|---|---|
| `ch5_hector` | Propylaea: arriving, Hector, and the seal | Scene 1: the arrival ends at a menu ("Show him Athena's Olive-Leaf Seal.", "We'll be back soon!"); later visits repeat Hector's doubt (`again`); `seal` (also by `item_starts`) opens the stairs; `after` once they are open |
| `ch5_erechtheion_arrival` | Erechtheion: arriving the first time | Scene 2, lines 1–6. Line 7 is the olive tree's `sensed` line, line 8 the close-up's detail, and lines 9–10 are `ch5_vault_stairs` |
| `ch5_vault_stairs` | Erechtheion: after Melo flips the owl-latch (the cornice's `conversation_id`) | Scene 2, lines 9–10 |
| `ch5_zenon` | Vault: arriving, then Zenon | Scene 3, lines 1–10: three bluffs in order (`conditional_starts` resume at the current one), Present Clue with list targets and two wrong-clue reactions, a "what should we show him?" hint per bluff, the confession; `open_minigame` on its last line |
| `ch5_vault_gift` | After the Harmony Lock (`follow_up_conversation`) | Scene 3, lines 11–14: the gift, and the guard leads Zenon away |
| `ch5_reunion_mother`, `_meidias`, `_exekias`, `_hector`, `_agora`, `_kallias`, `_philon`, `_kleon`, `_philosophers` | Sunrise: each friend | Scene 4, lines 1–9. Eleni and Sarpedon share `_agora`, Philon and Argos `_philon`, Thales, Kleobulina and Eudoxus `_philosophers` |
| `ch5_curtain_call` | Sunrise: the Sunlit Acropolis Overlook | Scene 4, lines 10–15; `open_ending` on its last line |

The slate close-up's lines are in `inspections.json`, the mini-game's in `minigames.json`, and the optional hotspots'
lines (the gateway, the torch, the Caryatids and the rock hollows) in `rooms.json`.

**Engine additions** (all optional, so earlier content works unchanged):

| Where | What | See |
|---|---|---|
| `chapter.json`, `GameData`, `GameUI` | `finale` (THE END instead of the banner) and `start_items` (kept or given on **On to Chapter N!**) | §10, §20 |
| `DialogueManager`, `GameUI` | The line key `open_ending` (`OVERLAY_ENDING`); `GameUI.show_the_end()` | §10, §18 |
| `TheEnd` | The game's last screen, and `data/ui/the_end.json` | §20 |
| `AcropolisVaultMiniGame` | The Three Owls Harmony Lock and its `settings` | §10, §20 |
| `PottersEyeOverlay.tscn` | The `inspect_zenon_note` pixel stand-in | §19 |
| `MiniGame`, `tools/validate_data.py` | The new UI text keys, `finale`, `start_items`, `open_ending` and `the_end.json` | §20 |

**Lines not in the script** (§13 Q77). The game needs these 34 lines, and the script does not have them. Their
`line_id`s are in `data/ch5/` like every other line. Please approve or rewrite them.

| # | Where | Line |
|---|---|---|
| 1 | Propylaea, stairs before the seal | **Itaios:** Hector's guards won't let anyone up those stairs—not without proof that Olympus isn't cursing Athens! |
| 2 | Hector, after the seal | **Guard Hector:** What are you waiting for? Up the stairs—and stay close to my guards! |
| 3 | Erechtheion, olive tree before Driada Sense | **Melo:** This old tree remembers every footstep... Let me use my Driada Sense on her roots—press Tab! |
| 4 | Erechtheion, the hollow slab | **Itaios:** It's hollow underneath, all right—but it won't budge an inch. There must be a latch somewhere! |
| 5 | Erechtheion, cornice before the close-up | **Melo:** That cornice is way up high... but what would I even look for up there? Let's find out where Zenon went first! |
| 6 | Erechtheion, picking up the chalk note | **Itaios:** We'd better keep Zenon's note. The Archons will want to see this! |
| 7 | Potter's Eye intro (the slate note) | **Itaios:** Potter's Eye time! Zenon's slate is covered in blue-green chalk scribbles... let's see what he was planning. |
| 8 | Vault, the Harmony Lock before the confession | **Melo:** That's the lock Zenon was trying to force open! Let's get the truth out of him first. |
| 9 | Zenon, bluff 1 hint (adds the Tall Cloaked Buyer and the Mint chalk if missing) | **Melo:** Who bought pale clay and blue-green chalk in the Kerameikos? Open the Clue button and show him the Tall Cloaked Buyer—or the chalk from the Mint! |
| 10 | Zenon, bluff 2 hint (adds the margin sketch if missing) | **Melo:** Remember the sketch of three owls on Zenon's own desk? Open the Clue button and show him the Three Owls Margin Sketch! |
| 11 | Zenon, bluff 3 hint (adds the Golden Apple Crest if missing) | **Melo:** Hephaestus found a tiny golden apple on every one of those chaos trinkets! Open the Clue button and show him Eris's Golden Apple Crest! |
| 12 | Zenon, wrong clue 1 | **Zenon:** Ha! A pretty little clue, but it proves nothing against the Head Astronomer! |
| 13 | Zenon, wrong clue 2 | **Zenon:** Is that the best you can do? I've seen cleverer reasoning from a sleepy owl! |
| 14 | Mini-game, intro | **Itaios:** Three stone niches: Craft, Civic Trust and Knowledge! Each owl relic goes home, then we turn the olive-leaf ring, and Athena's Seal goes in the center! |
| 15 | Mini-game, resume | **Melo:** Welcome back! The vault is still rumbling—let's hurry! |
| 16 | Mini-game, snap | **Melo:** That one belongs right there! Listen—the rumbling is calming down! |
| 17 | Mini-game, snap | **Itaios:** Click! A perfect fit. |
| 18 | Mini-game, wrong | **Melo:** Hmm, not quite! Which of Athena's gifts does that relic stand for? |
| 19 | Mini-game, wrong | **Itaios:** That relic belongs in a different niche. Let's try another one! |
| 20 | Mini-game, ring | **Itaios:** The olive-leaf ring is lined up with the three owls! |
| 21 | Mini-game, seal too early | **Melo:** Not yet! The Seal goes in last—once the three relics and the olive ring are in place. |
| 22 | Mini-game, help | **Melo:** Here, let me help! Whoosh... right where it belongs. |
| 23 | Mini-game, help | **Melo:** A little Dryad breeze, and... there! |
| 24 | Mini-game, complete | **Melo:** The rumbling stopped! Craft, Civic Trust and Knowledge—all in harmony! |
| 25 | Vault, the scrolls and seeds | **Melo:** Scrolls of craft, medicine and astronomy... and seeds for a thousand new olive trees. Best treasure ever! |
| 26 | Hint: down to the vault 1 | **Melo:** The secret stairs are open! Zenon must be somewhere down below the Parthenon. |
| 27 | Hint: down to the vault 2 | **Itaios:** Hector's guards are right behind us. Down the hidden stairs, partner! |
| 28 | Hint: down to the vault 3 | **Melo:** Go down the hidden stairs beside the Sacred Olive Tree to the Parthenon Vault of Wisdom. |
| 29 | Hint: up to the sunrise 1 | **Itaios:** The vault is safe and Zenon is on his way to the Archons. Listen—the whole city is celebrating up there! |
| 30 | Hint: up to the sunrise 2 | **Melo:** The Great Panathenaea is starting! Everyone we helped must be up on the Acropolis by now. |
| 31 | Hint: up to the sunrise 3 | **Melo:** Climb the stairs in the vault up into the sunrise! |
| 32 | Hint: the Curtain Call 1 | **Melo:** Look who came to the festival! Let's say hello to all our friends. |
| 33 | Hint: the Curtain Call 2 | **Itaios:** Meidias, Exekias, Hector, Eleni, Kallias, Philon, Kleon, Thales... even Mother! And what a view from up here! |
| 34 | Hint: the Curtain Call 3 | **Melo:** When you're ready, click the Sunlit Acropolis Overlook for one last look over Athens. |

Script lines used twice: Hector's doubt and Melo's *"Good thing we didn't come empty-handed!…"* (the arrival and later
visits, `again`), Itaios's *"Don't panic!…"* (the confession, and talking to Zenon again before the lock is solved),
Melo's *"Every olive tree in the city…"* (the arrival and the olive tree's `default`), and Melo's last line of the game
(*"In a city full of clever mortals…"*: the Curtain Call and the hints' `all_done`).

Other text written for Stage 11: the choice labels ("Show him Athena's Olive-Leaf Seal.", "Melo, what should we show
him?", "We need a moment to think.", "We'll be back soon!"), the hotspot names "Hollow Marble Slab", "High Marble
Cornice", "Three Owls Harmony Lock", "Scrolls & Eternal Olive Seeds" and "Sunlit Acropolis Overlook", Zenon's alibi,
the mini-game's title "The Three Owls Harmony Lock" and instructions "Return each owl relic to its niche!", the UI
texts "Lock pieces: {placed} of {total}", "The vault is in harmony!", "Pick up {name}", "Put {item} in the {name}
niche", "The {name} niche", "Turn the olive-leaf ring", "Place {item} in the center" and "Point at a niche or a
relic to learn more!", and THE END's "THE END" and "Return to Title".

---

## 27. Art Integration (built in Stage 12)

The owner's 77 generated pictures (uploaded as `raw_gpt_assets/`, removed once placed) were turned into the **153 files**
in `art/` by `tools/import_raw_art.py`. The game never runs the tool: it loads `art/` through `AssetLoader` as always, so
every rule of §7 still holds, and every scene still runs with `art/` empty (the blockouts, checkerboards and code
drawings come back).

**Re-running the tool** (only needed if the raw pictures change):

```bash
pip install pillow numpy opencv-python-headless
python3 tools/import_raw_art.py <folder with the raw pictures> --report
```

- It writes only the files listed below, and overwrites them; other files in `art/` are left alone. Without OpenCV it
  skips Itaios's and Melo's sprites, with a note. Once the artist has replaced one of its files by hand, do not re-run
  it over that file.
- Sheets are read in reading order (left to right, then top to bottom). The tool's tables say which figure is which
  (`SPRITE_SHEETS`, `ITEM_SHEETS`, `UI_KIT`, `MEDALLIONS`, `PIPE_TILES`); a sheet with a different number of figures
  stops it with an error.
- Then open Godot, so it imports the new files, and run `python3 tools/validate_data.py --assets`.

**How pictures are cut.** Only the flat background colour that touches the picture's edge is removed, so a white tunic
stays white. Each figure is shrunk once, with a filtered resize, to the size the game draws it at, and then every pixel is
made fully opaque or fully clear, so edges stay crisp with Nearest filtering and nothing is scaled at run time (§3).
Item and clue icons get a 1 px dark outline. Import settings: `project.godot`'s `[importer_defaults]` makes every
texture Lossless with no mipmaps and no VRAM compression, and each `.import` file in `art/` says the same.

**The map.**

| Raw picture | Becomes (in `art/`) | How |
|---|---|---|
| `<room_id>.png` (27) and `title_bg.png` | `backgrounds/bg_<room_id>.png`, `backgrounds/bg_title.png` | As they are, 480×270 |
| `sprites_ch1_npcs_sheet.png` | `characters/<id>/<id>_idle.png` for mother, meidias, hector, exekias, sarpedon | Each figure shrunk to its height: 85, 90, 99, 90, 87 px (Stage 13; 72, 76, 84, 76, 74 before) |
| `sprites_ch2_npcs_sheet.png` | eleni, kallias, philon, kleon, argos | 85, 90, 90, 92, 40 px |
| `sprites_ch3_npcs_sheet.png` | thales, kleobulina, zenon, eudoxus, pegasus | 92, 87, 94, 72, 118 px |
| `sprites_ch4_olympians_a.png` | hermes, apollo, hephaestus, aphrodite | 92, 97, 94, 94 px |
| `sprites_ch4_olympians_b.png` | athena, zeus, hera, eris | 99, 101, 97, 94 px |
| `steam_capsule_art.png` | `characters/itaios/itaios_idle.png`, `characters/melo/melo_idle.png` (52×70), `ui/store_capsule.png` | The partners are cut out of the painting (OpenCV GrabCut with hint boxes) and shrunk at one scale, so Itaios is 70 px tall (Stage 13; 64 before), feet on the bottom row |
| `<speaker>_neutral.png` (23) | `portraits/<speaker>/<speaker>_neutral.png` | A square around the head, 64×64 |
| `itaios_portraits_sheet.png`, `melo_portraits_sheet.png` | `portraits/<partner>/<partner>_<expression>.png` (6 each) | A 3×2 grid: neutral, happy, surprised; thinking, worried, suspicious |
| `items_ch1_sheet.png` … `items_ch4_sheet.png` | `items/<icon>.png`, the 18 items of Chapters 1–4 | Fitted in 22×22 with an outline, on 24×24 |
| `inspect_<id>.png` (5) | `backgrounds/insp_inspect_<id>.png` | A 360×270 crop around the details, shrunk to 256×192 |
| `flashback_ch1_p1.png` … `_p3.png` | `backgrounds/fb_ch1_origin_memory_1.png` … `_3.png` | 320×180 |
| `minigame_ch1_decoy_amphora.png` | `backgrounds/mg_ch1_vase_reconstruction.png` (112×176) | The pot alone; the puzzle cuts it into shards |
| `minigame_ch2_pipes_sheet.png` | `backgrounds/mg_ch2_agora_pipes.png` (192×32) | Six 32×32 tiles: straight, elbow, T, cross, stone, glow |
| `minigame_ch3_star_rings.png` | `backgrounds/mg_ch3_constellation_dome.png` (196×200) | The dome alone |
| `minigame_ch4_olympian_medallions.png` | `backgrounds/mg_ch4_olympian_symbols.png` (256×48) | Eight medallions at 32 px, 16 px copies below, in symbol order (thunderbolt, peacock feather, owl, winged sandal, lyre, hammer, dove, trident) |
| `minigame_ch5_vault_lock.png` | `backgrounds/mg_ch5_three_owls_lock.png` (278×180) | The lock (150×180), then the amphora, coin stamp, astrolabe and Athena's seal at 32 and 16 px |
| `ui_frame_kit.png` | `ui/ui_hud_scroll.png`, `ui_hud_map.png`, `ui_hud_melo.png`, `ui_hud_settings.png` (16×16), `ui/ui_panel_parchment.png`, `ui_satchel_bar.png`, `ui_scroll_parchment.png` | The HUD buttons are used; the panels are not yet (§13 Q92) |

**Made from other art** (§13 Q90). The pack has no picture of these, so they are cut or changed from one it has. A drawn
picture with the same name replaces each.

| File (in `art/`) | Made from |
|---|---|
| `characters/itaios/itaios_idle.png`, `characters/melo/melo_idle.png` | The store capsule painting (above) |
| `characters/escort_guard/escort_guard_idle.png`, `portraits/escort_guard/escort_guard_neutral.png`, `portraits/guards/guards_neutral.png` | Hector's sprite and portrait, his blue turned red |
| `portraits/herma/herma_neutral.png` | The Herma in the Agora painting |
| `items/clue_backwards_stamp.png`, `clue_hollow_herma.png`, `clue_reflected_sunbeam.png`, `clue_echo_pebble.png`, `clue_mirror_prism.png`, `clue_eris_apple_crest.png`, `clue_vault_latch.png` | A detail of the close-up that gives the clue |
| `items/clue_decoy_vase.png` | The decoy amphora |
| `items/clue_chalk_scroll.png` | The torn scroll scrap (Chapter 1's item sheet) |
| `items/clue_vault_of_wisdom.png`, `items/zenon_slate_note.png` | The vault lock and the slate in the Chapter 5 mini-game picture |
| `items/clue_zenon_culprit.png` | Zenon's portrait |
| `items/clue_mint_chalk.png`, `clue_three_owls_sketch.png`, `clue_kleon_ostrakon.png` | A detail of the Mint, Zenon's Study and the Bouleuterion paintings |
| `items/clue_eris_tingle.png` | Melo's surprised portrait |
| `items/clue_cloaked_buyer.png` | Zenon's sprite as a dusky purple silhouette |

**Painted props** (`ArtProp`, `src/core/ArtProp.gd`). A room painting cannot change with the story, so a small picture is
drawn over it while a flag condition holds. Add a `Node2D` with the script under the room's `Background/ArtProps`, put its
position at the picture's top-left pixel in the painting, and set `texture_path` and `show_when_flag`. It draws nothing
while the room shows its blockout (no painting). `tools/validate_data.py` checks the path and the flag.

| Picture (`art/backgrounds/`) | Room, node | Shown while | What it shows |
|---|---|---|---|
| `prop_ch1_house_satchel_gone.png` | `ch1_house`, `SatchelGone` | `ch1_found_satchel` | The floor where the satchel was, copied from beside it |
| `prop_ch1_workshop_decoy.png` | `ch1_workshop`, `DecoyAmphora` | `ch1_vase_rebuilt` | The mended chicken decoy on the workbench |
| `prop_ch2_fountain_house_open_grate.png` | `ch2_fountain_house`, `OpenGrate` | `ch2_pipes_solved` | The open pit and the clay pipe elbow |
| `prop_ch4_apollo_terrace_key_gone.png` | `ch4_apollo_terrace`, `TuningKeyGone` | `ch4_got_tuning_key` | Sky where the key glinted on the pillar |
| `prop_ch5_erechtheion_vault_stairs.png` | `ch5_erechtheion`, `VaultStairs` | `ch5_vault_stairs_open` | Stairs down where the slab was |

Things painted into a room that cannot be covered cleanly stay visible after they are taken (§13 Q88).

**Rooms** (§13 Q87, Q93). Each room's floor outline and obstacles, `TopY` and `BottomY`, hotspots, walk markers, entry
markers and NPCs follow its painting. All 27 paintings are 480 wide, so no room scrolls. A way out with no painted door
is a door hotspot along the room's edge. The blockouts were not changed, so they no longer line up with the hotspots.

**Characters** (§13 Q94). The pack has one still pose per character, so every character's art is a single-frame
`<id>_idle.png`, and `CharacterSprite` moves it in whole pixels:

| Motion | When | How |
|---|---|---|
| Breathing | Standing (idle) | Every 2.6 s (each character 85–115% of that, starting at its own moment, so a crowd never moves in step), the upper body rises 1 px for 42% of the breath. The art is drawn in two parts split at 56% of its height, and the waist row is repeated, so the figure stays whole |
| Talking | While this character's conversation line is typing | The upper body nods 1 px, five times a second (Stage 13: a bounce, §28) |
| Step bob | Walking or flying | 1 px, two steps a second (Stage 13: a stride that follows the distance walked, with a lean and a squash, and Melo's wing flutter, §28) |
| Hover | Melo, always | Her float, as before (§16) |
| Facing | Walking, turning to talk | A horizontal flip, as before |

Strips with several frames animate themselves and get none of this. **Fallbacks:** a missing `walk_side` or `fly_side`
strip uses the character's idle art (so the partners walk and fly in their standing pose); a missing portrait expression
uses `_neutral` (`PortraitFrame`). Itaios and Melo are both 52×70 (48×64 before Stage 13), as §6 requires. Every NPC's `frame_size` is its
sprite's size, and the depth scale (§3) applies to all of them.

**Not in the pack** (the game draws its own until they exist): the `shoppers` portrait, THE END's `bg_the_end.png`, the
11 achievement pictures `ui_ach_<id>.png`, the partners' `walk_side` / `fly_side` strips, every cursor icon
(`ui_cursor_<verb>.png`), the City Map (`ui_city_map.png`), its pins and close button, the satchel bag icon
(`ui_satchel.png`), the title logo, and every sound.

**Where the art and the data disagree** (§13 Q91): Aphrodite's medallion shows a rose and a mirror (her symbol is a
dove); the forged-shard close-up has no test print (its intro line mentions one); the painted Sky Dome's constellations
are not at the data's angles, so it only fades in once the rings are aligned.

---

## 28. The Owner's 4.7.2 Fixes: Title Screen, Scale, Portraits & Motion (built in Stage 13)

**Title screen windows.** Every window on the title screen is built the same way, so none can be cut off or drift:

| Window | Layout | Size |
|---|---|---|
| The name box, the replace and delete questions | `_make_dim()`: a full-screen `ColorRect` (stops clicks) holding a full-rect `CenterContainer` (ignores clicks); the box is its child | 236×74 (`DIALOG_SIZE`; the question wraps) |
| Profiles | The same dim; in the CenterContainer a 320×236 holder with the scroll picture (full rect) and the slot column (full rect, 20 px margin) | 320×236 (`PROFILES_SCROLL_SIZE`) |
| Settings (`SettingsMenu.tscn`) | Dim → `Center` (CenterContainer) → `Holder` (316×262) → `%Scroll` and `%Content` (full rect, 14/17 px margins) | 316×262 |

- **Enter** in the name box: `_on_name_edit_gui_input()` takes Enter and keypad Enter (not with Alt) before the
  LineEdit does, and `_unhandled_input()` does the same while the box is open. Opening the box focuses the LineEdit
  (and calls `edit()` where it exists, Godot 4.4+).
- **The title** is `title` in `data/ui/title_screen.json` ("Blame the Gods!"); the window title and project name are
  unchanged (§13 Q97). The partners stand beside the menu in 52×70 frames.
- **Menu buttons** (`PixelUI.style_menu_button()`): each state is a 12×12 picture made in code by
  `PixelUI.make_menu_button_box(state)` (`normal`, `hover`, `pressed`, `disabled`), drawn as a 9-slice `StyleBoxTexture`
  (margins 3, 3, 3, 4): an ink outline with notched corners, a bronze bevel (`BRONZE_LIGHT` top left, `BRONZE_DARK`
  bottom right, the other way round when pressed), a terracotta line and a parchment face (`HONEY` when pointed at).
  Focus is a gold outline. Title buttons are 128×21 (`MENU_BUTTON_SIZE`).

**Character sizes.** At mid-floor (depth scale 1.0) the room is 270 pixels tall:

| Who | Sprite (W×H) | Share of 270 |
|---|---|---|
| Adults (mother, meidias, hector, exekias, sarpedon, eleni, kallias, philon, kleon, thales, kleobulina, zenon, hermes, apollo, hephaestus, aphrodite, athena, zeus, hera, eris, escort_guard) | 85–101 tall (median 92) | 31–37% |
| Itaios / Melo | 52×70 canvas; Itaios 70 tall, Melo 67 (she hovers 13 px up) | 26% (76% of the median adult) |
| Eudoxus | 30×72 | 27% |
| Argos | 51×40 | 15% |
| Pegasus | 115×118 | 44% |

- To change them: the heights are `SPRITE_SHEETS` in `tools/import_raw_art.py`, and the partners' `PARTNER_SCALE` and
  `PARTNER_CANVAS`. Re-run the tool (§27), then set each `Npc` node's `frame_size` to its new sprite size.
- The default canvas (52×70) is in `CharacterSprite.frame_size`, `Npc.frame_size` and `AssetLoader`'s placeholder size
  for `art/characters/`.
- `BaseRoom.scale_at_top` is 0.86 and `scale_at_bottom` 1.14 (was 0.78 and 1.05). Melo's `hover_height` is 13 and
  `side_offset` 39 (was 12 and 36).
- Melo takes the side behind the way Itaios faces, unless there is no room (less than half her offset from the room's
  edge); then she takes the other side. An arrival spot near the left edge needs x ≥ about 1.5 × 39 × the depth scale,
  or she swaps sides.

**Arrival spots moved** (§13 Q103):

| Room | What moved |
|---|---|
| `ch2_agora_square` | From the Bouleuterion: the partners face left, so Melo is not behind Eleni |
| `ch2_stoa_poikile` | `Default` to (330, 252), in front of Argos; from the Agora to (420, 232) |
| `ch4_sky_forge` | From Apollo's Terrace to (66, 246), in front of Hephaestus; from the Sanctuary to (418, 236) |
| `ch5_erechtheion` | From the vault to (212, 222) |
| `ch5_propylaea` | Pegasus at (40, 236), a little further back, so the partners stand in front of him; `Default` (128, 246) |
| `ch5_parthenon_vault` | The escort guards at (126, 220) and (154, 228), behind the partners; the stairs arrivals at (66, 246); `Default` (230, 246) |
| `ch5_panathenaea_sunrise` | `Default` and the vault's stairs at (64, 236), so Melo keeps the left side, clear of Mother |

**Portrait frames** (`PortraitFrame`). The frame `TextureRect` (68×68, the border and background) has
`clip_contents`. The portrait `TextureRect` is its child, anchored to the full rect inside the border
(`PRESET_FULL_RECT`, offsets = the border), `EXPAND_IGNORE_SIZE` and `STRETCH_KEEP_ASPECT_CENTERED`. The talking bob
moves its top and bottom offsets by the same pixel (`_set_bob()`), so the picture never leaves the frame. The speaker
is lit and the listener dimmed, as before (§6, §18).

**The satchel lip** (`ItemSatchel`). Closed, the bar sits just below the screen. A `Lip` control (invisible, 5 px tall,
as wide as the bar, at the bottom edge) stops mouse clicks while the bar is closed and lets them through while it is
open. Pointing at it opens the bar (`is_mouse_over()`), and a click on it opens it too.

**Motion** (`CharacterSprite`). For single-frame art only; a strip with several frames animates itself instead. The art
is drawn as up to three `Sprite2D` slices of the same texture: the legs (below 56% of the height), the upper body, and,
for Melo (`flutter_wings`), her wings (the left 37% of the upper body). Slices move by whole pixels; where two meet, one
row or column is repeated or left out, so the figure stays whole. Nothing is rotated or resampled (§2, §3).

| Motion | Who, when | How |
|---|---|---|
| Stride | Walking | Every 30 px walked (at depth scale 1.0), four quarter steps. The whole figure rises 1 px for two of them, and the upper body squashes 1 px, then stretches 1 px (`STRIDE_BOBS`, `STRIDE_LIFTS`). A slower walk steps more slowly |
| Lean | Walking or flying, while moving faster than 6 px/s | The upper body (and wings) shift 1 px the way the character faces |
| Breathing | Standing | As in Stage 12 (§27): the upper body rises 1 px for 42% of a breath of about 2.6 s, each character at its own pace |
| Talking | While this character's line types | A bounce of the upper body: up 1, up 1, level, down 1, eight beats a second |
| Wing flutter | Melo | Her wings spread 0, 1, 2, 1 px outwards: 6 beats a second while hovering, 16 while flying |
| Hover and follow | Melo | Her float (2 px, `bob_speed`) and her spring follow-lag behind Itaios (`follow_smooth_time` 0.35 s), as before (§16) |
| Facing | Everyone | A horizontal flip; the slices are mirrored with it |
