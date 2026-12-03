# CLAUDE.md: Itaios & Melo

This is the design and tech contract for every AI session and human contributor.
**Read this whole file before changing anything.** Sections marked **LOCKED** change only
with the project owner's explicit approval. If a request conflicts with a LOCKED rule,
stop and ask.

---

## 0. Current Status

| | |
|---|---|
| Current stage | **Stage 1, Core Walking Sandbox: complete** (see §16) |
| Gameplay code | Room, movement and cursor foundation only. No story content yet. |
| Main scene | `res://scenes/rooms/ch1/ch1_pottery_workshop.tscn`, the walking sandbox, used until `TitleScreen` exists |
| Self-test | Open `scenes/core/Diagnostics.tscn` and press **F6** (Run Current Scene) |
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
5. **Pixel-perfect world.** The game renders at 480x270 with Nearest filtering and integer scaling (§3). Character depth scaling is the one owner-approved exception (§3, §11).
6. **Every scene must open and run with `art/` and `audio/` completely empty.**
7. **Stage discipline.** Do only what the current stage asks. End every stage by updating §16 with test steps a non-coder can follow by pressing F5.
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
- Never rotate pixel art or scale it by non-integer amounts. Flipping is fine.
- **Exception, approved by the owner in Stage 1: depth scaling.** Characters shrink toward the back wall and grow toward the front (default 0.78 → 1.05, §11). The scale is rounded to steps of 1/64, so the sprite changes size by whole pixels instead of shimmering. Scaled sprites cannot be perfectly pixel-aligned; that is the accepted trade-off.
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
| 120 | SmartCursor (always on top) |

UI is laid out in 480×270 coordinates. The minimum font size is **8 px at base resolution** (32 px on a 1080p screen). Subtitle size will be adjustable in Settings.

---

## 4. Folder Structure (LOCKED)

