# CLAUDE.md: Itaios & Melo

This is the design and tech contract for every AI session and human contributor.
**Read this whole file before changing anything.** Sections marked **LOCKED** change only
with the project owner's explicit approval. If a request conflicts with a LOCKED rule,
stop and ask.

---

## 0. Current Status

| | |
|---|---|
| Current stage | **Stage 3, Dialogue engine, portraits and Present Clue: complete** (see §15). The proposed Stage 2 was partly folded into Stage 3; SaveManager and SceneRouter are still to do. |
| Gameplay code | Rooms, movement and cursor (§16). Text-first dialogue with portraits, choices, flags, clues and presenting clues, plus a minimal Detective Scroll with a Clues tab (§17). One test conversation. No items, saves or room changes yet; progress lives in memory until the game closes. |
| Main scene | `res://scenes/rooms/ch1/ch1_pottery_workshop.tscn`, the walking sandbox, used until `TitleScreen` exists. The Stage 0 self-test still runs with F6 on `scenes/core/Diagnostics.tscn`. |
| Engine target | Godot **4.3** stable (minimum), GL Compatibility renderer |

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
    scale with depth, from 0.78 at the back wall to 1.05 in the foreground by default (§16). The scale is snapped so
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

UI is laid out in 480×270 coordinates. The minimum font size is **8 px at base resolution** (32 px on a 1080p screen). Subtitle size will be adjustable in Settings.

---

## 4. Folder Structure (LOCKED)

```
project.godot              Engine config: display, input, audio bus layout
default_bus_layout.tres    Audio buses: Master, Music, SFX, Voice
CLAUDE.md                  This contract
src/
  autoload/                Singletons, registered in this order (Project Settings > Globals > Autoload):
                           GameState.gd       ✔ flags, clues, myth entries (in memory, Stage 3)
                           AudioManager.gd    ✔ buses, music crossfades, SFX, text blips (Stage 3)
                           DialogueManager.gd ✔ runs dialogue JSON, owns the DialogueBox (§17)
                           SaveManager.gd, AchievementManager.gd, SceneRouter.gd   (planned)
  core/                    Reusable base classes: room, character, hotspot, cursor, mini-game
                           AssetLoader.gd     ✔ zero-crash texture/audio loader
                           DataLoader.gd      ✔ zero-crash JSON loader (minimal, Stage 1)
                           ContentDB.gd       ✔ speaker, clue and myth lookups from data/ (Stage 3)
                           TextFormat.gd      ✔ the [greek] text tag and plain-text helper (Stage 3)
                           BaseRoom.gd        ✔ room layers, floor, depth, camera, clicks (§16)
                           CharacterSprite.gd ✔ shared character renderer (equal partners)
                           Itaios.gd          ✔ walks on the floor (NavigationAgent2D)
                           Melo.gd            ✔ flies beside Itaios, or anywhere
                           Npc.gd             ✔ a standing NPC, such as Master Meidias (minimal, Stage 3)
                           Hotspot.gd         ✔ clickable area (minimal, Stage 1; conversation_id in Stage 3)
                           Diagnostics.gd     ✔ dev self-test (not gameplay)
  ui/                      SmartCursor.gd ✔, DialogueBox.gd ✔, DetectiveScroll.gd ✔ (Clues tab only),
                           PortraitFrame.gd ✔ and PixelUI.gd ✔ (helpers with no scene of their own);
                           HUD, ItemSatchel, PottersEye, CityMap, Settings, TitleScreen, DebugConsole   (planned)
scenes/
  core/                    Diagnostics.tscn ✔, BaseRoom.tscn ✔, Itaios.tscn ✔, Melo.tscn ✔
  ui/                      One scene per src/ui script: SmartCursor.tscn ✔, DialogueBox.tscn ✔,
                           DetectiveScroll.tscn ✔
  rooms/ch1/ … ch5/        Room scenes, named by room ID; they inherit BaseRoom.tscn
                           ch1_pottery_workshop.tscn ✔ (walking sandbox + Stage 3 test conversation)
  minigames/               Mini-game scenes
data/
  ui/                      Game-wide interface text (added in Stage 1, owner-approved): cursor.json ✔,
                           dialogue.json ✔, detective_scroll.json ✔, speakers.json ✔ (Stage 3)
  ch1/ … ch5/              items.json, combinations.json, clues.json, suspects.json, myths.json,
                           hints.json, inspections.json, rooms.json, dialogue/*.json
                           ch1 so far: clues.json ✔, myths.json ✔, dialogue/ch1_meidias_test.json ✔ (test)
art/
  backgrounds/ characters/ portraits/ items/ ui/
audio/
  music/ sfx/ voice/ch1/ … ch5/
tools/                     Python helpers: validate_data.py, export_voice_sheet.py (planned)
                           Contains .gdignore, so Godot never imports or exports this folder.
```

