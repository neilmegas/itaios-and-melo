# CLAUDE.md: Itaios & Melo

This is the design and tech contract for every AI session and human contributor.
**Read this whole file before changing anything.** Sections marked **LOCKED** change only
with the project owner's explicit approval. If a request conflicts with a LOCKED rule,
stop and ask.

---

## 0. Current Status

| | |
|---|---|
| Current stage | **Stage 4, Signature detective and Melo mechanics: complete** (see §15). It builds on the merged Stage 2 + 3 code. |
| Gameplay code | Rooms, movement and cursor (§16). The interaction loop (§17): GameState, hotspot actions, spoken lines as subtitles, the Item Satchel with combining, door and City Map travel with fades, and the F9 DebugConsole. Conversations (§18): AudioManager, DialogueManager and the DialogueBox with two equal portrait frames, choices, flags, clues and Present Clue, plus the Detective Scroll. The signature mechanics (§19): a three-tab Detective Scroll (Clues, Suspects, Myth & History), Potter's Eye close-ups, and Melo's toolkit (3-tier hints, Send Melo, Driada Sense). Two sample rooms, one test conversation and one test close-up. No story chapters or saves yet. |
| Main scene | `res://scenes/rooms/ch1/ch1_pottery_workshop.tscn`, the sandbox, used until `TitleScreen` exists. Every F5 starts a fresh game (nothing is saved yet). The Stage 0 self-test still runs with F6 on `scenes/core/Diagnostics.tscn`. |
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

In use since Stage 2: `HUD` (10), `Subtitles` (20), `ItemSatchel` and `CityMap` (30), SceneRouter's fade (50), `DebugConsole` (100) and `SmartCursor` (110).
They all live in the persistent `GameUI` scene, which SceneRouter keeps alive across room changes (§17).
In use since Stage 3: `DialogueBox` (20, owned by the DialogueManager autoload) and `DetectiveScroll` (30, in `GameUI`) (§18).
In use since Stage 4: `PottersEyeOverlay` (30, in `GameUI`) (§19). Driada Sense and sparkle bursts are part of the room
(layer 0) with a high `z_index`, so they draw over the room but under every UI layer.