```
project.godot              Engine config: display, input, audio bus layout
default_bus_layout.tres    Audio buses: Master, Music, SFX, Voice
CLAUDE.md                  This contract
src/
  autoload/                Singletons: GameState.gd, AudioManager.gd, DialogueManager.gd,
                           SceneRouter.gd, SaveManager.gd, AchievementManager.gd   (planned)
  core/                    Reusable base classes: room, character, hotspot, cursor, mini-game
                           AssetLoader.gd     ✔ zero-crash texture/audio loader
                           PlaceholderArt.gd  ✔ procedural stand-in sprites and cursor icons
                           DataLoader.gd      ✔ zero-crash JSON loader
                           BaseRoom.gd        ✔ room layers, walking, depth, camera, clicks
                           Itaios.gd          ✔ walking partner (CharacterBody2D + navigation)
                           Melo.gd            ✔ flying partner (damped spring, fly_to)
                           CharacterVisual.gd ✔ shared sprite sheet, animation, facing, depth, shadow
                           Hotspot.gd         ✔ clickable area with a verb (minimal, Stage 1)
                           Diagnostics.gd     ✔ dev self-test (not gameplay)
  ui/                      SmartCursor.gd ✔; HUD, ItemSatchel, DialogueBox, DetectiveScroll,
                           PottersEye, CityMap, Settings, TitleScreen, DebugConsole   (planned)
scenes/
  core/                    BaseRoom.tscn ✔, Itaios.tscn ✔, Melo.tscn ✔, Diagnostics.tscn ✔
  ui/                      SmartCursor.tscn ✔; one scene per src/ui script
  rooms/ch1/ … ch5/        Room scenes, named by room ID (ch1_pottery_workshop.tscn ✔)
  minigames/               Mini-game scenes
data/
  ui_text.json             Global UI text (cursor labels) ✔
  ch1/ … ch5/              items.json, combinations.json, clues.json, suspects.json, myths.json,
                           hints.json, inspections.json, rooms.json, dialogue/*.json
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
| Character sprite sheets | `<character>.png` (one sheet per character, §6) | `art/characters/itaios.png` |
| Cursor icons | `ui_cursor_<verb>.png` | `art/ui/ui_cursor_send_melo.png` |
| Portraits | `<character>/<character>_<emotion>.png` | `art/portraits/melo/melo_happy.png` |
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
- **Identical dialogue portrait frames.** Both frames have the same size (64×64 canvas), border, name plate and text size. Neither frame is ever larger, smaller, dimmer or lower in priority.
- **Shared detective work.** Both contribute ideas, deductions and puzzle solutions. Neither is written or framed as the other's helper.

**Art canvas sizes.** These are provisional defaults used by placeholders; the art stage confirms them.

| Folder | Canvas |
|---|---|
| `art/backgrounds/` | 480×270 (scrolling rooms are wider; height stays 270) |
| `art/characters/` | 48×64 cells in one sheet per character (layout below) |
| `art/portraits/` | 64×64 |
| `art/items/` | 24×24 |
| `art/ui/` | 16×16 grid |

**Character sheet layout (LOCKED from Stage 1):**
- One file per character: `art/characters/<id>.png` (`itaios.png`, `melo.png`, later NPCs).
- A grid of **48×64 cells, 8 columns**:
  - Row 0: idle, 4 frames.
  - Row 1: walk (Itaios) or fly (Melo), 8 frames.
  - Later rows are reserved (talk, reach, walk toward and away) and will be added in the stage that needs them.
- Art faces **right**; code flips it for left.
- The point that touches the ground is **x = 24, row 62** of each cell. For Melo, row 62 is the spot on the ground Melo hovers above; the code adds the hover height and a gentle bob.
- A sheet of any other size still works: the code divides it into 48×64 cells, so a single 48×64 picture becomes a 1-frame character.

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
- **Procedural stand-ins:** the two character sheets (`itaios.png`, `melo.png`) and the cursor icons (`ui_cursor_<verb>.png`) get clean pixel art drawn in code by `PlaceholderArt.gd` instead of a checkerboard. They animate like real sheets.

**Rules:**
1. Never use `load()`, `preload()` or `ResourceLoader.load()` directly for anything in `art/` or `audio/`. A `preload` of a missing file is a parse error that breaks the whole script.
2. Never put art or audio inside a `.tscn` or `.tres` as an `ext_resource`, because a missing dependency can stop the scene from loading. Scenes store **paths** (for example `@export_file("*.png") var texture_path: String`), and code assigns them at runtime through `AssetLoader`.
3. Check existence with `ResourceLoader.exists()`, never `FileAccess.file_exists()`. Exported builds remap imported files, so `file_exists` returns false for real assets.
4. A missing voice line plays the chirp and the subtitle still shows. Dialogue advances on player input or a timer, never only when the voice finishes.
5. Call AssetLoader from the main thread only (for now).
6. The same principle applies to data. `DataLoader.load_json()` and `DataLoader.get_text()` handle missing JSON (yellow warning) and malformed JSON (red error with the line number) by returning the caller's fallback, never crashing.
7. **Release builds must report zero missing assets** (§13 release checklist).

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
- The volume sliders in Settings map to these buses through AudioManager. Ducking music under voice is AudioManager's job (planned). No bus effects yet.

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

Note: Alt+Enter also matches `advance_dialogue`'s Enter. DialogueBox must ignore Enter while Alt is held.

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

Global (not per chapter): `data/ui_text.json` holds short UI text. Its `"cursor"` section has the hover labels (`walk`, `look`, `pick_up`, `talk`, `use`, `send_melo`, `go_to`). A missing entry falls back to the verb's own name, so `"pick_up"` shows as "Pick Up".

- Files are UTF-8 with 2-space indentation. No comments and no trailing commas, because Godot's JSON parser rejects both.
- IDs are lowercase snake_case and **unique across all chapters**. Files refer to each other by ID only.
- Voice file = `audio/voice/chN/<line_id>.ogg`. Item icon = `art/items/<item_id>.png`.
- `tools/validate_data.py` (planned) checks syntax, unique IDs, cross-references and asset presence.

---

## 11. Rooms & Movement (LOCKED from Stage 1)

**Making a new room:**
1. **Scene → New Inherited Scene**, pick `scenes/core/BaseRoom.tscn`, and save it as `scenes/rooms/chN/<room_id>.tscn`.
2. On the root node, set `background_path` (`res://art/backgrounds/bg_<chapter>_<room>.png`) and `room_size`, which is used until the art exists. Optionally adjust `back_scale` and `front_scale` (default 0.78 and 1.05) and `walk_margin`.
3. Fill in the layers:

| Layer | What goes in it |
|---|---|
| `Background` | Nothing to do: the texture comes from `background_path` through AssetLoader. |
| `Blockout` | Placeholder `Polygon2D` shapes. Hidden automatically once the real background art exists. |
| `Hotspots` | One `Polygon2D` per clickable thing, with `Hotspot.gd` attached and a `Marker2D` child named `InteractionSpot`. |
| `WalkableArea/Floor` | A `Polygon2D` outlining the floor. |
| `WalkableArea/Obstacles` | One `Polygon2D` per footprint to walk around. |
| `DepthBounds/TopY`, `BottomY` | Markers at the back-wall line and the front edge of the floor. |
| `YSortEntities` | Itaios and Melo (already there) plus standing props. A prop's origin is where it touches the floor. |
| `ForegroundProps` | Anything always drawn in front of the characters. |
| `Camera2D` | Nothing to do: it follows Itaios and is clamped to the background. |