Empty folders hold a `README.md` describing what goes there, because Git does not track empty folders.

---

## 5. Naming Conventions

| What | Style | Example |
|---|---|---|
| Scripts and the scenes that pair with them | PascalCase, same name | `src/ui/DialogueBox.gd` ↔ `scenes/ui/DialogueBox.tscn` |
| Content identified by a data ID | lowercase snake_case = the ID | `scenes/rooms/ch1/ch1_agora.tscn`, `art/items/clay_shard.png` |
| Backgrounds | `bg_<chapter>_<room>.png` | `bg_ch1_agora.png` |
| Character sprites | `<character>/<character>_<anim>.png`. Animations in use: `idle` (everyone), `walk_side` (Itaios), `fly_side` (Melo) | `art/characters/itaios/itaios_walk_side.png` |
| Cursor icons | `ui_cursor_<verb>.png` | `art/ui/ui_cursor_pick_up.png` |
| Portraits | `<character>/<character>_<emotion>.png`, emotions as in §17 | `art/portraits/melo/melo_happy.png` |
| Music, SFX, UI sounds | `mus_`, `sfx_`, `ui_` prefix | `mus_ch1_agora.ogg`, `sfx_door_creak.ogg` |
| Voice lines | `<line_id>.ogg` | `audio/voice/ch1/ch1_agora_0001.ogg` |
| Input actions, JSON keys, IDs | snake_case | `toggle_satchel`, `"line_id"` |
| GDScript | `snake_case` functions and variables, `_private` with a leading underscore, `CONSTANT_CASE`, `PascalCase` for `class_name`, signals in past tense (`item_added`) | |

---

## 6. Characters (LOCKED)

**Itaios** (data ID `itaios`): a 10-year-old Athenian potter's apprentice with warm chestnut-brown, softly wavy hair, a linen tunic and a clay-smudged apron.

**Melodeia, "Melo"** (data ID `melo`): a curly honey-blonde fairy Dryad with olive-leaf wings who floats gracefully beside Itaios. Melo is equal-partner-sized, never a tiny sidekick sprite.

**Equal-partner rules:**
- **Same in-world canvas.** Both use the same sprite canvas (default 48×64) and similar visible height. Melo floats with a gentle bob that moves in whole pixels.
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
| `art/characters/` | 48×64 per frame |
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
```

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
- The volume sliders in Settings will call `AudioManager.set_bus_volume(bus, 0.0–1.0)`. Ducking music under voice is AudioManager's job (planned, with voice acting). No bus effects yet.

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
| `show_hotspots` (hold) | Tab | | LB |
| `hint` | H | | D-pad Down |
| `toggle_fullscreen` | F11, Alt+Enter | | |
| `toggle_debug_console` | `` ` `` (key left of 1) | | |
| `cursor_left` / `right` / `up` / `down` | | | Left stick (virtual cursor, planned) |

Note: Alt+Enter also matches `advance_dialogue`'s Enter. The DialogueBox ignores Enter while Alt is held (since Stage 3).