UI is laid out in 480×270 coordinates. The minimum font size is **8 px at base resolution** (32 px on a 1080p screen). Subtitle size will be adjustable in Settings.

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
                           DialogueManager.gd ✔ runs dialogue JSON, owns the DialogueBox (§18)
                           SceneRouter.gd     ✔ room changes, fades, the persistent GameUI (always last, §17)
                           planned: SaveManager (after GameState), AchievementManager (before SceneRouter)
  core/                    Reusable base classes: room, character, hotspot, cursor, mini-game
                           AssetLoader.gd     ✔ zero-crash texture/audio loader
                           DataLoader.gd      ✔ zero-crash JSON loader
                           GameData.gd        ✔ read-only content index over data/ (§17, §18)
                           TextFormat.gd      ✔ the [greek] text tag and plain-text helper (§18)
                           BaseRoom.gd        ✔ room layers, floor, depth, camera, clicks (§16)
                           CharacterSprite.gd ✔ shared character renderer (equal partners)
                           Itaios.gd          ✔ walks on the floor (NavigationAgent2D)
                           Melo.gd            ✔ flies beside Itaios, or anywhere
                           Npc.gd             ✔ a standing NPC, such as Master Meidias (minimal, §18)
                           SparkleBurst.gd    ✔ whole-pixel star bursts (Send Melo, Potter's Eye, magic, §19)
                           HintSystem.gd      ✔ picks Melo's current hint objective and tier (§19)
                           DriadaSense.gd     ✔ the olive-leaf ring and hotspot outlines (§19)
                           Hotspot.gd         ✔ clickable area with 8 interaction types (§17)
                           EntryMarker.gd     ✔ where the partners appear on entering a room
                           Diagnostics.gd     ✔ dev self-test (not gameplay)
  ui/                      GameUI.gd ✔ (persistent UI root), SmartCursor.gd ✔, HUD.gd ✔,
                           Subtitles.gd ✔, ItemSatchel.gd ✔, CityMap.gd ✔, DebugConsole.gd ✔,
                           DialogueBox.gd ✔, DetectiveScroll.gd ✔ (three tabs), PottersEyeOverlay.gd ✔
                           helpers with no scene: PixelGlyph.gd ✔, PixelUI.gd ✔, PortraitFrame.gd ✔,
                           PixelBlockout.gd ✔ (pixel-grid stand-in pictures, §19)
                           planned: Settings, TitleScreen
scenes/
  core/                    Diagnostics.tscn ✔, BaseRoom.tscn ✔, Itaios.tscn ✔, Melo.tscn ✔
  ui/                      One scene per src/ui script: GameUI ✔, SmartCursor ✔, HUD ✔,
                           Subtitles ✔, ItemSatchel ✔, CityMap ✔, DebugConsole ✔,
                           DialogueBox ✔, DetectiveScroll ✔, PottersEyeOverlay ✔
  rooms/ch1/ … ch5/        Room scenes, named by room ID; they inherit BaseRoom.tscn
                           ch1_pottery_workshop.tscn ✔ (with Master Meidias and the broken amphora),
                           ch1_kerameikos_courtyard.tscn ✔
  minigames/               Mini-game scenes
data/
  ui/                      Game-wide interface text: cursor.json ✔ (added in Stage 1, owner-approved),
                           hud.json ✔ (Stage 2), dialogue.json ✔, detective_scroll.json ✔, speakers.json ✔ (Stage 3),
                           potters_eye.json ✔ (Stage 4)
  ch1/ … ch5/              items.json, combinations.json, clues.json, suspects.json, myths.json,
                           hints.json, inspections.json, rooms.json, dialogue/*.json
                           ch1: items.json ✔, combinations.json ✔, rooms.json ✔ (Stage 2 samples),
                           clues.json ✔, myths.json ✔, dialogue/ch1_meidias_test.json ✔ (Stage 3 test),
                           suspects.json ✔, inspections.json ✔, hints.json ✔ (Stage 4 samples)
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
| Potter's Eye close-ups | `insp_<inspection_id>.png` in `art/backgrounds/`, 256×192 (Stage 4, §13 Q22) | `insp_ch1_broken_amphora.png` |
| Clue pictures | `<clue_id>.png` in `art/items/`, 24×24 (Stage 4, §13 Q20) | `art/items/clue_fresh_break.png` |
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
- Room sounds (the interaction tick, `GameUI.play_sound()`) play through `AudioManager` on SFX. Stage 2's `Subtitles` plays hotspot voice clips on Voice with its own player, until AudioManager takes voice over.
- Stage 4's sounds (`ui_hint`, `ui_driada_sense`, `ui_mythic_magic`, `ui_sparkle`, `ui_potters_eye` in `audio/sfx/`) play
  through `AudioManager.play_ui()` on SFX, with built-in chimes while the files are missing. Potter's Eye remarks play
  their voice clips on Voice with the overlay's own player, the same way as `Subtitles`.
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
- Space skips a subtitle line if one is showing; otherwise it starts Driada Sense. Enter only ever skips.
- `potters_eye` (E) reopens the last close-up of this session. Inside Potter's Eye, E, Esc or a right click closes it,
  and Space or Enter skips a remark.
- `toggle_scroll` (J), or the Scroll button (top left), opens the Detective Scroll.
- While the Scroll or Potter's Eye is open, the room's keys (M, I, J, H, E, Tab, Space) do nothing. While the City Map
  is open, Melo's keys (H, Tab, Space) and E wait until it closes.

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
| `ui/cursor.json` | SmartCursor hover labels, keyed by verb ID (`walk`, `look`, `pick_up`, `talk`, `use`, `send_melo`, `go_to`, and `inspect` since Stage 4; `default` stays empty). Since Stage 2 also `named` (for example `"Pick up {name}"`) and `held_item` (`"Use {item} on {name}"`, `"Use {item} with {name}"`) templates |
| `ui/hud.json` | HUD, Item Satchel and City Map text, in `hud`, `satchel` and `city_map` sections (Stage 2). Since Stage 4 also the Scroll and Melo button labels and the HUD's "new clue" / "new story" notes |
| `ui/dialogue.json` | DialogueBox text: the Clue button, the "new clue" and "new myth" notes (`{name}` and `{title}` are filled in), and the "Aha!" and "Hmm..." banners (Stage 3) |
| `ui/detective_scroll.json` | Detective Scroll text: title, tab, prompt and button labels, empty-list messages (Stage 3), plus the suspect labels and the Myth / History labels (Stage 4) |
| `ui/potters_eye.json` | Potter's Eye text: title, checklist, "Found {found} of {total}", help line, and the "new clue" / "new story" notes (Stage 4) |
| `ui/speakers.json` | Everyone who can speak in a conversation, keyed by speaker ID: `name` (name plate), `blip` (`itaios`, `melo` or `npc`) and optional `blip_pitch` (1.0 = normal) (Stage 3) |

- Files are UTF-8 with 2-space indentation. No comments (Godot's JSON parser rejects them) and no trailing commas (Godot 4.3 tolerates them, but standard JSON and Python's `json`, used by `validate_data.py`, do not).
- Load JSON with `DataLoader.load_dictionary(path)` (§16). A missing or broken file logs one red error and returns `{}`.
- IDs are lowercase snake_case and **unique across all chapters**. Files refer to each other by ID only.
- Voice file = `audio/voice/chN/<line_id>.ogg`. Item icon = `art/items/<item_id>.png`.
- `tools/validate_data.py` (planned) checks syntax, unique IDs, cross-references and asset presence.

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
  - [ ] The Stage 1–2 sample content (the workshop and courtyard hotspots, the clay, sponge and soft-clay items, the amphora gag and their lines) is replaced by real Chapter 1 content.
  - [ ] The Stage 3 test conversation (`ch1_meidias_test`), its two test clues and the placeholder Master Meidias are replaced by real Chapter 1 content.
  - [ ] The Stage 4 samples are replaced by real Chapter 1 content: the broken amphora close-up (`ch1_broken_amphora`,
        its prop blockout and its `PixelBlockout` stand-in in `PottersEyeOverlay.tscn`), the clues `clue_purple_thread`,
        `clue_fresh_break` and `clue_golden_apple`, the suspects Meidias and Eris, the two new myth entries,
        `data/ch1/hints.json`, and the courtyard giant amphora's `has_mythic_magic`.
  - [ ] Every inspection has its close-up art, so no `PixelBlockout` stand-in is ever shown.
  - [ ] Export with a **release** template, then check that F9 and `` ` `` do nothing (the DebugConsole removes itself when `OS.is_debug_build()` is false).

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
6. **Potter's Eye mechanic.** *Built in Stage 4 (§19):* an `INSPECT_ZOOM` hotspot opens a close-up, and E reopens the
   last one, or closes it. Keep E that way, or should it inspect whatever is under the cursor?
7. **UI and subtitle font.** Which font, and is a dyslexia-friendly option needed?
8. **Prop art.** Floor props that characters walk behind (like the workshop's potter's wheel) need their own sprites, but §4 has no folder for them. Proposal: `art/props/<prop_id>.png`, drawn by a small prop node inside `YSortEntities`.
9. **Right-click.** Since Stage 2, right-click puts a held item back and closes the City Map. Should it also Look at things from where Itaios stands (no walking), or stay that way so the game is truly one-click?
10. **Cursor size.** Cursor icons are 16×16 art pixels (64 px on a 1080p screen, 128 px on 4K). Keep that size, or draw them smaller (for example 12×12)?
11. **Short remarks vs. conversations.** Stage 2 shows hotspot remarks as floating subtitles over the speaker's head (color-coded, auto-advancing, skippable). Proposal: keep that for short remarks and use the DialogueBox, with the two equal portrait frames, only for real conversations. Agree? (The merged Stage 2 + 3 build already works this way: a `TALK` hotspot with a `conversation_id` opens the DialogueBox, everything else uses subtitles.)
12. **Gag cursor verb.** A `GAG_CLICKPOINT` currently shows **Use** ("Use Giant Amphora"). Keep that, or add a playful verb such as **Poke**, with its own cursor icon?
13. **`INSPECT_ZOOM`.** *Answered in Stage 4:* with an `inspection_id` it opens Potter's Eye from `inspections.json`;
    without one it still acts like `EXAMINE`. Its cursor verb is now **Inspect** (a magnifying glass).
14. **Map travel rules.** A room joins the City Map the first time the partners walk into it (or if `unlocked_at_start` is set). Should some rooms unlock only through story flags, and should travel be blocked during certain scenes?
15. **Debug console key.** F9 (Stage 2 request) and `` ` `` (Stage 0) both open it. Keep both?
16. **Saving next?** SaveManager is the one planned Stage 2 piece that is still unbuilt, so items, flags, clues, read
    myths, found details and the choices already asked are forgotten when the game closes. Build it as Stage 5?
    (`GameState.to_dict()` already includes Stage 4's state.)
17. **Text blips later.** Blips play on the SFX bus now. When voice acting arrives, should lines without a voice file keep their blips, and should Settings offer "voice blips on/off"?
18. **Partner frame with NPCs.** Itaios and Melo share the left frame in NPC conversations and swap as they speak. Keep this, or show both partners (three frames)?
19. **Interface chrome.** The dialogue panel, Greek-key border, portrait frames and Scroll are drawn in code (`PixelUI`). Keep them, or have the artist paint 9-slice versions in `art/ui/`?
20. **Clue pictures.** Clues have no picture folder. Since Stage 4 the Scroll shows `art/items/<clue_id>.png` (24×24,
    the item canvas), or the clue's `icon`. Keep that, or move them to `art/clues/<clue_id>.png`?
21. **One cast list?** `speakers.json` holds conversation speakers (name plate and blip voice). Subtitle-only speakers such as the owl are not in it, and subtitle colors live in code. Should every speaker live in one cast list (name, blip and subtitle color), and should NPC entries move into `data/chN/`?
22. **Close-up art folder.** Potter's Eye pictures are `art/backgrounds/insp_<inspection_id>.png` (256×192), because §4
    has no folder for them. Proposal: `art/inspections/<inspection_id>.png`.
23. **Space for Driada Sense.** Space skips a subtitle line when one is showing, and starts Driada Sense when none is.
    Keep that, or leave Space for dialogue only and use Tab and the Melo button for the sense?
24. **When hints reset.** The hint tier goes back to 1 whenever any flag, clue or item changes, or the current objective
    changes; tier 3 repeats until then. Should only progress on the current objective reset it?
25. **Equal partners in the HUD.** Melo has a HUD button (hints and Driada Sense). Itaios's signature skill, Potter's
    Eye, is reached by clicking things in the room. Should Itaios get a matching HUD button too (for example, to reopen
    the last close-up), so both partners have one?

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
      - **Driada Sense** (`DriadaSense.gd`): Space, Tab or a right click on Melo. A golden olive-leaf ring grows out of
        Melo and outlines every hotspot for 3.5 s. A `has_mythic_magic` hotspot glows purple and gold, with a shimmering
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
    - E reopens the last close-up. Space starts Driada Sense when no subtitle is showing.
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
  7. **Driada Sense, no magic.** In the workshop, press **Space** (or Tab, or right-click the Melo button).
     - A ring of golden leaves grows out of Melo, and every clickable thing gets a twinkling gold dashed outline for
       about 3.5 seconds. No purple: the trouble in the workshop is a mortal's trick.
  8. **Driada Sense, real magic.** Go through the street door to the courtyard and press **Space** again.
     - The **giant amphora** glows **purple and gold** with a shimmering chime, and Melo says
       *"Ooh! My wings are tingling! That's real magic!"*
     - Press **J**, open **Suspects** and pick **Eris**: a new note about the real magic is there.
  9. **Conversations still work.** Go back to the workshop, talk to Meidias and click **Clue** at the choices.
     - The Scroll opens on Clues, and the other two tabs are faded and cannot be clicked. **Back** or Esc returns to
       the choices.
  10. **Output panel:** only yellow `AssetLoader: missing …` lines, and **no red**.

  *Optional checks*

  11. **Console:** press **F9** and type `uninspect ch1_broken_amphora`, then `inspect ch1_broken_amphora`. The close-up
      opens with nothing found yet. `hint` and `sense` do the same as H and Space.
  12. **Real close-up art:** make a 256×192 PNG named `art/backgrounds/insp_ch1_broken_amphora.png` and press F5.
      It replaces the pixel stand-in, and the two hidden spots stay in the same places.

### Next stage (proposed, waiting for the owner's go-ahead)
- **Stage 5, Saving:**
  - `SaveManager`: GameState's `to_dict()` / `from_dict()` (which already includes read myths and found details), plus
    the conversation choices already asked and the hint progress, saved to `user://saves/`.
  - AudioManager: ducking music under voice, ready for voice acting.
  - Still no story content until the owner says so.

---

## 16. Rooms, Characters & Cursor (built in Stage 1, updated in Stages 2, 3 and 4)

**Making a room.** Scene → *New Inherited Scene* from `scenes/core/BaseRoom.tscn`, save it as `scenes/rooms/chN/<room_id>.tscn`, then set:
- `room_id`. The background loads from `art/backgrounds/bg_<room_id>.png`, or from `background_path` if set. The room also needs an entry in `data/chN/rooms.json` (§10) before doors and the City Map can reach it.
- `room_size`. This is only used while the background art is missing; real art sets the size itself. Wider than 480 = a scrolling room.
- `scale_at_top` and `scale_at_bottom` (defaults 0.78 and 1.05).

| Node | What to do with it |
|---|---|
| `Background` | Nothing; BaseRoom loads it. Placeholder geometry goes in a child node in the **`blockout` group**. It shows only while the background art is missing, and hides the checkerboard. |
| `WalkableArea` | Draw the floor **outline** in its NavigationPolygon. Add a `NavigationObstacle2D` child (with *Affect Navigation Mesh* on) over each piece of furniture on the floor. BaseRoom re-bakes the floor on load, so it never goes stale. |
| `DepthBounds/TopY`, `BottomY` | Put TopY where the floor meets the back wall and BottomY at the front edge of the floor. Only their y matters. |
| `YSortEntities` | Itaios, Melo, NPCs, and props people can walk behind. Each prop's origin goes at its base on the floor. An NPC is a `Node2D` with `src/core/Npc.gd` and its `npc_id` set, with its origin at the feet (art: `art/characters/<npc_id>/<npc_id>_idle.png`). |
| `ForegroundProps` | Things always in front of the characters. |
| `Hotspots` | `Area2D` nodes with `src/core/Hotspot.gd` and a collision shape. Set `hotspot_id` (it must exist in `rooms.json`), `interaction_type` and `walk_marker_offset` (where Itaios stands, or where Melo flies for `MELO_REACH`; the editor draws it as a dashed line and a dot). The other properties are in §17. A `TALK` hotspot with a `conversation_id` starts that conversation (§18). |
| `EntryMarkers` | One `EntryMarker` per way in. `Default` is used for the City Map, the console and fresh starts; add one named after each neighbouring room ID for its door. Tick `facing_left` to have the partners look left on arrival. |
| `Camera2D` | Nothing; BaseRoom drives it. (The SmartCursor and the Detective Scroll live in the persistent `GameUI`, §17.) |

**Characters.**
- `Itaios.walk_to(target_pos, callback)` and `Melo.fly_to(target_pos, callback)`: a new call (or `Itaios.stop()`, or `Melo.follow()`) cancels the previous callback. This is how clicking elsewhere cancels a queued interaction.
- Both use `CharacterSprite`, so they share the same 48×64 canvas, the same shadow and the same depth curve. Melo's node is the floor point she hovers above, so her depth and draw order match Itaios's when she is beside him.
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
- Hidden hotspots (`hide_when_flag`) cannot be hovered or clicked.
- While a conversation, the Detective Scroll or Potter's Eye is open, the room ignores clicks and the cursor is the plain arrow (`BaseRoom.is_world_input_blocked()`).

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
- Other functions: `reload_room()`, `go_to_scene(path)`, `get_current_room()`, `get_ui()`. Signals: `room_change_started` and `room_change_finished`.

**GameData** (`src/core/GameData.gd`, static and read-only). It loads and caches the files in §10 for every chapter:
- items: names, descriptions and icons;
- rooms: names, map pins, scene paths and the start room;
- hotspots: names, sounds and lines for each situation;
- combinations (`find_combination(a, b)`) and fallback lines;
- voice paths and HUD text;
- since Stage 3: clue names and descriptions, myth titles and texts, speakers (name plate and blip voice), and
  `find_conversation_path(conversation_id)` (§18);
- since Stage 4: suspects, inspections, hint objectives and Melo's hint and Driada lines, clue summaries and pictures,
  the inspection a clue comes from (`get_clue_inspection`), and myth kinds (§19).

It reports duplicate IDs and unknown items as red errors.

**Hotspot** (`src/core/Hotspot.gd`). The cursor verb comes from `interaction_type`:

| `interaction_type` | Cursor | What happens after Itaios (or Melo) arrives |
|---|---|---|
| `EXAMINE` | Look | Plays its lines |
| `PICKUP` | Pick up | Adds `gives_item_id` to the satchel, then plays its lines |
| `USE_TARGET` | Use | Empty-handed: its lines. With `required_item_id`: `success` lines, uses the item up (`consumes_required_item`) and sets `sets_flag`. With another item: `wrong_item` lines |
| `TALK` | Talk | With a `conversation_id`: starts that conversation (§18). Without one: plays its lines |
| `GAG_CLICKPOINT` | Use | Its `linked_visuals` hop and wobble in whole pixels, its `sfx` plays, then a funny line |
| `MELO_REACH` | Send Melo | **Melo** flies to the walk marker, flutters in a burst of sparkles, gives `gives_item_id` and `gives_clue_id` if set, plays her lines and flies back. With a `conversation_id` she flies back and the conversation starts instead (Stage 4) |
| `INSPECT_ZOOM` | Inspect | Opens Potter's Eye on `inspection_id` (§19). Without one, the same as `EXAMINE` |
| `DOOR` | Go to | Sets `sets_flag`, then `SceneRouter.go_to_room(target_room_id, target_entry_id)` |

- Other properties:
  - `display_name`: empty means the name in `rooms.json`, or the target room's name for a door.
  - `required_flag`: until it is met, the `locked` lines play instead.
  - `hide_when_flag`: when it is met, the hotspot and its `linked_visuals` disappear. For example, a picked-up clay lump hides on `ch1_took_clay_lump`.
  - `sets_flag`: set when the action completes.
  - `linked_visuals`: blockout or prop nodes that belong to it.
  - `hover_priority`: wins when hotspots overlap.
  - `has_mythic_magic`: real mythic magic (Eris's meddling, not a mortal's trick). Melo's Driada Sense shows it in
    purple and gold (§19).
  - `magic_sensed_flag` (Stage 4): set the first time Driada Sense finds that magic.
  - `gives_clue_id` (Stage 4): a clue recorded, with a "new clue" note, the first time the action succeeds. Any type except `DOOR`.
  - `inspection_id` (Stage 4): the close-up an `INSPECT_ZOOM` hotspot opens.
- Values are saved by number in scenes, so **only add new interaction types at the end** of the enum.

**Spoken lines (`Subtitles`, layer 20).**
- `BaseRoom.say_next(key, beats, anchor)` plays the next beat for that key.
- Each line appears above its speaker's head. Itaios's lines are warm orange, Melo's leaf green, everyone else's white. Lines wrap at 190 px.
- A line stays for at least 2 s, or longer for long text or the voice clip. A click, Space or Enter skips it.
- Voice comes from `audio/voice/chN/<line_id>.ogg` through AssetLoader. A missing clip plays the chirp and the text still shows (§7, rule 4).

**ItemSatchel (layer 30).**
- A slim terracotta-and-parchment bar at the bottom middle. It slides up when the mouse touches its lip and when an item arrives. Press I (or click the bag icon) to pin it open.
- Ten 24×24 slots, with scroll arrows if there are more items. Hovering a slot shows the item's name and description.
- Left-click an item to hold it on the cursor. Click it again, click an empty slot, or right-click to put it back.
- Click a held item onto another item to combine them (`combinations.json`), or hear a fallback line if they don't combine.

**CityMap (layer 30).**
- Opens with the top-left map button or M. It shows one pin per unlocked room at its `map_position`; the gold pin is the current room.
- Clicking a pin travels there. The X, Esc or right-click closes it.
- The map art is `art/ui/ui_city_map.png` (480×270). Until it exists, the scene's parchment blockout of Athens and the Mount Olympus inset is shown.

**DebugConsole (layer 100, debug builds only).**
- F9 or `` ` `` toggles it; Esc closes it.
- Tabs: Rooms (jump anywhere, unlock all, open Diagnostics), Items, Clues, Flags (toggle; numbers count up) and State (reset, print).
- The command line accepts `room <id>`, `item <id>`, `drop <id>`, `clue <id>`, `unclue <id>`, `flag <name> [true|false|number]`, `unflag <name>`, `unlock <id|all>`, `reset`, `state` and `help`.
- Since Stage 4 also `myth <id>`, `unmyth <id>`, `suspect <id>` (adds them to the Scroll), `inspect <id>` (opens a close-up),
  `uninspect <id>` (forgets its found details), `hint` and `sense`. The State tab also shows the unread myths, the found
  details and the current hint objective.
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
| `required_flag` | no | Show only while this condition holds: a flag name, or `!flag` for "not set" (`""` = always). Same rule as hotspots (§17). |
| `hide_if_flag` | no | Hide while this condition holds (for example, once a question has been answered). |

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

**Hiding other UI.** Any node in the `hide_during_dialogue` group is hidden while a conversation is open and shown
again afterwards. `GameUI` puts the HUD and the Item Satchel in it. When a conversation starts, `GameUI` also stops
subtitles, closes the City Map and Potter's Eye and puts a held item back, and it ignores M, I, J, H, E and Tab until
the conversation ends.

---

## 19. Detective Scroll, Potter's Eye & Melo's Toolkit (built in Stage 4)

**How the pieces fit.**

| Piece | Job |
|---|---|
| `HUD` (layer 10) | The map and Scroll buttons (top left), the Melo button and its three hint pips (top right), the unread badge on the Scroll button, and a note at the top for clues and myths found outside conversations (`show_toast`). |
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

**Sample wiring (Chapter 1).**

| Room | Hotspot | Feature |
|---|---|---|
| Workshop | `ch1_workshop_broken_amphora` (`INSPECT_ZOOM`, `inspection_id = ch1_broken_amphora`) | Potter's Eye with two details: `fresh_break` gives `clue_fresh_break` and `hist_kerameikos_potters`; `golden_apple` gives `clue_golden_apple` and `myth_apple_of_discord`. Finishing it sets `ch1_inspected_broken_amphora`. |
| Workshop | `ch1_workshop_amphora_shelf` (`MELO_REACH`, `gives_clue_id = clue_purple_thread`, `sets_flag = ch1_found_purple_thread`) | Send Melo: sparkles and a clue |
| Workshop | `ch1_workshop_meidias` (`TALK`, `sets_flag = ch1_met_meidias`) | Finishes the first hint objective, and adds Meidias to the Suspects tab |
| Courtyard | `ch1_courtyard_giant_amphora` (`has_mythic_magic`, `magic_sensed_flag = ch1_sensed_mythic_magic`) | Driada Sense finds real magic, and Eris gets a new note |