The navigation mesh is **baked automatically when the room starts**, from Floor minus Obstacles. Never bake it by hand. Floor and Obstacles are hidden while playing; switch on `show_walkable_debug` (or **Debug → Visible Navigation**) to see them.

**Movement rules:**
- **Itaios:** `walk_to(target, on_arrived)` walks along the floor. Every interaction walks to the hotspot's `InteractionSpot` first, then runs `on_arrived`. Any new command (`walk_to` or `stop`) cancels the queued `on_arrived`.
- **Melo:**
  - Follows beside and slightly behind Itaios on a critically damped spring, bobbing gently.
  - `fly_to(target, on_arrived)` flies straight there, ignoring the floor, so Melo can reach high shelves and ledges.
  - `rejoin()` returns Melo to Itaios and cancels Melo's queued callback.
- **Depth:** scale = `back_scale` at TopY up to `front_scale` at BottomY, by feet position, clamped and rounded to 1/64. Walking speed scales with it.
- **Draw order:** Y-sorting uses the feet position. Melo's sorting and scale use the point Melo hovers above.
- **Pixel snapping:** characters draw at whole pixels (CharacterVisual), and the camera position is rounded.

**Cursor verbs** (SmartCursor; one left click does what the cursor shows):

| Cursor | Shown over | A click… |
|---|---|---|
| `walk` | walkable floor | walks Itaios there and cancels anything queued |
| plain pointer | nothing in particular | walks Itaios to the nearest floor point |
| `look`, `pick_up`, `talk`, `use` | a Hotspot with that verb | walks Itaios to its spot, turns to face it, then activates it |
| `send_melo` | a `send_melo` Hotspot | stops Itaios, who looks at it while Melo flies there |
| `go_to` | an exit Hotspot | walks Itaios to the exit (changing rooms comes with SceneRouter) |

In Stage 1, an activated hotspot only flashes and prints `[room] verb -> id` in the Output panel. Real responses (descriptions, items, dialogue) arrive with the data stage.

---

## 12. GDScript Standards

- **Static typing everywhere:** `var count: int`, `func f(x: float) -> void`, and typed loop variables (`for id: String in ids`).
- **Indentation and docs:** tabs for indentation (Godot default), and `##` doc comments on every public function.
- **`class_name`:** use it for reusable classes in `src/core` and `src/ui`. **Never** use it on autoload scripts, because the name clashes with the autoload name.
- **Nodes and signals:** prefer signals to polling. Use `%UniqueName` or exported `NodePath`s, and avoid long `get_node("../../..")` chains.
- **Zero red errors.** The only acceptable yellow warnings are AssetLoader's "missing" notices. For integer division use `floori(float(a) / b)` or `>> 1` to avoid warnings.
- **Constants:** bus names, action names and similar strings are defined once as constants in the owning singleton.
- **Debug-only tools:** Diagnostics and DebugConsole are unreachable in release builds (gate them with `OS.is_debug_build()`).

---

## 13. Platform, Export & Release Notes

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

---

## 14. Open Questions (owner decision needed)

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
8. **Editor preview of characters.** Itaios and Melo are drawn at runtime, so the editor's 2D view shows only their position, not the sprite. Should a later stage add an editor-only preview?
9. **Running.** Many adventure games let a double-click make the character run or skip the walk. Do you want that?

---

## 15. Stage Discipline (LOCKED)

At the end of **every** stage:
1. Tick the stage in §16 and list what was delivered.
2. Write **exact manual test steps a non-coder can follow** (open Godot, press F5, see or hear X).
3. Update §0 Current Status, and §14 if new questions came up.
4. Never start the next stage's work early.

---

## 16. Completed Stages