In use since Stage 1: `interact` performs whatever the SmartCursor shows (walk, or the hotspot's verb). `examine` is mapped but not used yet (§13).

In use since Stage 3 (§17):
- `advance_dialogue` and `interact` (left click anywhere, Space, Enter, gamepad A) finish the typing line, or go to the next one.
- `toggle_scroll` (J) opens the Detective Scroll to read clues. During a suspect conversation's choices it opens it to present a clue.
- `pause_menu` (Esc) closes the Scroll. Godot's `ui_up` / `ui_down` / `ui_accept` move between and pick choices.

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

Game-wide files live in `data/ui/`:

| File | Purpose |
|---|---|
| `ui/cursor.json` | SmartCursor hover labels, keyed by verb ID (`walk`, `look`, `pick_up`, `talk`, `use`, `send_melo`, `go_to`; `default` stays empty) |
| `ui/dialogue.json` | DialogueBox text: the Clue button, the "new clue" and "new myth" notes (`{name}` and `{title}` are filled in), and the "Aha!" and "Hmm..." banners |
| `ui/detective_scroll.json` | Detective Scroll text: title, tab, prompt and button labels, empty-list messages |
| `ui/speakers.json` | Everyone who can speak, keyed by speaker ID: `name` (name plate), `blip` (`itaios`, `melo` or `npc`) and optional `blip_pitch` (1.0 = normal) |

Working schemas added in Stage 3 (to be locked in the data stage):

| File | Shape |
|---|---|
| `chN/clues.json` | `{ "<clue_id>": { "name": "...", "description": "..." } }` |
| `chN/myths.json` | `{ "<myth_id>": { "title": "...", "text": "..." } }` |
| `chN/dialogue/<conversation_id>.json` | See §17. The file name must equal `conversation_id`. |

- Text in dialogue, clues and myths may use Godot BBCode (`[b]`, `[i]`, `[color]`) plus the house tag for Greek words:
  `[greek]agora[/greek]` (blue italics) or `[greek=marketplace]agora[/greek]` (adds a soft "(marketplace)" after it).

- Files are UTF-8 with 2-space indentation. No comments (Godot's JSON parser rejects them) and no trailing commas (Godot 4.3 tolerates them, but standard JSON and Python's `json`, used by `validate_data.py`, do not).
- Load JSON with `DataLoader.load_dictionary(path)` (§16). A missing or broken file logs one red error and returns `{}`.
- IDs are lowercase snake_case and **unique across all chapters**. Files refer to each other by ID only.
- Voice file = `audio/voice/chN/<line_id>.ogg`. Item icon = `art/items/<item_id>.png`.
- `tools/validate_data.py` (planned) checks syntax, unique IDs, cross-references and asset presence.

---

## 11. GDScript Standards

- **Static typing everywhere:** `var count: int`, `func f(x: float) -> void`, and typed loop variables (`for id: String in ids`).
- **Indentation and docs:** tabs for indentation (Godot default), and `##` doc comments on every public function.
- **`class_name`:** use it for reusable classes in `src/core` and `src/ui`. **Never** use it on autoload scripts, because the name clashes with the autoload name.
- **Nodes and signals:** prefer signals to polling. Use `%UniqueName` or exported `NodePath`s, and avoid long `get_node("../../..")` chains.
- **Zero red errors.** The only acceptable yellow warnings are AssetLoader's "missing" notices. For integer division use `floori(float(a) / b)` or `>> 1` to avoid warnings.
- **Constants:** bus names, action names and similar strings are defined once as constants in the owning singleton.
- **Debug-only tools:** Diagnostics and DebugConsole are unreachable in release builds (gate them with `OS.is_debug_build()`).

---

## 12. Platform, Export & Release Notes

- **Targets:** Windows x86_64 and macOS universal (Intel + Apple Silicon), sold on Steam and Epic.
- **Export presets:** not created yet. When they are:
  - Add `*.json` to *Filters to export non-resource files*, **or the game data will not ship**.
  - Exclude `*.md`. `tools/` is already excluded by its `.gdignore`.
- **Cloud saves:** Steam Cloud and Epic cloud saves should sync the `saves/` folder inside the user data directory (§3).
- **macOS:** code signing and notarization are required (Apple Developer account).
- **Windows:** code signing is recommended to avoid SmartScreen warnings.
- **To do before release:** a game icon (`.ico` and `.icns`) and a decision on the Godot boot splash.
- **Release checklist (it grows each stage):**
  - [ ] `AssetLoader.get_missing_assets()` is empty after a full playthrough.
  - [ ] `tools/validate_data.py` passes.
  - [ ] DebugConsole and Diagnostics are unreachable in the release build.
  - [ ] No red errors in a full playthrough log.
  - [ ] `run/main_scene` points to TitleScreen, not the Stage 1 sandbox.
  - [ ] The six Stage 1 test hotspots in `ch1_pottery_workshop` are replaced by real, data-driven hotspots.
  - [ ] The Stage 3 test conversation (`ch1_meidias_test`), its two test clues and the placeholder Master Meidias are replaced by real Chapter 1 content.

---

## 13. Open Questions (owner decision needed)

1. **Steam and Epic achievements and cloud.** The platform SDKs need a GDExtension (for example GodotSteam or EOS), which conflicts with "zero third-party plugins". Options:
   - (a) Local-only achievements.
   - (b) Allow one approved platform-SDK exception.
   - (c) Decide later. AchievementManager will be backend-agnostic either way.
2. **Room-specific and mini-game scripts.** The folder contract has no home for them. Proposal: `src/rooms/chN/` and `src/minigames/`, mirroring `scenes/`.
3. **Localization.** Which languages at launch? Keeping all text in `data/` keeps this possible.
4. **Large binaries.** Use Git LFS for `art/` and `audio/`?
5. **First-launch display.** Fullscreen or windowed? Should there be an optional "fill screen" (non-integer) mode for 720p screens and the Steam Deck?
6. **Potter's Eye mechanic.** The input map assumes a toggle on E or RB.
7. **UI and subtitle font.** Which font, and is a dyslexia-friendly option needed?
8. **Prop art.** Floor props that characters walk behind (like the workshop's potter's wheel) need their own sprites, but §4 has no folder for them. Proposal: `art/props/<prop_id>.png`, drawn by a small prop node inside `YSortEntities`.
9. **Right-click.** `examine` is mapped to right-click but unused. Should it Look from where Itaios stands (no walking), or stay unused so the game is truly one-click?
10. **Cursor size.** Cursor icons are 16×16 art pixels (64 px on a 1080p screen, 128 px on 4K). Keep that size, or draw them smaller (for example 12×12)?
11. **Stage 2 leftovers.** SaveManager and SceneRouter were never built (Stage 3 delivered GameState and AudioManager early). Build them as the next stage? Until then, flags and clues are forgotten when the game closes.
12. **Text blips later.** Blips play on the SFX bus now. When voice acting arrives, should lines without a voice file keep their blips, and should Settings offer "voice blips on/off"?
13. **Partner frame with NPCs.** Itaios and Melo share the left frame in NPC conversations and swap as they speak. Keep this, or show both partners (three frames)?
14. **Interface chrome.** The dialogue panel, Greek-key border, portrait frames and Scroll are drawn in code (`PixelUI`). Keep them, or have the artist paint 9-slice versions in `art/ui/`?
15. **Clue pictures.** Clues have no picture folder. Proposal: `art/clues/<clue_id>.png` at 24×24, shown in the Scroll.
16. **Who is in `speakers.json`.** It holds every speaker, chapter NPCs included, as one cast list. Keep that, or move NPC entries into `data/chN/`?

---

## 14. Stage Discipline (LOCKED)

At the end of **every** stage:
1. Tick the stage in §15 and list what was delivered.
2. Write **exact manual test steps a non-coder can follow** (open Godot, press F5, see or hear X).
3. Update §0 Current Status, and §13 if new questions came up.
4. Never start the next stage's work early.

---

## 15. Completed Stages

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

  > Since Stage 1, **F5 opens the workshop sandbox**. To run this self-test, open `scenes/core/Diagnostics.tscn`
  > (FileSystem panel, double-click) and press **F6** (*Run Current Scene*) wherever the steps below say F5.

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

  > Since Stage 3, Master Meidias also stands by the kiln, and the six objects below behave exactly as before.
  > His conversation is tested in the Stage 3 steps.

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

- [ ] **Stage 2: Core singletons skeleton** (proposed after Stage 1, never built as its own stage)
  - The owner went on to Stage 3. Stage 3 delivered two of its pieces early: `GameState` (in memory only) and `AudioManager`.
  - **Still to do:** `SaveManager`, `SceneRouter` (room changes and fades) and a persistent UI layer. See §13 question 11.

- [x] **Stage 3: Text-first dialogue engine, portraits and "Present Clue"**
  - **Owner decisions made during this stage:**
    - The listening portrait frame may dim, the same way for every character (§6 amended).
    - Build only what dialogue needs: a minimal `GameState` and a minimal Detective Scroll (Clues tab only).
      Hiding the Item Satchel is wired up as a group, ready for when the Satchel exists.
    - No voice-file playback yet. Lines keep their `line_id` so voice acting can be added later.
  - **Delivered:**
    - Autoloads `GameState`, `AudioManager` and `DialogueManager`, registered in `project.godot` in that order.
    - `AudioManager`: Music/SFX/Voice bus constants, smooth music crossfades (real tracks loop), a pooled SFX player, soft
      procedural text blips in three voices (`itaios`, `melo`, `npc`), and built-in chimes for "Aha!", "new clue" and
      "not quite" while their sound files are missing. It now also plays the Stage 1 interaction tick.
    - `DialogueManager`: strict JSON loading and checking (§17), branching choices with `required_flag` and
      `hide_if_flag`, `set_flag` / `add_clue` / `add_myth_entry`, faded "already asked" choices, and Present Clue with
      the "Aha!" chime or a gentle, rotating wrong-clue reaction (no penalty). It hides the `hide_during_dialogue` group
      while talking.
    - `scenes/ui/DialogueBox.tscn` + `src/ui/DialogueBox.gd` (CanvasLayer 20): a parchment panel with a Greek-key border
      across the bottom quarter, two identical `PortraitFrame`s with name plates, typewriter text with punctuation pauses,
      a bouncing "next" arrow, choices, the Clue button, and "new clue" / "Aha!" notes.
    - `scenes/ui/DetectiveScroll.tscn` + `src/ui/DetectiveScroll.gd` (CanvasLayer 30, instanced by `BaseRoom.tscn`):
      a Clues tab to browse (J) or to present a clue from.
    - `src/core/ContentDB.gd`, `src/core/TextFormat.gd` (the `[greek]` tag), `src/core/Npc.gd`, `src/ui/PixelUI.gd`
      (all interface chrome is drawn in code, pixel-exact).
    - `Hotspot.conversation_id`, and `BaseRoom` ignores clicks while a conversation or the Scroll is open.
    - Data: `data/ui/dialogue.json`, `detective_scroll.json` and `speakers.json`; `data/ch1/clues.json` (two test clues),
      `data/ch1/myths.json` (the Panathenaea), and `data/ch1/dialogue/ch1_meidias_test.json`.
    - In `ch1_pottery_workshop`: the placeholder NPC **Master Meidias** by the kiln, with a Talk hotspot that starts the
      test conversation.
  - **How it was verified:**
    - It ran live in the **official Godot 4.3 build** (Linux, GL Compatibility on a virtual display), with every default
      GDScript warning raised to an error. There were no red errors. The only yellow lines are AssetLoader's
      missing-file notices.
    - A scripted run sent real mouse and keyboard events and took screenshots. **All 66 checks passed**, including:
      - Talk cursor, walking to Meidias, Meidias turning to Itaios, identical frame sizes, speaker bright and listener dimmed.
      - Gradual typing with blips, click to finish, click to advance, Alt+Enter ignored, Melo taking the left frame.
      - The myth and clue notes, `required_flag` / `hide_if_flag`, faded visited choices, and "first Space only highlights".
      - Two different wrong-clue reactions with no penalty, J and Esc, the right clue jumping to the contradiction, goodbye.
      - The satchel group hidden and restored, music stopped afterwards, browsing with J, clicking outside to close.
      - Stage 1 floor walking and the owl still working.
    - A second run with bad data and real files. **All 23 checks passed**:
      - Missing file, broken JSON, and a file full of schema mistakes: each mistake was logged once, in red, with the file
        and line, and nothing crashed.
      - Overlong lines are reported. Default sides work.
      - A real 2-frame portrait animates and is mirrored on the right. A real music file loops and crossfades. Bus volumes round-trip.
    - Every scene also runs on its own (F6) with no red errors: DialogueBox, DetectiveScroll, SmartCursor, Diagnostics,
      BaseRoom, Itaios, Melo and the workshop.
    - **Not yet tried:**
      - Listening by ear. The test machine has no sound card, so blips and chimes were checked by code, not heard.
      - Windows or macOS, gamepads, and Retina screens.

  **Manual test: about 10 minutes. Open the project in Godot 4.3+ and press F5.**

  1. **Meet Master Meidias.**
     - A third checkerboard figure labeled `MEIDIAS_IDLE` stands in front of the kiln, on the left.
     - Hover over him: the cursor says **Talk**.
  2. **Start the conversation.** Click him.
     - Itaios walks over, Meidias turns to face him, and you hear the tick and a gentle two-note sound. The two notes are
       the stand-in for his music, which is not composed yet.
     - The dialogue box appears across the bottom: warm parchment with a terracotta Greek-key border.
     - Two **identical frames** with name plates: **Itaios** on the left and **Master Meidias** on the right. They show
       checkerboards such as `MEIDIAS_WORRIED`, because the portrait art is not drawn yet.
     - The text types out letter by letter with soft blips. Meidias's blips are low, Itaios's are in the middle, and
       Melo's are higher and airy.
     - The speaker's frame is bright and bobs while talking. The other frame is a little dimmer.
     - The mouse is a plain arrow, and clicking does not walk Itaios.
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
  8. **Say goodbye.** Pick **"We'll be back soon!"**. After two lines the box closes, and you can walk again.
  9. **Read your clues.** Press **J** away from any conversation.
     - The Scroll lists both clues, with a **Close** button.
     - J, Esc, Close, or a click outside the Scroll closes it. While it is open, clicks never move Itaios.
  10. **Talk again.** Click Meidias. The conversation starts from the top, and the shard choice stays hidden because the
      game remembers what you found until you quit. Saving comes later.
  11. **Output panel:** only yellow `AssetLoader: missing …` lines, and **no red**.

  *Optional checks*

  12. **Music crossfade:** put any `.ogg` file at `audio/music/mus_ch1_meidias.ogg`. It fades in when you talk to
      Meidias and fades out when you say goodbye.
  13. **Talking portrait:** make a 128×64 PNG named `art/portraits/melo/melo_happy.png`, with a closed mouth on the left
      half and an open mouth on the right half. Melo's happy lines flip between the two halves.
  14. **Crash-proof data:**
      - In `data/ch1/dialogue/ch1_meidias_test.json`, change one `"expression"` to `"expresion"` and press F5.
        Talking to Meidias logs a red error naming the file, the line and the bad key, and the conversation still plays.
      - Undo the change.
      - Rename the file and press F5. Clicking Meidias logs one red error, nothing opens, and the game keeps running.
      - Rename it back.

### Next stage (proposed, waiting for the owner's go-ahead)
- **Stage 4, Saving and changing rooms (the rest of Stage 2):**
  - `SaveManager`: save and load GameState (flags, clues, myths, and choices already asked) under `user://saves/`.
  - `SceneRouter`: fades, and "Go To" hotspots change rooms.
  - A persistent UI layer: the SmartCursor and the Detective Scroll move there, so they survive room changes.
    The DialogueBox already lives in DialogueManager.
  - No story content.

---

## 16. Rooms, Characters & Cursor (built in Stage 1)

**Making a room.** Scene → *New Inherited Scene* from `scenes/core/BaseRoom.tscn`, save it as `scenes/rooms/chN/<room_id>.tscn`, then set:
- `room_id`. The background loads from `art/backgrounds/bg_<room_id>.png`, or from `background_path` if set.
- `room_size`. This is only used while the background art is missing; real art sets the size itself. Wider than 480 = a scrolling room.
- `scale_at_top` and `scale_at_bottom` (defaults 0.78 and 1.05).

| Node | What to do with it |
|---|---|
| `Background` | Nothing; BaseRoom loads it. Placeholder geometry goes in a child node in the **`blockout` group**. It shows only while the background art is missing, and hides the checkerboard. |
| `WalkableArea` | Draw the floor **outline** in its NavigationPolygon. Add a `NavigationObstacle2D` child (with *Affect Navigation Mesh* on) over each piece of furniture on the floor. BaseRoom re-bakes the floor on load, so it never goes stale. |
| `DepthBounds/TopY`, `BottomY` | Put TopY where the floor meets the back wall and BottomY at the front edge of the floor. Only their y matters. |
| `YSortEntities` | Itaios, Melo, NPCs, and props people can walk behind. Each prop's origin goes at its base on the floor. An NPC is a `Node2D` with `src/core/Npc.gd` and its `npc_id` set, with its origin at the feet (art: `art/characters/<npc_id>/<npc_id>_idle.png`). |
| `ForegroundProps` | Things always in front of the characters. |
| `Hotspots` | `Area2D` nodes with `src/core/Hotspot.gd`: set `hotspot_id`, `verb` and optionally `hover_priority` and `conversation_id`; add a collision shape, and optional `WalkPoint` or `MeloPoint` Marker2D children. |
| `Camera2D`, `SmartCursor` | Nothing; BaseRoom drives them. |
| `DetectiveScroll` | Nothing; the clue overlay (§17). |

**Characters.**
- `Itaios.walk_to(target_pos, callback)` and `Melo.fly_to(target_pos, callback)`: a new call (or `Itaios.stop()`, or `Melo.follow()`) cancels the previous callback. This is how clicking elsewhere cancels a queued interaction.
- Both use `CharacterSprite`, so they share the same 48×64 canvas, the same shadow and the same depth curve. Melo's node is the floor point she hovers above, so her depth and draw order match Itaios's when she is beside him.
- Body positions stay exact. Only the drawn art snaps to whole pixels, so slow walking stays smooth.
- Characters move in `_process`, not `_physics_process`, so 120 Hz and 144 Hz screens stay smooth. NavigationAgent2D only plans the path.
- Process order each frame: Itaios (0), then Melo (1, she follows his new position), then BaseRoom (10), then the camera (11). Nothing lags a frame behind.

**Clicks.** The `interact` action (left click, gamepad A):
- On the floor: walk there.
- On a hotspot: walk to its `WalkPoint`, then emit `BaseRoom.hotspot_reached(hotspot, partner)`. If the hotspot has a `conversation_id`, that conversation starts too (§17).
- On a `send_melo` hotspot: Itaios stops and Melo flies to its `MeloPoint`.
- Off the floor (walls): walk to the closest floor point.
- While a conversation or the Detective Scroll is open, the room ignores clicks and the cursor is the plain arrow (`BaseRoom.is_world_input_blocked()`).

**Built-in fallbacks.**
- When a cursor icon (`art/ui/ui_cursor_<verb>.png`) or a room background is missing, the file is still requested through AssetLoader, so it appears in `get_missing_assets()`. But the game draws a built-in pixel glyph or the room's blockout instead of the checkerboard, so the sandbox stays readable.
- Character art always shows the standard checkerboard placeholder.

**Physics layers.** Layer 1 `characters` (Itaios's body). Layer 2 `hotspots` (found by a point query, not by mouse picking).

**Constants that move later.** `BaseRoom.ACTION_INTERACT` (and the action names in DialogueBox and DetectiveScroll) will move to an input singleton once it exists (§11). Stage 3 already moved `SFX_BUS` and the interaction tick into AudioManager (`AudioManager.BUS_SFX`, `AudioManager.SOUND_INTERACT`).

---

## 17. Dialogue, Portraits & Present Clue (built in Stage 3)

**How the pieces fit.**

| Piece | Job |
|---|---|
| `DialogueManager` (autoload) | Loads and checks a conversation, decides what is said next, applies flags, clues and myths. Owns the DialogueBox. |
| `DialogueBox` (CanvasLayer 20) | Draws the panel, both portrait frames, typing text, choices and notes. Reads clicks and keys. |
| `PortraitFrame` | One portrait with its name plate. The box has two (left and right), both this same script. |
| `DetectiveScroll` (CanvasLayer 30) | The Clues tab. Browse with J, or pick a clue to present. One per room, from `BaseRoom.tscn`. |
| `GameState` (autoload) | Remembers flags, clues and myth entries (in memory until SaveManager exists). |
| `AudioManager` (autoload) | Text blips, chimes and conversation music. |
| `ContentDB` | Looks up speaker names, clue names and myth titles in `data/`. |

**Starting a conversation.** Give a hotspot a `conversation_id` (Itaios walks there first), or call
`DialogueManager.start("<conversation_id>")`. The file is `data/chN/dialogue/<conversation_id>.json`.

**The JSON schema.** Unknown keys, wrong types, unknown speakers, clues, myths or nodes, and bad sides or expressions
are all reported as red errors that name the file and line. Broken lines are skipped and the rest still plays.

| Top-level key | Required | Meaning |
|---|---|---|
| `conversation_id` | yes | Must equal the file name. |
| `start_node` | no | First node (default `"start"`). |
| `participants` | no | `{ "left": "<speaker_id>", "right": "<speaker_id>" }`: who is in the frames before anyone speaks. |
| `music` | no | A track in `audio/music/` to crossfade to; the previous music returns when the conversation ends. |
| `nodes` | yes | `{ "<node_id>": [ line, line, ... ] }`. A node may have no lines (a pure choice menu). |
| `choices` | no | `{ "<node_id>": [ choice, ... ] }`: shown after that node's lines. The box fits **4** at once. |
| `next_nodes` | no | `{ "<node_id>": "<node_id>" }`: where to go after a node's lines when it has no choices. |
| `present_clue_targets` | no | `{ "<clue_id>": "<node_id>" }`. If present, the **Clue** button shows at every choice menu (a suspect conversation). |
| `wrong_clue_nodes` | with targets | Node IDs played in turn when the presented clue is not a target. |

| Line key | Required | Meaning |
|---|---|---|
| `line_id` | yes | Unique ID, for example `ch1_meidias_test_0001`. The future voice file is `audio/voice/chN/<line_id>.ogg`. |
| `speaker` | yes | A speaker ID from `data/ui/speakers.json`. |
| `text` | yes | BBCode plus the `[greek]` tag (§10). It must fit 4 lines; a longer line logs a red error. |
| `side` | no | `"left"` or `"right"`. If it is left out, the speaker's current frame is used. Otherwise NPCs go right, the partners go opposite an NPC, and Itaios goes left / Melo right when only the partners talk. |
| `expression` | no | `neutral` (default), `happy`, `surprised`, `thinking`, `worried` or `suspicious`. |
| `set_flag`, `add_clue`, `add_myth_entry` | no | One ID or a list of IDs. These happen when the line appears. A new clue or myth shows a note and plays a sparkle. |

| Choice key | Required | Meaning |
|---|---|---|
| `label` | yes | Plain text (tags are removed). |
| `next_node` | yes | A node ID, or `"end"` to close the conversation. |
| `required_flag` | no | Show only once this flag is set (`""` = always). |
| `hide_if_flag` | no | Hide once this flag is set (for example, after a question has been answered). |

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
  `DialogueBox.CHARACTERS_PER_SECOND` and `FONT_SIZE` are ready for Settings.
- Left click anywhere, Space, Enter or gamepad A finishes the line, then advances. Enter is ignored while Alt is held.
- At choices, the first Space, Enter or A only highlights a choice, so skipping text never picks one by accident.

**Sounds.**
- Blip voices (`AudioManager.BLIP_ITAIOS`, `BLIP_MELO`, `BLIP_NPC`) are made in code and play on the SFX bus. Each
  speaker picks one in `speakers.json`, with an optional `blip_pitch`.
- `audio/sfx/ui_aha.ogg`, `ui_clue_added.ogg` and `ui_wrong_clue.ogg` are loaded through AssetLoader. While a file is
  missing, a built-in chime plays instead, and the file is still listed in `get_missing_assets()`.

**Hiding other UI.** Any node in the `hide_during_dialogue` group (the Item Satchel and HUD, when they exist) is hidden
while a conversation is open and shown again afterwards.