- [x] **Stage 0: Foundation** (project setup only, no gameplay)
  - **Delivered:**
    - `CLAUDE.md`, `project.godot` (display, rendering, input map, audio link, user dir) and `default_bus_layout.tres`.
    - `src/core/AssetLoader.gd`, plus `src/core/Diagnostics.gd` and `scenes/core/Diagnostics.tscn` (a self-test, not gameplay).
    - The full folder tree with README placeholders, `tools/.gdignore`, `.gitignore` and `.gitattributes`.
  - **How it was verified:**
    - The files were checked against the Godot 4.3 API by reading them, not by running them.
    - The placeholder renderer was checked with a Python port.
    - The project has **not yet been opened in the Godot editor**, so the owner's first F5 below is its first live run.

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

  *Run it (since Stage 1, F5 opens the workshop: open `scenes/core/Diagnostics.tscn` and press **F6**)*

  8. A window opens showing the **Stage 0 Diagnostics** screen:
     - A colorful checkerboard background labeled **MISSING BG_DIAGNOSTICS**.
     - On the left, same-size placeholder figures of Itaios (brown hair, linen tunic) and Melo (green leaf wings). The Melo one gently bobs up and down.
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

  16. Copy any PNG into `art/backgrounds/` and rename it `bg_diagnostics.png`. Click back into Godot, then run Diagnostics again (F6). Your image replaces the checkerboard.
  17. Delete the file and run it again. The placeholder comes back, and nothing crashes.

- [x] **Stage 1: Core Walking Sandbox & Equal-Partner Movement**
  - **Delivered:**
    - `BaseRoom` (scene and script) with the layers in §11: runtime-baked walkable floor, depth scaling 0.78 → 1.05, Y-sorting, foreground layer, clamped follow camera, click-to-walk and cancelling queued actions.
    - `Itaios`: CharacterBody2D plus NavigationAgent2D, smooth start and stop, facing flip, idle/walk state machine, `walk_to(target, callback)`.
    - `Melo`: damped-spring follow, hover bob, facing flip, depth scaling, `fly_to(target, callback)` that ignores the floor.
    - `SmartCursor`: pixel icons and labels for Walk, Look, Pick Up, Talk, Use, Send Melo and Go To, with labels read from `data/ui_text.json`.
    - `ch1_pottery_workshop`: a sunlit, 640-pixel-wide blockout room with seven test hotspots (one or more per verb). It is now the main scene.
    - Supporting pieces:
      - `CharacterVisual` (shared character drawing).
      - `PlaceholderArt` (procedural Itaios and Melo sheets and cursor icons).
      - A minimal `Hotspot`.
      - `DataLoader` (crash-proof JSON).
  - **How it was verified:**
    - Read-through against the Godot 4.3 API, with every engine call checked against the 4.3 binary.
    - Python ports rendered the placeholder sprites and the room layout.
    - An automated check of every scene file's node paths and resource references.
    - **The project has still not been run in the Godot editor.**

  **3-step F5 test (about 3 minutes):**

  1. **Walk and depth.**
     - Press **F5**. The sunlit pottery workshop opens: blue shutters, amphorae on shelves, a glowing kiln and a doorway to the street. Itaios (brown hair, linen tunic, clay-smudged apron) stands on the tiled floor with Melo (honey-blonde curls, olive-leaf wings) floating beside.
     - Click around the floor (the cursor shows footprints and **Walk**). Itaios walks there, steering around the pottery wheel and the big jar. Itaios gets **smaller near the back wall and bigger near the front**, and turns to face the walking direction.
     - Melo floats along beside and slightly behind, gently bobbing.
     - Walk to the far right: the camera slides along and stops at the room's edge.
  2. **Smart cursor and walking to the spot first.**
     - Move the mouse over things. The icon and label change:

       | Over | Label |
       |---|---|
       | Window | **Look** |
       | Pottery wheel | **Look** |
       | Clay shard on the floor | **Pick Up** |
       | Cat | **Talk** |
       | Kiln | **Use** |
       | Doorway | **Go To** |
       | Top shelf | **Send Melo** |

     - Click the **kiln**: Itaios first walks to the front of it, then turns to face it, and the kiln flashes.
     - Click the **cat**, then click the floor before Itaios gets there. Itaios changes course and the cat **does not** flash, because the queued action was cancelled.
  3. **Melo flies, and nothing crashes.**
     - Click the **top shelf** (Send Melo). Itaios stops and looks while Melo flies straight up to the shelf, ignoring the floor, settles lower and hovers there. The shelf flashes.
     - Click the floor: Melo flies back to Itaios.
     - Press **F8** to stop. The **Output** panel shows `[ch1_pottery_workshop] …` lines for each interaction and yellow `AssetLoader: missing …` warnings (expected: the art does not exist yet), and **no red errors**.

### Next stage (proposed, waiting for the owner's go-ahead)
- **Stage 2, Core singletons skeleton:**
  - `GameState`, `SaveManager`, `AudioManager` (using AssetLoader) and `SceneRouter` (room changes with fades, so `go_to` exits work), registered as autoloads in the order shown in `src/autoload/README.md`.
  - No story content.
